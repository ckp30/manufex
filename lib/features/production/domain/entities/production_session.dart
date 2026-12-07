import 'package:equatable/equatable.dart';
import 'package:manufex/features/production/domain/entities/packaging_type.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';

class ProductionLabel extends Equatable {
  const ProductionLabel({
    required this.boxId,
    required this.qrData,
    required this.woNumber,
    required this.boxNumber,
    required this.quantity,
    this.detail = const [],
  });

  final String boxId;
  final String qrData;
  final String woNumber;
  final String boxNumber;
  final int quantity;

  /// One printed line per product when the box is a mix.
  final List<String> detail;

  @override
  List<Object?> get props => [
    boxId,
    qrData,
    woNumber,
    boxNumber,
    quantity,
    detail,
  ];
}

class WorkOrderScanTotal extends Equatable {
  const WorkOrderScanTotal({
    required this.workOrderId,
    required this.woNumber,
    required this.productName,
    required this.scannedQuantity,
    this.targetQuantity = 0,
  });

  final String workOrderId;
  final String woNumber;
  final String productName;
  final int scannedQuantity;
  final int targetQuantity;

  double get progress {
    if (targetQuantity <= 0) return 0;
    return (scannedQuantity / targetQuantity).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [
    workOrderId,
    woNumber,
    productName,
    scannedQuantity,
    targetQuantity,
  ];
}

class FloorSnapshot extends Equatable {
  const FloorSnapshot({
    required this.workOrders,
    required this.packagingTypes,
    required this.producedQuantity,
    this.workOrder,
    this.packaging,
    this.activeBox,
    this.history = const [],
    this.orderTotals = const [],
    this.dailyOrderCount = 0,
    this.dailyTargetQuantity = 0,
    this.dailyProducedQuantity = 0,
  });

  final List<WorkOrder> workOrders;
  final List<PackagingType> packagingTypes;
  final WorkOrder? workOrder;
  final PackagingType? packaging;
  final ProductionBox? activeBox;
  final List<ProductionBox> history;

  /// Scanned totals for every work order at the moment the snapshot is built.
  final List<WorkOrderScanTotal> orderTotals;
  final int producedQuantity;
  final int dailyOrderCount;
  final int dailyTargetQuantity;
  final int dailyProducedQuantity;

  @override
  List<Object?> get props => [
    workOrders,
    packagingTypes,
    workOrder,
    packaging,
    activeBox,
    history,
    orderTotals,
    producedQuantity,
    dailyOrderCount,
    dailyTargetQuantity,
    dailyProducedQuantity,
  ];
}

class FloorMutation extends Equatable {
  const FloorMutation({required this.snapshot, this.sealedLabel});

  final FloorSnapshot snapshot;
  final ProductionLabel? sealedLabel;

  @override
  List<Object?> get props => [snapshot, sealedLabel];
}
