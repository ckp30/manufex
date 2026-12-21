import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/sync_gate.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/error/error_sanitizer.dart';
import 'package:manufex/core/sync/sync_health.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/bom/data/datasources/bom_local_services.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/standard_units.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/production/data/services/label_template_store.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RemoteWrite { unavailable, applied, failed }

/// Pushes Hive edits, then merges newer Supabase rows back into Hive.
///
/// A local row is kept when its `updated_at` is the same or newer. Open boxes
/// stay on the device until they are sealed. A short or empty server read does
/// not delete local production or warehouse rows.
class SupabaseCrudSync {
  SupabaseCrudSync({
    required RemoteTableApi remote,
    required WorkOrderLocalService workOrders,
    required PackagingTypeLocalService packagingTypes,
    required ProductionBoxLocalService boxes,
    required CatalogProductLocalService products,
    WarehouseInboundLocalService? inbounds,
    RejectScanLocalService? scans,
    UnitLocalService? units,
    ItemLocalService? items,
    BomLocalService? boms,
    required bool Function() isReady,
    required Future<bool> Function() isOnline,
    TenantContext? tenant,
    SharedPreferences? preferences,
    Stream<bool>? onOnline,
    SyncGate? gate,
    SyncHealthStore? health,
  }) : _remote = remote,
       _workOrders = workOrders,
       _packagingTypes = packagingTypes,
       _boxes = boxes,
       _products = products,
       _inbounds = inbounds,
       _scans = scans,
       _units = units,
       _items = items,
       _boms = boms,
       _isReady = isReady,
       _isOnline = isOnline,
       _tenant =
           tenant ??
           TenantContext(
             hasSession: () => false,
             resolveAccountId: () async => null,
           ),
       _preferences = preferences,
       _onOnline = onOnline,
       _gate = gate ?? SyncGate(),
       _health = health;

  final RemoteTableApi _remote;
  final WorkOrderLocalService _workOrders;
  final PackagingTypeLocalService _packagingTypes;
  final ProductionBoxLocalService _boxes;
  final CatalogProductLocalService _products;
  final WarehouseInboundLocalService? _inbounds;
  final RejectScanLocalService? _scans;
  final UnitLocalService? _units;
  final ItemLocalService? _items;
  final BomLocalService? _boms;
  final bool Function() _isReady;
  final Future<bool> Function() _isOnline;
  final TenantContext _tenant;
  final SharedPreferences? _preferences;
  final Stream<bool>? _onOnline;
  final SyncGate _gate;
  final SyncHealthStore? _health;

  String? _accountId;

  static const _deleteKey = 'supabase_pending_deletes';
  static const _scope = 'crud';

  Future<bool>? _inFlight;
  StreamSubscription<bool>? _subscription;
  Timer? _retryTimer;
  final _pendingDeletes = <String>{};
  final SyncBackoff _backoff = SyncBackoff();
  var _hadRunError = false;

  Future<void> start() async {
    await sync();
    _subscription ??= _onOnline?.listen((online) {
      if (online) {
        _backoff.reset();
        unawaited(sync());
      } else {
        _retryTimer?.cancel();
        _health?.markOffline(_scope, message: 'Perangkat offline');
      }
    });
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    if (!_isReady() || !_tenant.hasSession) return;
    final delay = _backoff.nextDelay();
    final at = DateTime.now().toUtc().add(delay);
    final lastError = _health?.snapshot.lastError;
    _health?.markFailure(
      _scope,
      message: lastError ?? 'Sinkronisasi perlu dicoba ulang',
      nextRetryAt: at,
      pendingDeleteCount: _pendingDeleteCount(),
    );
    _retryTimer = Timer(delay, () {
      unawaited(sync());
    });
  }

  int _pendingDeleteCount() => {..._pendingDeletes, ..._storedDeletes()}.length;

  /// Merges the current Supabase rows into Hive.
  ///
  /// Returns false when the server cannot be read. Local rows stay in place
  /// in that case. This does not delete Hive rows that the server omitted.
  Future<bool> replaceLocalWithRemote() async {
    if (!_isReady() || !await _isOnline()) return false;
    if (!await _prepareTenant()) return false;
    try {
      await _pullPackaging();
      await _pullWorkOrders();
      await _pullProducts();
      await _pullBoxes();
      await _pullReceipts();
      await _pullRejectScans();
      await _pullUnits();
      await _pullInventoryItems();
      await _pullBillsOfMaterials();
      return true;
    } catch (error, stackTrace) {
      debugPrint('Supabase local merge failed: $error\n$stackTrace');
      return false;
    }
  }

  /// Returns true when a full online cycle finished.
  Future<bool> sync() {
    final existing = _inFlight;
    if (existing != null) return existing;
    late final Future<bool> run;
    run = _run().whenComplete(() {
      if (identical(_inFlight, run)) _inFlight = null;
    });
    _inFlight = run;
    return run;
  }

  /// Deletes on the server when online. Offline deletes are sent on the next sync.
  Future<RemoteWrite> deleteNow(String table, String id) async {
    await _rememberDelete(table, id);
    if (!_isReady() || !await _isOnline()) {
      return RemoteWrite.unavailable;
    }
    if (!await _prepareTenant()) return RemoteWrite.unavailable;
    try {
      await _remote.deleteById(table, id);
      await _forgetDelete(table, id);
      return RemoteWrite.applied;
    } catch (error, stackTrace) {
      debugPrint('Supabase delete failed: $error\n$stackTrace');
      return RemoteWrite.failed;
    }
  }

