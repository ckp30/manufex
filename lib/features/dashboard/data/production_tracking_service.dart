import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Builds the production tracking snapshot from local floor caches.
class ProductionTrackingService {
  ProductionTrackingService({
    required WorkOrderLocalService workOrders,
    required ProductionBoxLocalService boxes,
    required RejectScanLocalService rejectScans,
    required WarehouseInboundLocalService inbounds,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _boxes = boxes,
       _rejectScans = rejectScans,
       _inbounds = inbounds,
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final ProductionBoxLocalService _boxes;
  final RejectScanLocalService _rejectScans;
  final WarehouseInboundLocalService _inbounds;
  final DateTime Function() _clock;

  ProductionTrackingSnapshot load() {
    final now = _clock();
    final orders = _workOrders.getAll().toList()
      ..sort((a, b) => a.woNumber.compareTo(b.woNumber));
    final boxes = _boxes.getAll().toList();
    final rejects = _rejectScans.getAll().toList();
    final inbounds = _inbounds.getAll().toList();

    var active = 0;
    var closed = 0;
    var dailyCount = 0;
    var dailyTarget = 0;
    var dailyProduced = 0;
    final progress = <WorkOrderProgress>[];

    for (final order in orders) {
      final produced = _produced(order.id, boxes);
      if (order.status == WorkOrderStatus.closed) {
        closed++;
      } else {
        active++;
      }
      final created = order.createdAt.toLocal();
      final today = now.toLocal();
      final createdToday =
          created.year == today.year &&
          created.month == today.month &&
          created.day == today.day;
      final onLine = order.status != WorkOrderStatus.closed;
      if (createdToday || onLine) {
        dailyCount++;
        dailyTarget += order.targetQuantity;
        dailyProduced += produced;
      }
      progress.add(
        WorkOrderProgress(
          workOrderId: order.id,
          woNumber: order.woNumber,
          productName: order.productName,
          targetQuantity: order.targetQuantity,
          producedQuantity: produced,
          status: order.status,
        ),
      );
    }

    var openBoxes = 0;
    var inTransit = 0;
    var completed = 0;
    for (final box in boxes) {
      switch (box.currentStatus) {
        case ProductionBoxStatus.inProduction:
          openBoxes++;
        case ProductionBoxStatus.inTransit:
          inTransit++;
        case ProductionBoxStatus.completed:
          completed++;
      }
    }

    var waiting = 0;
    var repairing = 0;
    var repaired = 0;
    for (final box in _rejectScans.repairBoxes()) {
      switch (box.stage) {
        case RepairStage.waiting:
          waiting++;
        case RepairStage.repairing:
          repairing++;
        case RepairStage.repaired:
          repaired++;
      }
    }

    final recent = _recentBoxes(boxes, limit: 8);

    return ProductionTrackingSnapshot(
      generatedAt: now.toUtc(),
      activeWorkOrders: active,
      closedWorkOrders: closed,
      dailyOrderCount: dailyCount,
      dailyTargetQuantity: dailyTarget,
      dailyProducedQuantity: dailyProduced,
      openBoxes: openBoxes,
      inTransitBoxes: inTransit,
      completedBoxes: completed,
      rejectUnits: rejects.length,
      repairWaiting: waiting,
      repairing: repairing,
      repairDone: repaired,
      warehouseReceivedUnits: inbounds.fold<int>(
        0,
        (sum, row) => sum + row.receivedQuantity,
      ),
      orders: progress,
      recentBoxes: recent,
    );
  }

  int _produced(String workOrderId, List<ProductionBoxModel> boxes) {
    return boxes.fold<int>(0, (sum, box) {
      return sum +
          MixLines.units(
            workOrderId: workOrderId,
            ownerId: box.workOrderId,
            contentCounter: box.contentCounter,
            mixLines: box.mixLines,
          );
    });
  }

  List<RecentBoxProgress> _recentBoxes(
    List<ProductionBoxModel> boxes, {
    required int limit,
  }) {
    final sorted = [...boxes]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final rows = <RecentBoxProgress>[];
    for (final box in sorted.take(limit)) {
      final order = _workOrders.getById(box.workOrderId);
      rows.add(
        RecentBoxProgress(
          boxId: box.id,
          boxNumber: box.boxNumber,
          woNumber: order?.woNumber ?? '—',
          productName: order?.productName ?? MixBox.name,
          quantity: box.contentCounter,
          statusLabel: box.currentStatus.storageValue,
          updatedAt: box.updatedAt,
        ),
      );
    }
    return rows;
  }
}
