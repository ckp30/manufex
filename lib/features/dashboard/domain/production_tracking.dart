import 'package:equatable/equatable.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

/// Aggregate KPIs for the post-login production tracking dashboard.
class ProductionTrackingSnapshot extends Equatable {
  const ProductionTrackingSnapshot({
    required this.generatedAt,
    required this.activeWorkOrders,
    required this.closedWorkOrders,
    required this.dailyOrderCount,
    required this.dailyTargetQuantity,
    required this.dailyProducedQuantity,
    required this.openBoxes,
    required this.inTransitBoxes,
    required this.completedBoxes,
    required this.rejectUnits,
    required this.repairWaiting,
    required this.repairing,
    required this.repairDone,
    required this.warehouseReceivedUnits,
    required this.orders,
    required this.recentBoxes,
  });

  final DateTime generatedAt;
  final int activeWorkOrders;
  final int closedWorkOrders;
  final int dailyOrderCount;
  final int dailyTargetQuantity;
  final int dailyProducedQuantity;
  final int openBoxes;
  final int inTransitBoxes;
  final int completedBoxes;
  final int rejectUnits;
  final int repairWaiting;
  final int repairing;
  final int repairDone;
  final int warehouseReceivedUnits;
  final List<WorkOrderProgress> orders;
  final List<RecentBoxProgress> recentBoxes;

  double get dailyProgress {
    if (dailyTargetQuantity <= 0) return 0;
    final ratio = dailyProducedQuantity / dailyTargetQuantity;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  @override
  List<Object?> get props => [
    generatedAt,
    activeWorkOrders,
    closedWorkOrders,
    dailyOrderCount,
    dailyTargetQuantity,
    dailyProducedQuantity,
    openBoxes,
    inTransitBoxes,
    completedBoxes,
    rejectUnits,
    repairWaiting,
    repairing,
    repairDone,
    warehouseReceivedUnits,
    orders,
    recentBoxes,
  ];
}

class WorkOrderProgress extends Equatable {
  const WorkOrderProgress({
    required this.workOrderId,
    required this.woNumber,
    required this.productName,
    required this.targetQuantity,
    required this.producedQuantity,
    required this.status,
  });

  final String workOrderId;
  final String woNumber;
  final String productName;
  final int targetQuantity;
  final int producedQuantity;
  final WorkOrderStatus status;

  double get progress {
    if (targetQuantity <= 0) return 0;
    final ratio = producedQuantity / targetQuantity;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  int get remaining {
    final left = targetQuantity - producedQuantity;
    return left < 0 ? 0 : left;
  }

  @override
  List<Object?> get props => [
    workOrderId,
    woNumber,
    productName,
    targetQuantity,
    producedQuantity,
    status,
  ];
}

class RecentBoxProgress extends Equatable {
  const RecentBoxProgress({
    required this.boxId,
    required this.boxNumber,
    required this.woNumber,
    required this.productName,
    required this.quantity,
    required this.statusLabel,
    required this.updatedAt,
  });

  final String boxId;
  final String boxNumber;
  final String woNumber;
  final String productName;
  final int quantity;
  final String statusLabel;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    boxId,
    boxNumber,
    woNumber,
    productName,
    quantity,
    statusLabel,
    updatedAt,
  ];
}
