import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_manifest.dart';
import 'package:manufex/features/warehouse/domain/warehouse_item_lookup.dart';
import 'package:uuid/uuid.dart';

class OrderReceiptCheck {
  const OrderReceiptCheck({
    required this.workOrderId,
    required this.woNumber,
    required this.productName,
    required this.targetQuantity,
    required this.receivedQuantity,
  });

  final String workOrderId;
  final String woNumber;
  final String productName;
  final int targetQuantity;
  final int receivedQuantity;

  bool get matches => receivedQuantity == targetQuantity;
}

class WarehouseReceiptService {
  WarehouseReceiptService({
    required ProductionBoxLocalService boxes,
    required WorkOrderLocalService workOrders,
    required WarehouseInboundLocalService inbounds,
    Future<void> Function()? onChanged,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _boxes = boxes,
       _workOrders = workOrders,
       _inbounds = inbounds,
       _onChanged = onChanged,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final ProductionBoxLocalService _boxes;
  final WorkOrderLocalService _workOrders;
  final WarehouseInboundLocalService _inbounds;
  final Future<void> Function()? _onChanged;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Compares each work order target with the units already received.
  List<OrderReceiptCheck> orderChecks() {
    final receivedByOrder = <String, int>{};
    for (final inbound in _inbounds.getAll()) {
      final box = _boxes.getById(inbound.productionBoxId);
      if (box == null) continue;
      receivedByOrder[box.workOrderId] =
          (receivedByOrder[box.workOrderId] ?? 0) + inbound.receivedQuantity;
    }
    final checks = <OrderReceiptCheck>[];
    for (final entry in receivedByOrder.entries) {
      final order = _workOrders.getById(entry.key);
      if (order == null) continue;
      checks.add(
        OrderReceiptCheck(
          workOrderId: order.id,
          woNumber: order.woNumber,
          productName: order.productName,
          targetQuantity: order.targetQuantity,
          receivedQuantity: entry.value,
        ),
      );
    }
    checks.sort((a, b) => a.woNumber.compareTo(b.woNumber));
    return checks;
  }

  OrderReceiptCheck? checkForBox(String boxId) {
    final box = _boxes.getById(boxId);
    if (box == null) return null;
    final order = _workOrders.getById(box.workOrderId);
    if (order == null) return null;
    var received = 0;
    var includesBox = false;
    for (final inbound in _inbounds.getAll()) {
      final other = _boxes.getById(inbound.productionBoxId);
      if (other == null || other.workOrderId != order.id) continue;
      received += inbound.receivedQuantity;
      if (other.id == box.id) includesBox = true;
    }
    if (!includesBox) received += box.contentCounter;
    return OrderReceiptCheck(
      workOrderId: order.id,
      woNumber: order.woNumber,
      productName: order.productName,
      targetQuantity: order.targetQuantity,
      receivedQuantity: received,
    );
  }

  int stockOnHand() {
    return _inbounds.getAll().fold<int>(
      0,
      (sum, inbound) => sum + inbound.receivedQuantity,
    );
  }

  List<WarehouseManifest> receipts() {
    final rows = _inbounds
        .getAll()
        .map(_manifestForInbound)
        .whereType<WarehouseManifest>()
        .toList();
    rows.sort((a, b) => b.boxNumber.compareTo(a.boxNumber));
    return rows;
  }

  /// Units of each product inside a received box.
  ///
  /// A mix box is split by its lines. A normal box uses the received count.
  List<WarehouseBoxContent> receivedContents() {
    final rows = <WarehouseBoxContent>[];
    for (final inbound in _inbounds.getAll()) {
      final box = _boxes.getById(inbound.productionBoxId);
      if (box == null) continue;
      final order = _workOrders.getById(box.workOrderId);
      if (order == null) continue;
      final lines = MixLines.parse(box.mixLines);
      if (lines.isEmpty) {
        rows.add(
          WarehouseBoxContent(
            boxId: box.id,
            code: box.boxNumber,
            productName: order.productName,
            quantity: inbound.receivedQuantity,
          ),
        );
        continue;
      }
      for (final entry in lines.entries) {
        final lineOrder = _workOrders.getById(entry.key);
        if (lineOrder == null || entry.value <= 0) continue;
        rows.add(
          WarehouseBoxContent(
            boxId: box.id,
            code: box.boxNumber,
            productName: lineOrder.productName,
            quantity: entry.value,
          ),
        );
      }
    }
    return rows;
  }

  WarehouseManifest lookup(String rawCode) {
    final box = _findBox(rawCode);
    if (box == null) {
      throw const NotFoundException('No box matches this QR code.');
    }
    if (box.currentStatus == ProductionBoxStatus.inProduction) {
      throw const CacheException('This box is still in production.');
    }
    if (box.currentStatus == ProductionBoxStatus.locked) {
      throw const CacheException('This box is locked by QC quarantine.');
    }
    return _manifestForBox(box);
  }

  /// Records that the sealed box arrived. Reject claims are recorded later
  /// by quality control and are left untouched here.
  Future<WarehouseManifest> confirm({required String boxId}) async {
    final box = _boxes.getById(boxId);
    if (box == null) {
      throw const NotFoundException('No box matches this QR code.');
    }
    if (box.currentStatus == ProductionBoxStatus.inProduction) {
      throw const CacheException('This box is still in production.');
    }
    if (box.currentStatus == ProductionBoxStatus.locked) {
      throw const CacheException('This box is locked by QC quarantine.');
    }
    final now = _clock();
    final existing = _inbounds.findByProductionBox(box.id);
    final inbound = WarehouseInboundModel(
      id: existing?.id ?? _uuid.v4(),
      productionBoxId: box.id,
      expectedQuantity: box.contentCounter,
      receivedQuantity: existing?.receivedQuantity ?? box.contentCounter,
      varianceReason: existing?.varianceReason,
      rejectQuantity: existing?.rejectQuantity ?? 0,
      rejectReason: existing?.rejectReason,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await _inbounds.put(inbound);
    await _boxes.markCompleted(box.id, at: now);
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
    return _manifestForBox(_boxes.getByIdOrThrow(box.id));
  }

  ProductionBoxModel? _findBox(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) return null;
    final byCode = _boxes.findByUniqueCode(code);
    if (byCode != null) return byCode;
    final byId = _boxes.getById(code);
    if (byId != null) return byId;
    for (final box in _boxes.getAll()) {
      if (box.qrData == code) return box;
    }
    return null;
  }

  WarehouseManifest _manifestForBox(ProductionBoxModel box) {
    final order = _workOrders.getById(box.workOrderId);
    if (order == null) {
      throw const NotFoundException('Work order for this box is missing.');
    }
    final lines = MixLines.parse(box.mixLines);
    final inbound = _inbounds.findByProductionBox(box.id);
    return WarehouseManifest(
      boxId: box.id,
      uniqueCode: box.uniqueCode,
      woNumber: _mixNumbers(lines, order.woNumber),
      productName: lines.isEmpty ? order.productName : MixBox.name,
      boxNumber: box.boxNumber,
      expectedQuantity: box.contentCounter,
      receivedQuantity: inbound?.receivedQuantity,
      varianceReason: inbound?.varianceReason,
      rejectQuantity: inbound?.rejectQuantity ?? 0,
      rejectReason: inbound?.rejectReason,
      syncStatus: inbound?.syncStatus ?? box.syncStatus,
      alreadyReceived: inbound != null,
    );
  }

  WarehouseManifest? _manifestForInbound(WarehouseInboundModel inbound) {
    final box = _boxes.getById(inbound.productionBoxId);
    if (box == null) return null;
    final order = _workOrders.getById(box.workOrderId);
    if (order == null) return null;
    final lines = MixLines.parse(box.mixLines);
    return WarehouseManifest(
      boxId: box.id,
      uniqueCode: box.uniqueCode,
      woNumber: _mixNumbers(lines, order.woNumber),
      productName: lines.isEmpty ? order.productName : MixBox.name,
      boxNumber: box.boxNumber,
      expectedQuantity: inbound.expectedQuantity,
      receivedQuantity: inbound.receivedQuantity,
      varianceReason: inbound.varianceReason,
      rejectQuantity: inbound.rejectQuantity,
      rejectReason: inbound.rejectReason,
      syncStatus: inbound.syncStatus,
      alreadyReceived: true,
    );
  }

  String _mixNumbers(Map<String, int> lines, String fallback) {
    if (lines.isEmpty) return fallback;
    return [
      for (final id in lines.keys)
        _workOrders.getById(id)?.woNumber ?? fallback,
    ].join(' + ');
  }
}