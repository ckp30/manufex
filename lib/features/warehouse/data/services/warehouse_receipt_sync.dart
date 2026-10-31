import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/sync_gate.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_api.dart';

/// Sends completed receipts when the device reconnects.
class WarehouseReceiptSync {
  WarehouseReceiptSync({
    required WarehouseReceiptApi api,
    required RemoteTableApi remote,
    required ProductionBoxLocalService boxes,
    required WorkOrderLocalService workOrders,
    required PackagingTypeLocalService packagingTypes,
    required WarehouseInboundLocalService inbounds,
    required bool Function() isReady,
    required Future<bool> Function() isOnline,
    TenantContext? tenant,
    Stream<bool>? onOnline,
    SyncGate? gate,
  }) : _api = api,
       _remote = remote,
       _boxes = boxes,
       _workOrders = workOrders,
       _packagingTypes = packagingTypes,
       _inbounds = inbounds,
       _isReady = isReady,
       _isOnline = isOnline,
       _tenant =
           tenant ??
           TenantContext(
             hasSession: () => false,
             resolveAccountId: () async => null,
           ),
       _onOnline = onOnline,
       _gate = gate ?? SyncGate();

  final WarehouseReceiptApi _api;
  final RemoteTableApi _remote;
  final ProductionBoxLocalService _boxes;
  final WorkOrderLocalService _workOrders;
  final PackagingTypeLocalService _packagingTypes;
  final WarehouseInboundLocalService _inbounds;
  final bool Function() _isReady;
  final Future<bool> Function() _isOnline;
  final TenantContext _tenant;
  final Stream<bool>? _onOnline;
  final SyncGate _gate;

  Future<void>? _inFlight;
  StreamSubscription<bool>? _subscription;

  Future<void> start() async {
    await sync();
    _subscription ??= _onOnline?.listen((online) {
      if (online) unawaited(sync());
    });
  }

  Future<void> sync() {
    final existing = _inFlight;
    if (existing != null) return existing;
    late final Future<void> run;
    run = _run().whenComplete(() {
      if (identical(_inFlight, run)) _inFlight = null;
    });
    _inFlight = run;
    return run;
  }

  Future<void> _run() {
    return _gate.run(() async {
      try {
        if (!await _isOnline()) return;
        if (!_tenant.hasSession) return;
        final accountId = await _tenant.accountId();
        if (accountId == null || accountId.isEmpty) return;
        for (final inbound in _inbounds.pendingSync()) {
          final box = _boxes.getById(inbound.productionBoxId);
          if (box != null &&
              box.currentStatus != ProductionBoxStatus.completed) {
            continue;
          }
          final order = box == null
              ? null
              : _workOrders.getById(box.workOrderId);
          final packaging = box == null
              ? null
              : _packagingTypes.getById(box.packagingTypeId);
          final sequence = box == null
              ? null
              : ProductionCodes.sequenceOf(box.boxNumber);
          final syncedAt = (box?.updatedAt ?? inbound.updatedAt).toUtc();
          try {
            var boxDelivered = false;
            if (_api.deliversRemotely &&
                box != null &&
                order != null &&
                sequence != null) {
              await _api.postReceipt({
                'id': inbound.id,
                'box_id': box.id,
                'unique_code': box.uniqueCode,
                'work_order_code': order.woNumber,
                'box_number': box.boxNumber,
                'expected_quantity': inbound.expectedQuantity,
                'received_quantity': inbound.receivedQuantity,
                'variance_reason': inbound.varianceReason,
                'reject_quantity': inbound.rejectQuantity,
                'reject_reason': inbound.rejectReason,
                'status': ProductionBoxStatus.completed.storageValue,
              });
              boxDelivered = true;
            }
            var receiptDelivered = false;
            if (_isReady()) {
              if (box != null &&
                  order != null &&
                  packaging != null &&
                  sequence != null) {
                await _remote.upsert(
                  SupabaseTables.productionBoxes,
                  _tenant.stamp({
                    'id': box.id,
                    'unique_code': box.uniqueCode,
                    'work_order_code': order.woNumber,
                    'packaging_name': packaging.name,
                    'max_capacity': box.maxCapacity,
                    'current_counter': box.contentCounter,
                    'box_number': sequence,
                    'status': ProductionBoxStatus.completed.storageValue,
                    'variance_reason': inbound.varianceReason,
                    'updated_at': syncedAt.toIso8601String(),
                  }, accountId),
                );
                boxDelivered = true;
              }
              try {
                await _remote.upsert(
                  SupabaseTables.warehouseReceipts,
                  _tenant.stamp({
                    'id': inbound.id,
                    'production_box_id': inbound.productionBoxId,
                    'expected_quantity': inbound.expectedQuantity,
                    'received_quantity': inbound.receivedQuantity,
                    'variance_reason': inbound.varianceReason,
                    'reject_quantity': inbound.rejectQuantity,
                    'reject_reason': inbound.rejectReason,
                    'created_at': inbound.createdAt.toUtc().toIso8601String(),
                    'updated_at': inbound.updatedAt.toUtc().toIso8601String(),
                  }, accountId),
                );
                receiptDelivered = true;
              } catch (error, stackTrace) {
                debugPrint('Warehouse receipt row failed: $error\n$stackTrace');
              }
            }
            if (box != null && boxDelivered) {
              await _boxes.markSynced(box.id, syncedAt: syncedAt);
            }
            if (receiptDelivered || (!_isReady() && boxDelivered)) {
              await _inbounds.markSynced(inbound.id, syncedAt: syncedAt);
            }
          } catch (error, stackTrace) {
            debugPrint('Warehouse receipt sync failed: $error\n$stackTrace');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('Warehouse receipt sync failed: $error\n$stackTrace');
      }
    });
  }
}
