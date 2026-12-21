import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/packaging_type.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:manufex/features/production/domain/rules/work_order_rules.dart';
import 'package:uuid/uuid.dart';

class ProductionFloorService {
  ProductionFloorService({
    required WorkOrderLocalService workOrders,
    required PackagingTypeLocalService packagingTypes,
    required ProductionBoxLocalService boxes,
    SupabaseCrudSync? sync,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _packagingTypes = packagingTypes,
       _boxes = boxes,
       _sync = sync,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final PackagingTypeLocalService _packagingTypes;
  final ProductionBoxLocalService _boxes;
  final SupabaseCrudSync? _sync;
  final Uuid _uuid;
  final DateTime Function() _clock;
  static final _boxNumberPattern = RegExp(r'^B-(\d+)$');

  void _scheduleSync() {
    final sync = _sync;
    if (sync == null) return;
    unawaited(sync.sync());
  }

  Future<FloorSnapshot> load({
    String? workOrderId,
    String? packagingTypeId,
  }) async {
    final selected = _resolveWorkOrder(workOrderId);
    if (selected == null) {
      return _snapshot();
    }
    final packagingId = _resolvePackagingId(selected, packagingTypeId);
    if (packagingId != null) {
      await _discardUnusedEmpties(
        workOrderId: selected.id,
        packagingTypeId: packagingId,
      );
      await _ensureActiveBox(
        workOrder: _workOrders.getByIdOrThrow(selected.id),
        packagingTypeId: packagingId,
      );
    }
    return _snapshot(workOrderId: selected.id, packagingTypeId: packagingId);
  }

  /// Adds one unit to the open box.
  ///
  /// When [current_counter] reaches the packaging `max_capacity`, the box is
  /// marked In-Transit, its QR payload is saved, and the next box opens at 0.
  Future<FloorMutation> incrementProduct({
    required String workOrderId,
    required String packagingTypeId,
  }) async {
    final workOrder = _workOrders.getById(workOrderId);
    final packaging = _packagingTypes.getById(packagingTypeId);
    if (workOrder == null || packaging == null) {
      throw const NotFoundException('Work order or packaging is missing.');
    }
    if (_produced(workOrder.id) >= workOrder.targetQuantity) {
      throw const CapacityException('Work order target is already met.');
    }
    if (MixBox.isName(packaging.name)) {
      return _incrementMix(workOrder: workOrder, packaging: packaging);
    }
    final active = _activeModel(workOrder.id, packaging.id);
    if (active == null) {
      throw const CapacityException('There is no open box for this packaging.');
    }

    final updated = await _boxes.incrementContent(active.id);
    ProductionLabel? sealedLabel;
    if (updated.contentCounter == updated.maxCapacity) {
      final sealed = await _sealFullBox(updated, workOrder.id);
      sealedLabel = _label(sealed);
    }

    await _refreshOrderStatus(workOrder.id);
    if (sealedLabel != null &&
        _produced(workOrder.id) < workOrder.targetQuantity) {
      await _openBox(_workOrders.getByIdOrThrow(workOrder.id), packaging);
    }
    _scheduleSync();

    return FloorMutation(
      snapshot: _snapshot(
        workOrderId: workOrder.id,
        packagingTypeId: packaging.id,
      ),
      sealedLabel: sealedLabel,
    );
  }

  /// Adds one leftover to the shared mix box.
  ///
  /// The unit is accepted only when this work order has fewer than 12 pieces
  /// still to pack, and the product belongs to the same family as the box.
  Future<FloorMutation> _incrementMix({
    required WorkOrderModel workOrder,
    required PackagingTypeModel packaging,
  }) async {
    if (_remainder(workOrder) >= MixBox.capacity) {
      throw const CapacityException(MixBox.leftoverTooLarge);
    }
    final active = await _prepareMixBox(workOrder, packaging);
    final lines = MixLines.parse(active.mixLines);
    lines[workOrder.id] = (lines[workOrder.id] ?? 0) + 1;
    final total = lines.values.fold<int>(0, (sum, count) => sum + count);
    final now = _clock();
    var updated = active.copyWith(
      mixLines: MixLines.encode(lines),
      contentCounter: total,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _boxes.put(updated);
    ProductionLabel? sealedLabel;
    if (updated.contentCounter == updated.maxCapacity) {
      updated = await _sealFullBox(updated, updated.workOrderId);
      sealedLabel = _label(updated);
    }
    await _refreshOrderStatus(workOrder.id);
    if (sealedLabel != null &&
        _remainder(_workOrders.getByIdOrThrow(workOrder.id)) > 0 &&
        _remainder(_workOrders.getByIdOrThrow(workOrder.id)) <
            MixBox.capacity) {
      await _openBox(_workOrders.getByIdOrThrow(workOrder.id), packaging);
    }
    _scheduleSync();
    return FloorMutation(
      snapshot: _snapshot(
        workOrderId: workOrder.id,
        packagingTypeId: packaging.id,
      ),
      sealedLabel: sealedLabel,
    );
  }

  Future<ProductionBoxModel> _prepareMixBox(
    WorkOrderModel workOrder,
    PackagingTypeModel packaging,
  ) async {
    var active = _activeMix(workOrder.id);
    if (active == null) return _openBox(workOrder, packaging);
    if (active.contentCounter == 0 && active.workOrderId != workOrder.id) {
      final number = ProductionCodes.boxNumber(
        _nextSequence(workOrder.id, exceptBoxId: active.id),
      );
      active = active.copyWith(
        workOrderId: workOrder.id,
        boxNumber: number,
        updatedAt: _clock(),
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
      await _boxes.put(active);
      return active;
    }
    final key = _familyKey(active);
    final incoming = MixBox.familyOf(workOrder.productName).key;
    if (key != null && key != incoming) {
      throw const CapacityException(MixBox.differentProduct);
    }
    return active;
  }

  WorkOrderModel? _resolveWorkOrder(String? workOrderId) {
    if (workOrderId != null) {
      final selected = _workOrders.getById(workOrderId);
      if (selected != null) return selected;
    }
    final orders = _workOrders.getAll();
    if (orders.isEmpty) return null;
    for (final order in orders) {
      if (order.status == WorkOrderStatus.inProgress) return order;
    }
    orders.sort((a, b) => a.woNumber.compareTo(b.woNumber));
    return orders.first;
  }

  String? _resolvePackagingId(WorkOrderModel workOrder, String? requestedId) {
    final candidate = requestedId ?? workOrder.packagingTypeId;
    if (candidate != null && _packagingTypes.getById(candidate) != null) {
      return candidate;
    }
    final available = _packagingTypes.getAll();
    if (available.isEmpty) return null;
    available.sort((a, b) => a.name.compareTo(b.name));
    return available.first.id;
  }

  Future<void> _discardUnusedEmpties({
    required String workOrderId,
    required String packagingTypeId,
  }) async {
    final stale = _boxes.findByWorkOrder(workOrderId).where((box) {
      return box.packagingTypeId != packagingTypeId &&
          box.currentStatus == ProductionBoxStatus.inProduction &&
          box.contentCounter == 0;
    });
    for (final box in stale) {
      await _boxes.deleteById(box.id);
    }
    if (_isMixPackagingId(packagingTypeId)) return;
    for (final box in _openMixBoxes()) {
      if (box.contentCounter > 0) continue;
      await _boxes.deleteById(box.id);
    }
  }

  Future<void> _ensureActiveBox({
    required WorkOrderModel workOrder,
    required String packagingTypeId,
  }) async {
    if (_isMixPackagingId(packagingTypeId)) {
      if (_openMixBoxes().isNotEmpty) return;
      if (_produced(workOrder.id) >= workOrder.targetQuantity) return;
      if (_remainder(workOrder) >= MixBox.capacity) return;
      final packaging = _packagingTypes.getById(packagingTypeId);
      if (packaging == null) return;
      await _openBox(workOrder, packaging);
      return;
    }
    if (_activeModel(workOrder.id, packagingTypeId) != null) return;
    if (_produced(workOrder.id) >= workOrder.targetQuantity) return;
    final packaging = _packagingTypes.getById(packagingTypeId);
    if (packaging == null) return;
    await _openBox(workOrder, packaging);
  }

  Future<ProductionBoxModel> _openBox(
    WorkOrderModel workOrder,
    PackagingTypeModel packaging,
  ) async {
    final boxNumber = ProductionCodes.boxNumber(_nextSequence(workOrder.id));
    final now = _clock();
    final id = _uuid.v4();
    final provisional = ProductionCodes.provisionalCode(boxId: id);
    final model = ProductionBoxModel(
      id: id,
      boxNumber: boxNumber,
      uniqueCode: provisional,
      qrData: provisional,
      workOrderId: workOrder.id,
      packagingTypeId: packaging.id,
      maxCapacity: packaging.maxCapacity,
      contentCounter: 0,
      currentStatus: ProductionBoxStatus.inProduction,
      createdAt: now,
      updatedAt: now,
    );
    await _boxes.put(model);
    return model;
  }

  Future<ProductionBoxModel> _sealFullBox(
    ProductionBoxModel box,
    String workOrderId,
  ) async {
    final sealedAt = _clock();
    final payload = ProductionCodes.sealedPayload(
      workOrderId: workOrderId,
      boxNumber: box.boxNumber,
      at: sealedAt,
    );
    final sealed = box.copyWith(
      uniqueCode: payload,
      qrData: payload,
      currentStatus: ProductionBoxStatus.inTransit,
      inTransitAt: sealedAt,
      updatedAt: sealedAt,
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _boxes.put(sealed);
    return sealed;
  }

  int _nextSequence(String workOrderId, {String? exceptBoxId}) {
    var maxSequence = 0;
    for (final box in _boxes.findByWorkOrder(workOrderId)) {
      if (box.id == exceptBoxId) continue;
      final match = _boxNumberPattern.firstMatch(box.boxNumber);
      final sequence = match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
      if (sequence > maxSequence) maxSequence = sequence;
    }
    return maxSequence + 1;
  }

  ProductionBoxModel? _activeModel(String workOrderId, String packagingTypeId) {
    if (_isMixPackagingId(packagingTypeId)) return _activeMix(workOrderId);
    final open = _boxes.findByWorkOrder(workOrderId).where((box) {
      return box.packagingTypeId == packagingTypeId &&
          box.currentStatus == ProductionBoxStatus.inProduction &&
          box.contentCounter < box.maxCapacity;
    }).toList();
    if (open.isEmpty) return null;
    open.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return open.first;
  }

  int _produced(String workOrderId) {
    return _boxes.getAll().fold<int>(0, (sum, box) {
      if (box.isRepack) return sum;
      return sum +
          MixLines.units(
            workOrderId: workOrderId,
            ownerId: box.workOrderId,
            contentCounter: box.contentCounter,
            mixLines: box.mixLines,
          );
    });
  }

  int _remainder(WorkOrderModel order) {
    final left = order.targetQuantity - _produced(order.id);
    return left < 0 ? 0 : left;
  }

  /// Selects the mix box. Leftovers under 12 of similar products share it.
  Future<FloorSnapshot> useMixBox({String? workOrderId}) async {
    final existing = _packagingByName(MixBox.name);
    final id =
        existing?.id ?? await _createPackaging(MixBox.name, MixBox.capacity);
    _scheduleSync();
    return load(workOrderId: workOrderId, packagingTypeId: id);
  }

  /// Seals the open mix box even when it is still under 12.
  Future<FloorMutation> closeMixBox({String? workOrderId}) async {
    final selected = _resolveWorkOrder(workOrderId);
    final box = selected == null ? _filledOpenMix() : _activeMix(selected.id);
    if (box == null ||
        box.contentCounter <= 0 ||
        !_isMixPackagingId(box.packagingTypeId)) {
      throw const CapacityException(MixBox.empty);
    }
    final sealed = await _sealFullBox(box, box.workOrderId);
    final touched = MixLines.parse(sealed.mixLines).keys;
    if (touched.isEmpty) {
      await _refreshOrderStatus(box.workOrderId);
    } else {
      for (final id in touched) {
        await _refreshOrderStatus(id);
      }
    }
    _scheduleSync();
    return FloorMutation(
      snapshot: await load(
        workOrderId: selected?.id ?? box.workOrderId,
        packagingTypeId: box.packagingTypeId,
      ),
      sealedLabel: _label(sealed),
    );
  }

  /// Selects a pack size. An existing size is reused; a new one is stored as
  /// "{capacity} pcs".
  Future<FloorSnapshot> useCapacity({
    required int maxCapacity,
    String? workOrderId,
  }) async {
    if (maxCapacity <= 0) {
      throw const CacheException('Capacity must be at least 1.');
    }
    final existing = _packagingByCapacity(maxCapacity);
    if (existing != null) {
      return load(workOrderId: workOrderId, packagingTypeId: existing.id);
    }
    return addPackaging(
      name: '$maxCapacity pcs',
      maxCapacity: maxCapacity,
      workOrderId: workOrderId,
    );
  }

  /// Saves a packaging name into the dropdown and selects it.
  ///
  /// The same name selects the existing row instead of creating a duplicate.
  Future<FloorSnapshot> addPackaging({
    required String name,
    required int maxCapacity,
    String? workOrderId,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const CacheException('Packaging name is required.');
    }
    if (maxCapacity <= 0) {
      throw const CacheException('Capacity must be at least 1.');
    }
    final existing = _packagingByName(trimmed);
    final id = existing?.id ?? await _createPackaging(trimmed, maxCapacity);
    _scheduleSync();
    return load(workOrderId: workOrderId, packagingTypeId: id);
  }

  Future<FloorSnapshot> deletePackaging({
    required String packagingTypeId,
    String? workOrderId,
  }) async {
    final used = _boxes.getAll().any(
      (box) => box.packagingTypeId == packagingTypeId,
    );
    if (used) {
      throw const CacheException(
        'This packaging is used by a box and cannot be deleted.',
      );
    }
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(
        SupabaseTables.packagingTypes,
        packagingTypeId,
      );
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    await _packagingTypes.deleteById(packagingTypeId);
    _scheduleSync();
    final fallback = workOrderId == null
        ? null
        : _resolvePackagingId(_workOrders.getByIdOrThrow(workOrderId), null);
    return load(workOrderId: workOrderId, packagingTypeId: fallback);
  }

  PackagingTypeModel? _packagingByCapacity(int capacity) {
    PackagingTypeModel? fallback;
    final named = '$capacity pcs'.toLowerCase();
    for (final type in _packagingTypes.getAll()) {
      if (type.maxCapacity != capacity || MixBox.isName(type.name)) continue;
      if (type.name.toLowerCase() == named) return type;
      fallback ??= type;
    }
    return fallback;
  }

  PackagingTypeModel? _packagingByName(String name) {
    final key = name.toLowerCase();
    for (final type in _packagingTypes.getAll()) {
      if (type.name.toLowerCase() == key) return type;
    }
    return null;
  }

  Future<String> _createPackaging(String name, int maxCapacity) async {
    final now = _clock();
    final id = _uuid.v4();
    final model = PackagingTypeModel(
      id: id,
      code: 'PKG-${id.substring(0, 8)}',
      name: name,
      maxCapacity: maxCapacity,
      createdAt: now,
      updatedAt: now,
    );
    await _packagingTypes.put(model);
    return id;
  }

  Future<void> _refreshOrderStatus(String workOrderId) async {
    final current = _workOrders.getById(workOrderId);
    if (current == null) return;
    final produced = _produced(workOrderId);
    final next = WorkOrderRules.progressStatus(
      current: current.status,
      producedQuantity: produced,
      targetQuantity: current.targetQuantity,
    );
    if (next != null) await _setStatus(workOrderId, next);
  }

  /// Explicit Start WO for released (or legacy open) work orders.
  Future<FloorSnapshot> startWorkOrder(String workOrderId) async {
    final current = _workOrders.getById(workOrderId);
    if (current == null) {
      throw const NotFoundException('Work order not found.');
    }
    WorkOrderRules.ensureCanStart(
      woNumber: current.woNumber,
      status: current.status,
    );
    await _setStatus(workOrderId, WorkOrderStatus.inProgress);
    _scheduleSync();
    return load(workOrderId: workOrderId);
  }

  Future<FloorSnapshot> completeWorkOrder(String workOrderId) async {
    final current = _workOrders.getById(workOrderId);
    if (current == null) {
      throw const NotFoundException('Work order not found.');
    }
    if (current.status == WorkOrderStatus.closed) {
      return load(workOrderId: workOrderId);
    }
    final produced = _produced(workOrderId);
    WorkOrderRules.ensureCanComplete(
      woNumber: current.woNumber,
      status: current.status,
      producedQuantity: produced,
      targetQuantity: current.targetQuantity,
    );
    await _setStatus(workOrderId, WorkOrderStatus.closed);
    _scheduleSync();
    return load(workOrderId: workOrderId);
  }

  ProductionLabel _label(ProductionBoxModel box) {
    final lines = MixLines.parse(box.mixLines);
    final owner = _workOrders.getById(box.workOrderId);
    if (lines.isEmpty) {
      return ProductionLabel(
        boxId: box.id,
        qrData: box.qrData,
        woNumber: owner?.woNumber ?? '',
        boxNumber: box.boxNumber,
        quantity: box.contentCounter,
      );
    }
    return ProductionLabel(
      boxId: box.id,
      qrData: box.qrData,
      woNumber: MixBox.name,
      boxNumber: box.boxNumber,
      quantity: box.contentCounter,
      detail: [
        for (final entry in lines.entries) _mixDetail(entry.key, entry.value),
      ],
    );
  }

  String _mixDetail(String workOrderId, int count) {
    final order = _workOrders.getById(workOrderId);
    if (order == null) return '$count';
    return '${order.woNumber} · ${order.productName} · $count';
  }

  List<ProductionBoxModel> _historyFor(String workOrderId) {
    return _boxes.getAll().where((box) {
      if (box.workOrderId == workOrderId) return true;
      return MixLines.units(
            workOrderId: workOrderId,
            ownerId: box.workOrderId,
            contentCounter: box.contentCounter,
            mixLines: box.mixLines,
          ) >
          0;
    }).toList();
  }

  List<ProductionBoxModel> _openMixBoxes() {
    final open = _boxes.getAll().where((box) {
      return _isMixPackagingId(box.packagingTypeId) &&
          box.currentStatus == ProductionBoxStatus.inProduction &&
          box.contentCounter < box.maxCapacity;
    }).toList();
    open.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return open;
  }

  ProductionBoxModel? _filledOpenMix() {
    for (final box in _openMixBoxes()) {
      if (box.contentCounter > 0) return box;
    }
    return null;
  }

  ProductionBoxModel? _activeMix(String workOrderId) {
    final open = _openMixBoxes();
    if (open.isEmpty) return null;
    final order = _workOrders.getById(workOrderId);
    final key = order == null ? null : MixBox.familyOf(order.productName).key;
    if (key != null) {
      for (final box in open) {
        if (box.contentCounter > 0 && _familyKey(box) == key) return box;
      }
    }
    for (final box in open) {
      if (box.contentCounter == 0) return box;
    }
    return open.first;
  }

  String? _familyKey(ProductionBoxModel box) {
    final lines = MixLines.parse(box.mixLines);
    final ids = lines.isEmpty ? [box.workOrderId] : lines.keys;
    for (final id in ids) {
      final order = _workOrders.getById(id);
      if (order != null) return MixBox.familyOf(order.productName).key;
    }
    return null;
  }

  bool _isMixPackagingId(String packagingTypeId) {
    final type = _packagingTypes.getById(packagingTypeId);
    return type != null && MixBox.isName(type.name);
  }

  Future<void> _setStatus(String workOrderId, WorkOrderStatus status) async {
    final current = _workOrders.getByIdOrThrow(workOrderId);
    if (current.status == status) return;
    await _workOrders.put(
      current.copyWith(
        status: status,
        updatedAt: DateTime.now(),
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      ),
    );
  }

  FloorSnapshot _snapshot({String? workOrderId, String? packagingTypeId}) {
    final workOrders =
        _workOrders.getAll().map((item) => item.toEntity()).toList()
          ..sort((a, b) => a.woNumber.compareTo(b.woNumber));
    final packagingTypes =
        _packagingTypes.getAll().map((item) => item.toEntity()).toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    final workOrder = _findWorkOrder(workOrders, workOrderId);
    final packaging = _findPackaging(packagingTypes, packagingTypeId);
    final history = workOrder == null
        ? const <ProductionBox>[]
        : (_historyFor(workOrder.id).map((item) => item.toEntity()).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
    final active = workOrder == null || packaging == null
        ? null
        : _activeModel(workOrder.id, packaging.id)?.toEntity();
    final daily = _dailyBatch();
    return FloorSnapshot(
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      workOrder: workOrder,
      packaging: packaging,
      activeBox: active,
      history: history,
      orderTotals: [
        for (final order in workOrders)
          WorkOrderScanTotal(
            workOrderId: order.id,
            woNumber: order.woNumber,
            productName: order.productName,
            scannedQuantity: _produced(order.id),
            targetQuantity: order.targetQuantity,
          ),
      ],
      producedQuantity: workOrder == null ? 0 : _produced(workOrder.id),
      dailyOrderCount: daily.count,
      dailyTargetQuantity: daily.target,
      dailyProducedQuantity: daily.produced,
    );
  }

  /// Today's batch is every work order created today, plus any order that is
  /// still open on the line.
  ({int count, int target, int produced}) _dailyBatch() {
    final today = _clock().toLocal();
    var count = 0;
    var target = 0;
    var produced = 0;
    for (final order in _workOrders.getAll()) {
      final created = order.createdAt.toLocal();
      final createdToday =
          created.year == today.year &&
          created.month == today.month &&
          created.day == today.day;
      final onLine = order.status != WorkOrderStatus.closed;
      if (!createdToday && !onLine) continue;
      count++;
      target += order.targetQuantity;
      produced += _produced(order.id);
    }
    return (count: count, target: target, produced: produced);
  }

  WorkOrder? _findWorkOrder(List<WorkOrder> orders, String? id) {
    if (id == null) return null;
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  PackagingType? _findPackaging(List<PackagingType> types, String? id) {
    if (id == null) return null;
    for (final type in types) {
      if (type.id == id) return type;
    }
    return null;
  }
}