  Future<bool> _run() {
    return _gate.run(() async {
      _hadRunError = false;
      _health?.markSyncing(_scope);
      if (!_isReady()) {
        _health?.markOffline(_scope, message: 'Supabase belum siap');
        return false;
      }
      try {
        if (!await _isOnline()) {
          _health?.markOffline(_scope, message: 'Perangkat offline');
          return false;
        }
        if (!_tenant.hasSession) {
          _health?.markOffline(
            _scope,
            message: 'Sinkronisasi cloud tidak aktif (sesi lokal)',
          );
          _backoff.reset();
          return false;
        }
        if (!await _prepareTenant()) {
          _health?.markFailure(
            _scope,
            message: 'Tenant tidak dapat disiapkan untuk sinkronisasi',
            pendingDeleteCount: _pendingDeleteCount(),
          );
          return false;
        }
        _health?.clearScopeIssues(_scope);
        await _step('deletes', _flushDeletes);
        await _step('packaging push', () async {
          await _pushPackaging();
        });
        await _step('packaging pull', _pullPackaging);
        await _step('work order push', () async {
          await _pushWorkOrders();
        });
        await _step('work order pull', _pullWorkOrders);
        await _step('catalog push', () async {
          await _pushProducts();
        });
        await _step('catalog pull', _pullProducts);
        await _step('box push', () async {
          await _pushBoxes();
        });
        await _step('box pull', _pullBoxes);
        await _step('receipt pull', _pullReceipts);
        await _step('reject push', _pushRejectScans);
        await _step('reject pull', _pullRejectScans);
        await _step('units seed', _seedTenantUnitsIfNeeded);
        await _step('units push', () async {
          await _pushUnits();
        });
        await _step('units pull', _pullUnits);
        await _step('inventory push', () async {
          await _pushInventoryItems();
        });
        await _step('inventory pull', _pullInventoryItems);
        await _step('bom push', () async {
          await _pushBillsOfMaterials();
        });
        await _step('bom pull', _pullBillsOfMaterials);
        await _step('label template', _syncLabelTemplate);
        if (_hadRunError) {
          _scheduleRetry();
          return false;
        }
        _backoff.reset();
        _health?.markSuccess(_scope, pendingDeleteCount: _pendingDeleteCount());
        return true;
      } catch (error, stackTrace) {
        final message = summarizeSyncError(error, entity: _scope);
        debugPrint(
          'Supabase CRUD sync failed: ${sanitizeErrorForLog(error)}\n$stackTrace',
        );
        _health?.reportIssue(SyncIssue(scope: _scope, message: message));
        _scheduleRetry();
        return false;
      }
    });
  }

  Future<bool> _prepareTenant() async {
    if (!_tenant.hasSession) {
      _accountId = null;
      return false;
    }
    final id = await _tenant.accountId();
    _accountId = id;
    return id != null && id.isNotEmpty;
  }

  Map<String, dynamic> _stamp(Map<String, dynamic> row) {
    final accountId = _accountId;
    if (accountId == null || accountId.isEmpty) {
      throw StateError('Tenant account id is required before a floor upsert.');
    }
    return _tenant.stamp(row, accountId);
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String? value) {
    if (value == null || value.isEmpty) return false;
    return _uuidPattern.hasMatch(value);
  }

  bool _isImmutableSystemUnitError(Object error) {
    final text = '$error'.toLowerCase();
    if (error is PostgrestException) {
      final body = '${error.code} ${error.message} ${error.details}'
          .toLowerCase();
      return body.contains('unit_system') || body.contains('p0001');
    }
    return text.contains('unit_system') || text.contains('p0001');
  }

  /// When the tenant has no remote units and Hive is empty, load standard
  /// units so the following push creates account-owned copies under RLS.
  Future<void> _seedTenantUnitsIfNeeded() async {
    final units = _units;
    if (units == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.unitsOfMeasure);
    if (rows.isNotEmpty) return;
    if (units.getAll().isNotEmpty) return;
    final now = DateTime.now().toUtc();
    await units.putAll([
      for (final standard in StandardUnits.all)
        UnitOfMeasureModel.fromEntity(standard, createdAt: now, updatedAt: now),
    ]);
  }

