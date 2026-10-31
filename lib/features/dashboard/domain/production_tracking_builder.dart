import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';

/// Normalized work-order row for [buildProductionTrackingSnapshot].
class TrackingOrderInput {
  const TrackingOrderInput({
    required this.id,
    required this.orderKey,
    required this.woNumber,
    required this.productName,
    required this.targetQuantity,
    required this.status,
    required this.createdAt,
  });

  final String id;

  /// Key used to attribute box units (local: work-order id; remote: wo_code).
  final String orderKey;
  final String woNumber;
  final String productName;
  final int targetQuantity;
  final WorkOrderStatus status;
  final DateTime createdAt;
}

/// Normalized production box row.
class TrackingBoxInput {
  const TrackingBoxInput({
    required this.id,
    required this.orderKey,
    required this.woNumber,
    required this.productName,
    required this.boxNumber,
    required this.quantity,
    required this.status,
    required this.updatedAt,
    this.mixLines,
  });

  final String id;
  final String orderKey;
  final String woNumber;
  final String productName;
  final String boxNumber;
  final int quantity;
  final ProductionBoxStatus status;
  final DateTime updatedAt;
  final String? mixLines;
}

/// Normalized reject unit for repair-funnel grouping.
class TrackingRejectInput {
  const TrackingRejectInput({
    this.boxNumber,
    this.qrData,
    this.stage = RepairStage.waiting,
  });

  final String? boxNumber;
  final String? qrData;
  final RepairStage stage;

  bool get isSealed => qrData != null && qrData!.trim().isNotEmpty;
}

/// Builds the same KPI snapshot used by the floor tracking dashboard.
ProductionTrackingSnapshot buildProductionTrackingSnapshot({
  required DateTime now,
  required List<TrackingOrderInput> orders,
  required List<TrackingBoxInput> boxes,
  required List<TrackingRejectInput> rejects,
  required int warehouseReceivedUnits,
}) {
  final sortedOrders = [...orders]
    ..sort((a, b) => a.woNumber.compareTo(b.woNumber));

  var active = 0;
  var closed = 0;
  var dailyCount = 0;
  var dailyTarget = 0;
  var dailyProduced = 0;
  final progress = <WorkOrderProgress>[];

  for (final order in sortedOrders) {
    final produced = _produced(order.orderKey, boxes);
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
    switch (box.status) {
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
  for (final stage in _repairStages(rejects)) {
    switch (stage) {
      case RepairStage.waiting:
        waiting++;
      case RepairStage.repairing:
        repairing++;
      case RepairStage.repaired:
        repaired++;
    }
  }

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
    warehouseReceivedUnits: warehouseReceivedUnits,
    orders: progress,
    recentBoxes: _recentBoxes(boxes, limit: 8),
  );
}

int _produced(String orderKey, List<TrackingBoxInput> boxes) {
  return boxes.fold<int>(0, (sum, box) {
    return sum +
        MixLines.units(
          workOrderId: orderKey,
          ownerId: box.orderKey,
          contentCounter: box.quantity,
          mixLines: box.mixLines,
        );
  });
}

List<RepairStage> _repairStages(List<TrackingRejectInput> rejects) {
  final grouped = <String, List<TrackingRejectInput>>{};
  for (final scan in rejects) {
    final number = scan.boxNumber;
    if (number == null || !scan.isSealed) continue;
    grouped.putIfAbsent(number, () => []).add(scan);
  }
  return [
    for (final rows in grouped.values)
      rows.map((row) => row.stage).fold<RepairStage>(
        RepairStage.waiting,
        (current, stage) {
          // Prefer repairing > waiting > repaired when stages disagree.
          if (stage == RepairStage.repairing ||
              current == RepairStage.repairing) {
            return RepairStage.repairing;
          }
          if (stage == RepairStage.waiting || current == RepairStage.waiting) {
            return RepairStage.waiting;
          }
          return RepairStage.repaired;
        },
      ),
  ];
}

List<RecentBoxProgress> _recentBoxes(
  List<TrackingBoxInput> boxes, {
  required int limit,
}) {
  final sorted = [...boxes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return [
    for (final box in sorted.take(limit))
      RecentBoxProgress(
        boxId: box.id,
        boxNumber: box.boxNumber,
        woNumber: box.woNumber,
        productName: box.productName,
        quantity: box.quantity,
        statusLabel: box.status.storageValue,
        updatedAt: box.updatedAt,
      ),
  ];
}

WorkOrderStatus workOrderStatusFromStorage(String? value) {
  return switch (value) {
    'closed' => WorkOrderStatus.closed,
    'in_progress' => WorkOrderStatus.inProgress,
    _ => WorkOrderStatus.open,
  };
}

ProductionBoxStatus? productionBoxStatusFromStorage(String? value) {
  return switch (value) {
    'In-Production' => ProductionBoxStatus.inProduction,
    'In-Transit' => ProductionBoxStatus.inTransit,
    'Completed' => ProductionBoxStatus.completed,
    _ => null,
  };
}
