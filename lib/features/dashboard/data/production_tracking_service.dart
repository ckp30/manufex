import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Builds the production tracking snapshot from local cache, preferring the
/// tenant-wide remote snapshot when a cloud session is available.
class ProductionTrackingService {
  ProductionTrackingService({
    required WorkOrderLocalService workOrders,
    required ProductionBoxLocalService boxes,
    required RejectScanLocalService rejectScans,
    required WarehouseInboundLocalService inbounds,
    TenantContext? tenant,
    Future<ProductionTrackingSnapshot> Function(String accountId)? fetchRemote,
    Future<bool> Function()? isOnline,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _boxes = boxes,
       _rejectScans = rejectScans,
       _inbounds = inbounds,
       _tenant = tenant,
       _fetchRemote = fetchRemote,
       _isOnline = isOnline ?? (() async => false),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final ProductionBoxLocalService _boxes;
  final RejectScanLocalService _rejectScans;
  final WarehouseInboundLocalService _inbounds;
  final TenantContext? _tenant;
  final Future<ProductionTrackingSnapshot> Function(String accountId)?
  _fetchRemote;
  final Future<bool> Function() _isOnline;
  final DateTime Function() _clock;

  /// Synchronous local-only snapshot (tests + offline first paint).
  ProductionTrackingSnapshot load() {
    final orders = _workOrders.getAll();
    final boxes = _boxes.getAll();
    final rejects = _rejectScans.getAll();
    final inbounds = _inbounds.getAll();

    return buildProductionTrackingSnapshot(
      now: _clock(),
      orders: [
        for (final order in orders)
          TrackingOrderInput(
            id: order.id,
            orderKey: order.id,
            woNumber: order.woNumber,
            productName: order.productName,
            targetQuantity: order.targetQuantity,
            status: order.status,
            createdAt: order.createdAt,
          ),
      ],
      boxes: [
        for (final box in boxes)
          TrackingBoxInput(
            id: box.id,
            orderKey: box.workOrderId,
            woNumber: _workOrders.getById(box.workOrderId)?.woNumber ?? '—',
            productName:
                _workOrders.getById(box.workOrderId)?.productName ??
                MixBox.name,
            boxNumber: box.boxNumber,
            quantity: box.contentCounter,
            status: box.currentStatus,
            updatedAt: box.updatedAt,
            mixLines: box.mixLines,
          ),
      ],
      rejects: [
        for (final scan in rejects)
          TrackingRejectInput(
            boxNumber: scan.boxNumber,
            qrData: scan.qrData,
            stage: scan.stage,
          ),
      ],
      warehouseReceivedUnits: inbounds.fold<int>(
        0,
        (sum, row) => sum + row.receivedQuantity,
      ),
    );
  }

  /// Prefers the remote tenant snapshot when online; falls back to Hive.
  ///
  /// Remote is tenant-wide, but local can contain scans not yet synced. Merge
  /// produced counts so the dashboard stays live after a local scan.
  Future<ProductionTrackingSnapshot> loadPreferRemote() async {
    final local = load();
    final tenant = _tenant;
    final fetchRemote = _fetchRemote;
    if (tenant == null || fetchRemote == null) return local;
    if (!tenant.hasSession || !await _isOnline()) return local;
    try {
      final accountId = await tenant.accountId();
      if (accountId == null || accountId.isEmpty) return local;
      final remote = await fetchRemote(accountId);
      return _mergePreferFresherLocal(local, remote);
    } catch (error, stackTrace) {
      debugPrint('Remote tracking load failed: $error\n$stackTrace');
      return local;
    }
  }

  ProductionTrackingSnapshot _mergePreferFresherLocal(
    ProductionTrackingSnapshot local,
    ProductionTrackingSnapshot remote,
  ) {
    final remoteById = {for (final o in remote.orders) o.workOrderId: o};
    final localById = {for (final o in local.orders) o.workOrderId: o};
    final ids = <String>{...remoteById.keys, ...localById.keys};

    final mergedOrders = <WorkOrderProgress>[];
    for (final id in ids) {
      final remoteOrder = remoteById[id];
      final localOrder = localById[id];
      if (remoteOrder != null && localOrder != null) {
        mergedOrders.add(_mergeOrder(localOrder, remoteOrder));
      } else if (remoteOrder != null) {
        mergedOrders.add(remoteOrder);
      } else if (localOrder != null) {
        mergedOrders.add(localOrder);
      }
    }

    mergedOrders.sort((a, b) {
      final ai = remote.orders.indexWhere(
        (o) => o.workOrderId == a.workOrderId,
      );
      final bi = remote.orders.indexWhere(
        (o) => o.workOrderId == b.workOrderId,
      );
      if (ai != -1 && bi != -1) return ai.compareTo(bi);
      if (ai != -1) return -1;
      if (bi != -1) return 1;
      return a.woNumber.compareTo(b.woNumber);
    });

    return ProductionTrackingSnapshot(
      generatedAt: remote.generatedAt.isAfter(local.generatedAt)
          ? remote.generatedAt
          : local.generatedAt,
      activeWorkOrders: mergedOrders
          .where((o) => o.status != WorkOrderStatus.closed)
          .length,
      closedWorkOrders: mergedOrders
          .where((o) => o.status == WorkOrderStatus.closed)
          .length,
      dailyOrderCount: remote.dailyOrderCount > local.dailyOrderCount
          ? remote.dailyOrderCount
          : local.dailyOrderCount,
      dailyTargetQuantity:
          remote.dailyTargetQuantity > local.dailyTargetQuantity
          ? remote.dailyTargetQuantity
          : local.dailyTargetQuantity,
      dailyProducedQuantity:
          remote.dailyProducedQuantity > local.dailyProducedQuantity
          ? remote.dailyProducedQuantity
          : local.dailyProducedQuantity,
      openBoxes: remote.openBoxes > local.openBoxes
          ? remote.openBoxes
          : local.openBoxes,
      inTransitBoxes: remote.inTransitBoxes > local.inTransitBoxes
          ? remote.inTransitBoxes
          : local.inTransitBoxes,
      completedBoxes: remote.completedBoxes > local.completedBoxes
          ? remote.completedBoxes
          : local.completedBoxes,
      rejectUnits: remote.rejectUnits > local.rejectUnits
          ? remote.rejectUnits
          : local.rejectUnits,
      repairWaiting: remote.repairWaiting > local.repairWaiting
          ? remote.repairWaiting
          : local.repairWaiting,
      repairing: remote.repairing > local.repairing
          ? remote.repairing
          : local.repairing,
      repairDone: remote.repairDone > local.repairDone
          ? remote.repairDone
          : local.repairDone,
      warehouseReceivedUnits:
          remote.warehouseReceivedUnits > local.warehouseReceivedUnits
          ? remote.warehouseReceivedUnits
          : local.warehouseReceivedUnits,
      orders: mergedOrders,
      recentBoxes: remote.recentBoxes.isNotEmpty
          ? remote.recentBoxes
          : local.recentBoxes,
    );
  }

  WorkOrderProgress _mergeOrder(
    WorkOrderProgress local,
    WorkOrderProgress remote,
  ) {
    final localProduced = local.producedQuantity;
    final remoteProduced = remote.producedQuantity;
    if (localProduced <= remoteProduced) return remote;
    return WorkOrderProgress(
      workOrderId: remote.workOrderId,
      woNumber: remote.woNumber,
      productName: remote.productName,
      targetQuantity: remote.targetQuantity,
      producedQuantity: localProduced,
      status: remote.status,
    );
  }
}