  Future<void> _step(String label, Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      _hadRunError = true;
      final message =
          'Supabase $label gagal. ${summarizeSyncError(error, entity: label)}';
      debugPrint('$message\n$stackTrace');
      _health?.reportIssue(SyncIssue(scope: _scope, message: message));
    }
  }

  Future<void> _syncLabelTemplate() async {
    final preferences = _preferences;
    if (preferences == null) return;
    final store = LabelTemplateStore(preferences);
    final local = store.read();
    final rows = await _remote.fetchAll(SupabaseTables.labelTemplates);
    LabelTemplate? remote;
    for (final row in rows) {
      if (row['id'] == 'default') {
        remote = LabelTemplate.fromJson(row);
      }
    }
    final localAt = local.updatedAt;
    final remoteAt = remote?.updatedAt;
    final remoteWins =
        remote != null &&
        (localAt == null || (remoteAt != null && remoteAt.isAfter(localAt)));
    if (remoteWins) {
      await store.replace(remote);
      return;
    }
    if (localAt != null && (remoteAt == null || localAt.isAfter(remoteAt))) {
      await _remote.upsert(
        SupabaseTables.labelTemplates,
        _stamp(local.toRemote()),
      );
    }
  }

  Future<void> _flushDeletes() async {
    final tokens = {..._pendingDeletes, ..._storedDeletes()};
    final remaining = <String>[];
    for (final token in tokens) {
      final split = token.split('|');
      if (split.length != 2) continue;
      final table = split[0];
      final id = split[1];
      try {
        await _remote.deleteById(table, id);
      } catch (error, stackTrace) {
        remaining.add(token);
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: table,
            recordId: id,
            message:
                'Penghapusan tertunda gagal dikirim ($table/$id). ${summarizeSyncError(error, entity: table)}',
          ),
        );
        debugPrint(
          'Supabase delete retry failed: ${sanitizeErrorForLog(error)}\n$stackTrace',
        );
      }
    }
    _pendingDeletes
      ..clear()
      ..addAll(remaining);
    await _preferences?.setStringList(_deleteKey, remaining);
  }

  Future<bool> _pushPackaging() async {
    var ok = true;
    for (final type in _packagingTypes.getAll()) {
      if (!_isUuid(type.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.packagingTypes,
            recordId: type.id,
            message:
                'Kemasan ${type.name} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      try {
        final remoteRow = await _remote.upsert(
          SupabaseTables.packagingTypes,
          _stamp({
            'id': type.id,
            'name': type.name,
            'code': type.code,
            'max_capacity': type.maxCapacity,
            'created_at': type.createdAt.toUtc().toIso8601String(),
            'updated_at': type.updatedAt.toUtc().toIso8601String(),
          }),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        if (serverUpdatedAt != null && serverUpdatedAt != type.updatedAt) {
          await _packagingTypes.put(type.copyWith(updatedAt: serverUpdatedAt));
        }
      } catch (error, stackTrace) {
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.packagingTypes,
            recordId: type.id,
            message:
                'Gagal mengirim kemasan ${type.name}. ${summarizeSyncError(error, entity: 'packaging')}',
          ),
        );
        debugPrint('Supabase packaging push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<bool> _pushWorkOrders() async {
    var ok = true;
    for (final order in _workOrders.getAll()) {
      if (!_isUuid(order.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.workOrders,
            recordId: order.id,
            message:
                'Work order ${order.woNumber} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      final packagingTypeId =
          order.packagingTypeId != null && _isUuid(order.packagingTypeId)
          ? order.packagingTypeId
          : null;
      Map<String, dynamic> payloadFor(String status) => _stamp({
        'id': order.id,
        'wo_code': order.woNumber,
        'product_name': order.productName,
        'barcode': order.barcode,
        'target_quantity': order.targetQuantity,
        'status': status,
        'is_active': status != WorkOrderStatus.closed.storageValue,
        'packaging_type_id': packagingTypeId,
        'created_at': order.createdAt.toUtc().toIso8601String(),
        'updated_at': order.updatedAt.toUtc().toIso8601String(),
      });
      try {
        await _workOrders.put(order.copyWith(syncStatus: SyncStatus.syncing));
        Map<String, dynamic>? remoteRow;
        try {
          remoteRow = await _remote.upsert(
            SupabaseTables.workOrders,
            payloadFor(order.status.storageValue),
          );
        } on PostgrestException catch (error) {
          final fallback = _legacyWorkOrderStatus(order.status);
          if (error.code == '23514' &&
              '$error'.contains('work_orders_status_check') &&
              fallback != null) {
            remoteRow = await _remote.upsert(
              SupabaseTables.workOrders,
              payloadFor(fallback),
            );
            _health?.reportIssue(
              SyncIssue(
                scope: _scope,
                table: SupabaseTables.workOrders,
                recordId: order.id,
                message:
                    'Work order ${order.woNumber} dikirim dengan status kompatibel "$fallback" karena server menolak status "${order.status.storageValue}"',
              ),
            );
          } else if (error.code == '23514' &&
              '$error'.contains('work_orders_status_check')) {
            await _workOrders.put(
              order.copyWith(syncStatus: SyncStatus.failed),
            );
            _health?.reportIssue(
              SyncIssue(
                scope: _scope,
                table: SupabaseTables.workOrders,
                recordId: order.id,
                message:
                    'Work order ${order.woNumber} dilewati: server menolak status "${order.status.storageValue}"',
                retryable: false,
              ),
            );
            debugPrint(
              'Supabase work order push skipped (status rejected): $error',
            );
            continue;
          } else {
            rethrow;
          }
        }
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        await _workOrders.put(
          order.copyWith(
            syncStatus: SyncStatus.synced,
            lastSyncedAt: DateTime.now().toUtc(),
            updatedAt: serverUpdatedAt ?? order.updatedAt,
          ),
        );
      } catch (error, stackTrace) {
        ok = false;
        _hadRunError = true;
        await _workOrders.put(order.copyWith(syncStatus: SyncStatus.failed));
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.workOrders,
            recordId: order.id,
            message:
                'Gagal mengirim work order ${order.woNumber}. ${summarizeSyncError(error, entity: 'work_orders')}',
          ),
        );
        debugPrint('Supabase work order push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  String? _legacyWorkOrderStatus(WorkOrderStatus status) {
    return switch (status) {
      WorkOrderStatus.pendingPlanning || WorkOrderStatus.released => 'open',
      _ => null,
    };
  }

  Future<bool> _pushProducts() async {
    var ok = true;
    for (final product in _products.getAll()) {
      if (!_isUuid(product.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.catalogProducts,
            recordId: product.id,
            message:
                'Produk ${product.name} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      try {
        final remoteRow = await _remote.upsert(
          SupabaseTables.catalogProducts,
          _stamp({
            'id': product.id,
            'name': product.name,
            'barcode': product.barcode,
            'is_registered': product.isRegistered,
            'created_at': product.createdAt.toUtc().toIso8601String(),
            'updated_at': product.updatedAt.toUtc().toIso8601String(),
          }),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        if (serverUpdatedAt != null && serverUpdatedAt != product.updatedAt) {
          await _products.put(product.copyWith(updatedAt: serverUpdatedAt));
        }
      } catch (error, stackTrace) {
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.catalogProducts,
            recordId: product.id,
            message:
                'Gagal mengirim produk ${product.name}. ${summarizeSyncError(error, entity: 'products')}',
          ),
        );
        debugPrint('Supabase catalog push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<bool> _pushBoxes() async {
    var ok = true;
    for (final box in _boxes.getAll()) {
      if (box.syncStatus == SyncStatus.synced) {
        continue;
      }
      if (!_isUuid(box.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.productionBoxes,
            recordId: box.id,
            message:
                'Box ${box.boxNumber} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      final order = _workOrders.getById(box.workOrderId);
      final packaging = _packagingTypes.getById(box.packagingTypeId);
      final sequence = ProductionCodes.sequenceOf(box.boxNumber);
      if (order == null || packaging == null || sequence == null) {
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.productionBoxes,
            recordId: box.id,
            message:
                'Box ${box.boxNumber} tidak dapat dikirim: referensi work order/kemasan tidak lengkap',
            retryable: false,
          ),
        );
        continue;
      }
      try {
        await _boxes.put(box.copyWith(syncStatus: SyncStatus.syncing));
        final remoteRow = await _remote.upsert(
          SupabaseTables.productionBoxes,
          _stamp({
            'id': box.id,
            'unique_code': box.uniqueCode,
            'work_order_code': order.woNumber,
            'packaging_name': packaging.name,
            'max_capacity': box.maxCapacity,
            'current_counter': box.contentCounter,
            'box_number': sequence,
            'status': box.currentStatus.storageValue,
            'variance_reason': _inbounds
                ?.findByProductionBox(box.id)
                ?.varianceReason,
            'updated_at': box.updatedAt.toUtc().toIso8601String(),
          }),
        );
        await _boxes.put(
          box.copyWith(
            syncStatus: SyncStatus.synced,
            lastSyncedAt: DateTime.now().toUtc(),
            updatedAt: _serverUpdatedAt(remoteRow) ?? box.updatedAt,
          ),
        );
      } catch (error, stackTrace) {
        ok = false;
        _hadRunError = true;
        await _boxes.put(box.copyWith(syncStatus: SyncStatus.failed));
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.productionBoxes,
            recordId: box.id,
            message:
                'Gagal mengirim box ${box.boxNumber}. ${summarizeSyncError(error, entity: 'production_boxes')}',
          ),
        );
        debugPrint('Supabase box push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<void> _pullPackaging() async {
    final rows = await _remote.fetchAll(SupabaseTables.packagingTypes);
    for (final row in rows) {
      final incoming = _packaging(row);
      if (_isPendingDelete(SupabaseTables.packagingTypes, incoming.id)) {
        continue;
      }
      final current = _packagingTypes.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await _packagingTypes.put(incoming);
    }
  }

  Future<void> _pullWorkOrders() async {
    final rows = await _remote.fetchAll(SupabaseTables.workOrders);
    for (final row in rows) {
      final current = _workOrders.getById(row['id'] as String);
      if (_isPendingDelete(SupabaseTables.workOrders, row['id'] as String)) {
        continue;
      }
      final incoming = _workOrder(row, current);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await _workOrders.put(incoming);
    }
  }

  Future<void> _pullProducts() async {
    final rows = await _remote.fetchAll(SupabaseTables.catalogProducts);
    for (final row in rows) {
      final incoming = _product(row);
      if (_isPendingDelete(SupabaseTables.catalogProducts, incoming.id)) {
        continue;
      }
      final current = _products.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await _products.put(incoming);
    }
  }

  Future<void> _pullBoxes() async {
    final rows = await _remote.fetchAll(SupabaseTables.productionBoxes);
    for (final row in rows) {
      final incoming = _box(row);
      if (incoming == null) continue;
      if (_isPendingDelete(SupabaseTables.productionBoxes, incoming.id)) {
        continue;
      }
      final current = _boxes.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await _boxes.put(incoming);
    }
  }

  /// Restores warehouse counts onto this device. A missing table or an empty
  /// read leaves the Hive receipts in place.
  Future<void> _pullReceipts() async {
    final inbounds = _inbounds;
    if (inbounds == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.warehouseReceipts);
    for (final row in rows) {
      final incoming = _receipt(row);
      if (incoming == null) continue;
      final current =
          inbounds.getById(incoming.id) ??
          inbounds.findByProductionBox(incoming.productionBoxId);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      if (current != null && current.id != incoming.id) {
        await inbounds.deleteById(current.id);
      }
      await inbounds.put(incoming);
    }
  }

  Future<void> _pushRejectScans() async {
    final scans = _scans;
    if (scans == null) return;
    for (final scan in scans.pendingSync()) {
      try {
        await scans.put(scan.copyWith(syncStatus: SyncStatus.syncing));
        final remoteRow = await _remote.upsert(
          SupabaseTables.rejectScans,
          _stamp(scan.toSyncJson()),
        );
        await scans.markSynced(
          scan.id,
          syncedAt: DateTime.now().toUtc(),
          serverUpdatedAt: _serverUpdatedAt(remoteRow),
        );
      } catch (error, stackTrace) {
        _hadRunError = true;
        await scans.put(scan.copyWith(syncStatus: SyncStatus.failed));
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.rejectScans,
            recordId: scan.id,
            message:
                'Gagal mengirim data reject ${scan.barcode}. ${summarizeSyncError(error, entity: 'reject_scans')}',
          ),
        );
        debugPrint('Supabase reject scan push failed: $error\n$stackTrace');
      }
    }
  }

  Future<void> _pullRejectScans() async {
    final scans = _scans;
    if (scans == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.rejectScans);
    for (final row in rows) {
      final incoming = _rejectScan(row);
      if (incoming == null) continue;
      final current = scans.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await scans.put(incoming);
    }
  }

  Future<bool> _pushUnits() async {
    final units = _units;
    if (units == null) return true;
    var ok = true;
    for (final unit in units.getAll()) {
      try {
        final remoteRow = await _remote.upsert(
          SupabaseTables.unitsOfMeasure,
          _stamp(unit.toSyncJson()),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        if (serverUpdatedAt != null && serverUpdatedAt != unit.updatedAt) {
          await units.put(unit.copyWith(updatedAt: serverUpdatedAt));
        }
      } catch (error, stackTrace) {
        if (unit.systemDefined && _isImmutableSystemUnitError(error)) {
          // Server rejects updates to seeded system units; they are immutable.
          continue;
        }
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.unitsOfMeasure,
            recordId: unit.id,
            message:
                'Gagal mengirim satuan ${unit.code}. ${summarizeSyncError(error, entity: 'units_of_measure')}',
          ),
        );
        debugPrint('Supabase units push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<void> _pullUnits() async {
    final units = _units;
    if (units == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.unitsOfMeasure);
    for (final row in rows) {
      final incoming = _unit(row);
      if (incoming == null) continue;
      if (_isPendingDelete(SupabaseTables.unitsOfMeasure, incoming.id)) {
        continue;
      }
      final current = units.getById(incoming.id);
      final remoteAt = incoming.updatedAt ?? incoming.createdAt;
      if (remoteAt != null && _keepsLocal(current?.updatedAt, remoteAt)) {
        continue;
      }
      await units.put(incoming);
    }
  }

  Future<bool> _pushInventoryItems() async {
    final items = _items;
    if (items == null) return true;
    var ok = true;
    for (final item in items.getAll()) {
      if (!_isUuid(item.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.inventoryItems,
            recordId: item.id,
            message:
                'Item inventori ${item.code} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      try {
        final remoteRow = await _remote.upsert(
          SupabaseTables.inventoryItems,
          _stamp(item.toSyncJson()),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        if (serverUpdatedAt != null && serverUpdatedAt != item.updatedAt) {
          await items.put(item.copyWith(updatedAt: serverUpdatedAt));
        }
      } catch (error, stackTrace) {
        final isCodeConflict =
            error is PostgrestException &&
            error.code == '23505' &&
            '${error.message} ${error.details}'.contains(
              'inventory_items_account_code_upper_idx',
            );
        if (isCodeConflict && await _reconcileInventoryItemCodeConflict(item)) {
          _health?.reportIssue(
            SyncIssue(
              scope: _scope,
              table: SupabaseTables.inventoryItems,
              recordId: item.id,
              message:
                  'Item inventori ${item.code} diselaraskan dengan data server (kode sama, id berbeda)',
            ),
          );
          continue;
        }
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.inventoryItems,
            recordId: item.id,
            message:
                'Gagal mengirim item inventori ${item.code}. ${summarizeSyncError(error, entity: 'inventory_items')}',
          ),
        );
        debugPrint('Supabase inventory push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<bool> _reconcileInventoryItemCodeConflict(
    InventoryItemModel local,
  ) async {
    final items = _items;
    if (items == null) return false;
    try {
      final rows = await _remote.fetchAll(SupabaseTables.inventoryItems);
      final localCode = local.code.trim().toUpperCase();
      Map<String, dynamic>? match;
      for (final row in rows) {
        final code = row['code'];
        if (code is String && code.trim().toUpperCase() == localCode) {
          match = row;
          break;
        }
      }
      if (match == null) return false;
      final remote = _inventoryItem(match);
      if (remote == null || remote.id == local.id) return false;

      final boms = _boms;
      if (boms != null) {
        for (final bom in boms.getAll()) {
          var changed = false;
          final newParentId = bom.parentItemId == local.id
              ? remote.id
              : bom.parentItemId;
          if (newParentId != bom.parentItemId) changed = true;
          final newLines = <BomLineModel>[];
          for (final line in bom.lines) {
            if (line.itemId == local.id) {
              changed = true;
              newLines.add(
                BomLineModel(
                  id: line.id,
                  itemId: remote.id,
                  quantityUnits: line.quantityUnits,
                  uomId: line.uomId,
                  level: line.level,
                  scrapUnits: line.scrapUnits,
                  phase: line.phase,
                  position: line.position,
                ),
              );
            } else {
              newLines.add(line);
            }
          }
          if (changed) {
            await boms.put(
              BillOfMaterialsModel(
                id: bom.id,
                code: bom.code,
                parentItemId: newParentId,
                version: bom.version,
                baseQuantityUnits: bom.baseQuantityUnits,
                baseUomId: bom.baseUomId,
                statusIndex: bom.statusIndex,
                notes: bom.notes,
                lines: newLines,
                createdAt: bom.createdAt,
                updatedAt: DateTime.now().toUtc(),
                parentCatalogId: bom.parentCatalogId,
                orderQuantityUnits: bom.orderQuantityUnits,
                orderUomId: bom.orderUomId,
              ),
            );
          }
        }
      }

      if (items.getById(local.id) != null) {
        await items.deleteById(local.id);
      }
      final merged = InventoryItemModel(
        id: remote.id,
        code: remote.code,
        name: remote.name,
        kindIndex: remote.kindIndex,
        categoryIndex: remote.categoryIndex,
        sectorIndex: remote.sectorIndex,
        baseUomId: remote.baseUomId,
        description: remote.description,
        active: remote.active,
        stockUnits: local.updatedAt.isAfter(remote.updatedAt)
            ? local.stockUnits
            : remote.stockUnits,
        createdAt: remote.createdAt,
        updatedAt: local.updatedAt.isAfter(remote.updatedAt)
            ? local.updatedAt
            : remote.updatedAt,
      );
      await items.put(merged);
      return true;
    } catch (e, st) {
      debugPrint('Supabase inventory code-conflict reconcile failed: $e\n$st');
      return false;
    }
  }

  Future<void> _pullInventoryItems() async {
    final items = _items;
    if (items == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.inventoryItems);
    for (final row in rows) {
      final incoming = _inventoryItem(row);
      if (incoming == null) continue;
      if (_isPendingDelete(SupabaseTables.inventoryItems, incoming.id)) {
        continue;
      }
      final current = items.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await items.put(incoming);
    }
  }

  Future<bool> _pushBillsOfMaterials() async {
    final boms = _boms;
    if (boms == null) return true;
    var ok = true;
    for (final bom in boms.getAll()) {
      if (!_isUuid(bom.id)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.billsOfMaterials,
            recordId: bom.id,
            message:
                'BOM ${bom.code} dilewati: id lokal bukan UUID dan tidak dapat disinkronkan ke server',
            retryable: false,
          ),
        );
        continue;
      }
      final parentItemId = bom.parentItemId;
      final items = _items;
      if (!_isUuid(parentItemId) ||
          (items != null && items.getById(parentItemId) == null)) {
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.billsOfMaterials,
            recordId: bom.id,
            message:
                'BOM ${bom.code} dilewati: item induk inventori belum valid/tersedia lokal untuk sinkronisasi',
          ),
        );
        continue;
      }
      try {
        final remoteRow = await _remote.upsert(
          SupabaseTables.billsOfMaterials,
          _stamp(bom.toSyncJson()),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        if (serverUpdatedAt != null && serverUpdatedAt != bom.updatedAt) {
          await boms.put(bom.copyWith(updatedAt: serverUpdatedAt));
        }
      } catch (error, stackTrace) {
        final isMissingParentFk =
            error is PostgrestException &&
            error.code == '23503' &&
            '${error.message} ${error.details}'.contains(
              'bills_of_materials_parent_item_tenant_fkey',
            );
        if (isMissingParentFk) {
          _health?.reportIssue(
            SyncIssue(
              scope: _scope,
              table: SupabaseTables.billsOfMaterials,
              recordId: bom.id,
              message:
                  'BOM ${bom.code} dilewati: item induk belum ada di server. ${summarizeSyncError(error, entity: 'bills_of_materials')}',
            ),
          );
          debugPrint('Supabase bom push skipped (missing parent item): $error');
          continue;
        }
        ok = false;
        _hadRunError = true;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.billsOfMaterials,
            recordId: bom.id,
            message:
                'Gagal mengirim BOM ${bom.code}. ${summarizeSyncError(error, entity: 'bills_of_materials')}',
          ),
        );
        debugPrint('Supabase bom push failed: $error\n$stackTrace');
      }
    }
    return ok;
  }

  Future<void> _pullBillsOfMaterials() async {
    final boms = _boms;
    if (boms == null) return;
    final rows = await _remote.fetchAll(SupabaseTables.billsOfMaterials);
    for (final row in rows) {
      final incoming = _billOfMaterials(row);
      if (incoming == null) continue;
      if (_isPendingDelete(SupabaseTables.billsOfMaterials, incoming.id)) {
        continue;
      }
      final current = boms.getById(incoming.id);
      if (_keepsLocal(current?.updatedAt, incoming.updatedAt)) continue;
      await boms.put(incoming);
    }
  }

  UnitOfMeasureModel? _unit(Map<String, dynamic> row) {
    final id = row['id'];
    final code = row['code'];
    final nameId = row['name_id'];
    final nameEn = row['name_en'];
    final dimension = _dimension(row['dimension']);
    final factorUnits = _intOrNull(row['factor_units']);
    if (id is! String ||
        code is! String ||
        nameId is! String ||
        nameEn is! String ||
        dimension == null ||
        factorUnits == null ||
        factorUnits <= 0) {
      return null;
    }
    final updatedAt = row['updated_at'] == null
        ? null
        : _time(row['updated_at']);
    final createdAt = row['created_at'] == null
        ? updatedAt
        : _time(row['created_at']);
    return UnitOfMeasureModel(
      id: id,
      code: code,
      nameId: nameId,
      nameEn: nameEn,
      dimensionIndex: dimension.index,
      factorUnits: factorUnits,
      systemDefined: row['system_defined'] == true,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  InventoryItemModel? _inventoryItem(Map<String, dynamic> row) {
    final id = row['id'];
    final code = row['code'];
    final name = row['name'];
    final kind = _itemKind(row['kind']);
    final category = _stockCategory(row['category']);
    final sector = _sector(row['sector']);
    final baseUomId = row['base_uom_id'];
    final stockUnits = _intOrNull(row['stock_units']);
    if (id is! String ||
        code is! String ||
        name is! String ||
        kind == null ||
        category == null ||
        sector == null ||
        baseUomId is! String ||
        stockUnits == null ||
        stockUnits < 0) {
      return null;
    }
    final updatedAt = _time(row['updated_at']);
    return InventoryItemModel(
      id: id,
      code: code,
      name: name,
      kindIndex: kind.index,
      categoryIndex: category.index,
      sectorIndex: sector.index,
      baseUomId: baseUomId,
      description: (row['description'] as String?) ?? '',
      active: row['active'] != false,
      stockUnits: stockUnits,
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
    );
  }

  MeasureDimension? _dimension(Object? value) {
    if (value is! String) return null;
    for (final item in MeasureDimension.values) {
      if (item.name == value) return item;
    }
    return null;
  }

  ItemKind? _itemKind(Object? value) {
    if (value is! String) return null;
    for (final item in ItemKind.values) {
      if (item.name == value) return item;
    }
    return null;
  }

  StockCategory? _stockCategory(Object? value) {
    if (value is! String) return null;
    for (final item in StockCategory.values) {
      if (item.name == value) return item;
    }
    return null;
  }

  ManufacturingSector? _sector(Object? value) {
    if (value is! String) return null;
    for (final item in ManufacturingSector.values) {
      if (item.name == value) return item;
    }
    return null;
  }

  BillOfMaterialsModel? _billOfMaterials(Map<String, dynamic> row) {
    final id = row['id'];
    final code = row['code'];
    final parentItemId = row['parent_item_id'];
    final version = row['version'];
    final baseUomId = row['base_uom_id'];
    final status = _bomStatus(row['status']);
    final baseQuantityUnits = _intOrNull(row['base_quantity_units']);
    if (id is! String ||
        code is! String ||
        parentItemId is! String ||
        version is! String ||
        baseUomId is! String ||
        status == null ||
        baseQuantityUnits == null ||
        baseQuantityUnits <= 0) {
      return null;
    }
    final lines = _bomLines(row['lines']);
    if (lines == null) return null;
    final updatedAt = _time(row['updated_at']);
    final orderQuantityUnits = _intOrNull(row['order_quantity_units']);
    final orderUomId = row['order_uom_id'];
    return BillOfMaterialsModel(
      id: id,
      code: code,
      parentItemId: parentItemId,
      version: version,
      baseQuantityUnits: baseQuantityUnits,
      baseUomId: baseUomId,
      statusIndex: status.index,
      notes: (row['notes'] as String?) ?? '',
      lines: lines,
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
      parentCatalogId: (row['parent_catalog_id'] as String?) ?? '',
      orderQuantityUnits: orderQuantityUnits,
      orderUomId: orderUomId is String ? orderUomId : '',
    );
  }

  List<BomLineModel>? _bomLines(Object? value) {
    if (value == null) return const [];
    if (value is! List) return null;
    final lines = <BomLineModel>[];
    for (final entry in value) {
      if (entry is! Map) return null;
      final line = BomLineModel.fromSyncJson(
        entry.map((key, item) => MapEntry('$key', item)),
      );
      if (line == null) return null;
      lines.add(line);
    }
    return lines;
  }

  BomStatus? _bomStatus(Object? value) {
    if (value is! String) return null;
    for (final item in BomStatus.values) {
      if (item.name == value) return item;
    }
    return null;
  }

  RejectScanModel? _rejectScan(Map<String, dynamic> row) {
    final id = row['id'];
    final barcode = row['barcode'];
    final workOrderId = row['work_order_id'];
    final productName = row['product_name'];
    if (id is! String ||
        barcode is! String ||
        workOrderId is! String ||
        productName is! String) {
      return null;
    }
    final updatedAt = _time(row['updated_at']);
    final boxNumber = row['box_number'];
    final qrData = row['qr_data'];
    return RejectScanModel(
      id: id,
      barcode: barcode,
      workOrderId: workOrderId,
      productName: productName,
      boxNumber: boxNumber is String && boxNumber.trim().isNotEmpty
          ? boxNumber.trim()
          : null,
      qrData: qrData is String && qrData.trim().isNotEmpty
          ? qrData.trim()
          : null,
      stage: RepairStage.fromStorage(row['stage'] as String?),
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
    );
  }

  /// True when the Hive row is as new as the server row and must be kept.
  bool _keepsLocal(DateTime? local, DateTime remote) {
    if (local == null) return false;
    return !local.toUtc().isBefore(remote.toUtc());
  }

  PackagingTypeModel _packaging(Map<String, dynamic> row) {
    final updatedAt = _time(row['updated_at']);
    final name = row['name'] as String;
    final code = (row['code'] as String?)?.trim();
    return PackagingTypeModel(
      id: row['id'] as String,
      code: code == null || code.isEmpty ? _codeFromName(name) : code,
      name: name,
      maxCapacity: _int(row['max_capacity']),
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
    );
  }

  WorkOrderModel _workOrder(Map<String, dynamic> row, WorkOrderModel? current) {
    final updatedAt = _time(row['updated_at']);
    final createdAt = row['created_at'] == null
        ? current?.createdAt ?? updatedAt
        : _time(row['created_at']);
    final target =
        _intOrNull(row['target_quantity']) ?? current?.targetQuantity ?? 1;
    return WorkOrderModel(
      id: row['id'] as String,
      woNumber: row['wo_code'] as String,
      productName: row['product_name'] as String,
      barcode: (row['barcode'] as String?) ?? current?.barcode ?? '',
      targetQuantity: target,
      packagingTypeId:
          row['packaging_type_id'] as String? ?? current?.packagingTypeId,
      status: _orderStatus(row, current),
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
    );
  }

  CatalogProductModel _product(Map<String, dynamic> row) {
    final updatedAt = _time(row['updated_at']);
    return CatalogProductModel(
      id: row['id'] as String,
      name: row['name'] as String,
      barcode: row['barcode'] as String,
      isRegistered: row['is_registered'] == true,
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
    );
  }

  ProductionBoxModel? _box(Map<String, dynamic> row) {
    final order = _orderByCode(row['work_order_code'] as String);
    final packaging = _packagingByName(row['packaging_name'] as String);
    if (order == null || packaging == null) return null;
    final updatedAt = _time(row['updated_at']);
    final status = _boxStatus(row['status'] as String);
    final number = ProductionCodes.boxNumber(_int(row['box_number']));
    final code = row['unique_code'] as String;
    final current = _boxes.getById(row['id'] as String);
    return ProductionBoxModel(
      id: row['id'] as String,
      boxNumber: number,
      uniqueCode: code,
      qrData: code,
      workOrderId: order.id,
      packagingTypeId: packaging.id,
      maxCapacity: _int(row['max_capacity']),
      contentCounter: _int(row['current_counter']),
      currentStatus: status,
      createdAt: current?.createdAt ?? updatedAt,
      updatedAt: updatedAt,
      inTransitAt: switch (status) {
        ProductionBoxStatus.inProduction => null,
        ProductionBoxStatus.inTransit => current?.inTransitAt ?? updatedAt,
        ProductionBoxStatus.qcPassed => current?.inTransitAt ?? updatedAt,
        ProductionBoxStatus.locked => current?.inTransitAt,
        ProductionBoxStatus.completed => current?.inTransitAt,
        ProductionBoxStatus.observation => current?.inTransitAt ?? updatedAt,
        ProductionBoxStatus.dispositioned => current?.inTransitAt,
      },
      completedAt: status == ProductionBoxStatus.completed
          ? current?.completedAt ?? updatedAt
          : null,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
      mixLines: current?.mixLines,
      isRepack: row['is_repack'] as bool? ?? current?.isRepack ?? false,
    );
  }

  WarehouseInboundModel? _receipt(Map<String, dynamic> row) {
    final updatedAt = _time(row['updated_at']);
    final expected = _int(row['expected_quantity']);
    final received = _int(row['received_quantity']);
    final reason = (row['variance_reason'] as String?)?.trim();
    if (received != expected && (reason == null || reason.isEmpty)) {
      return null;
    }
    final claimed = row['reject_quantity'] == null
        ? 0
        : _int(row['reject_quantity']);
    final claimReason = (row['reject_reason'] as String?)?.trim();
    final hasClaim =
        claimed > 0 &&
        claimed <= received &&
        claimReason != null &&
        claimReason.isNotEmpty;
    return WarehouseInboundModel(
      id: row['id'] as String,
      productionBoxId: row['production_box_id'] as String,
      expectedQuantity: expected,
      receivedQuantity: received,
      varianceReason: received == expected ? null : reason,
      rejectQuantity: hasClaim ? claimed : 0,
      rejectReason: hasClaim ? claimReason : null,
      createdAt: row['created_at'] == null
          ? updatedAt
          : _time(row['created_at']),
      updatedAt: updatedAt,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
    );
  }

  WorkOrderStatus _orderStatus(
    Map<String, dynamic> row,
    WorkOrderModel? current,
  ) {
    return switch (row['status']) {
      'in_progress' => WorkOrderStatus.inProgress,
      'closed' => WorkOrderStatus.closed,
      'pending_planning' => WorkOrderStatus.pendingPlanning,
      'released' => WorkOrderStatus.released,
      'open' => WorkOrderStatus.open,
      _ =>
        row['is_active'] == false
            ? WorkOrderStatus.closed
            : current?.status ?? WorkOrderStatus.released,
    };
  }

  ProductionBoxStatus _boxStatus(String value) {
    try {
      return ProductionBoxStatus.fromStorage(value);
    } on FormatException {
      if (value == ProductionBoxStatus.completed.storageValue) {
        return ProductionBoxStatus.completed;
      }
      return ProductionBoxStatus.inTransit;
    }
  }

  WorkOrderModel? _orderByCode(String code) {
    for (final order in _workOrders.getAll()) {
      if (order.woNumber == code) return order;
    }
    return null;
  }

  PackagingTypeModel? _packagingByName(String name) {
    for (final type in _packagingTypes.getAll()) {
      if (type.name == name) return type;
    }
    return null;
  }

  bool _isPendingDelete(String table, String id) {
    final token = '$table|$id';
    return _pendingDeletes.contains(token) || _storedDeletes().contains(token);
  }

  Set<String> _storedDeletes() {
    return _preferences?.getStringList(_deleteKey)?.toSet() ?? const {};
  }

  Future<void> _rememberDelete(String table, String id) async {
    final token = '$table|$id';
    _pendingDeletes.add(token);
    final stored = _storedDeletes().toList();
    if (!stored.contains(token)) {
      await _preferences?.setStringList(_deleteKey, [...stored, token]);
    }
  }

  Future<void> _forgetDelete(String table, String id) async {
    final token = '$table|$id';
    _pendingDeletes.remove(token);
    final stored = _storedDeletes().toList()..remove(token);
    await _preferences?.setStringList(_deleteKey, stored);
  }

  String _codeFromName(String name) {
    final slug = name
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) return 'PKG';
    return slug.length > 16 ? slug.substring(0, 16) : slug;
  }

  int _int(Object? value) {
    final parsed = _intOrNull(value);
    if (parsed == null) {
      throw FormatException('Expected a number, got $value');
    }
    return parsed;
  }

  int? _intOrNull(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  DateTime _time(Object? value) {
    if (value is DateTime) return value.toUtc();
    if (value is String) return DateTime.parse(value).toUtc();
    throw const FormatException('Expected a timestamp');
  }

  DateTime? _serverUpdatedAt(Map<String, dynamic>? row) {
    final raw = row?['updated_at'];
    if (raw == null) return null;
    return _time(raw);
  }
}
