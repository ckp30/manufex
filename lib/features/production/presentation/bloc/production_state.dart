import 'package:equatable/equatable.dart';
import 'package:manufex/features/production/domain/entities/packaging_type.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

class ProductionView extends Equatable {
  const ProductionView({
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
    this.printerConnected = false,
    this.printerName,
    this.banner,
    this.bannerToken = 0,
  });

  factory ProductionView.fromSnapshot(
    FloorSnapshot snapshot, {
    bool printerConnected = false,
    String? printerName,
  }) {
    return ProductionView(
      workOrders: snapshot.workOrders,
      packagingTypes: snapshot.packagingTypes,
      workOrder: snapshot.workOrder,
      packaging: snapshot.packaging,
      activeBox: snapshot.activeBox,
      history: snapshot.history,
      orderTotals: snapshot.orderTotals,
      producedQuantity: snapshot.producedQuantity,
      dailyOrderCount: snapshot.dailyOrderCount,
      dailyTargetQuantity: snapshot.dailyTargetQuantity,
      dailyProducedQuantity: snapshot.dailyProducedQuantity,
      printerConnected: printerConnected,
      printerName: printerName,
    );
  }

  final List<WorkOrder> workOrders;
  final List<PackagingType> packagingTypes;
  final WorkOrder? workOrder;
  final PackagingType? packaging;
  final ProductionBox? activeBox;
  final List<ProductionBox> history;

  /// Totals captured when the floor opened. Scans do not replace this list.
  final List<WorkOrderScanTotal> orderTotals;
  final int producedQuantity;
  final int dailyOrderCount;
  final int dailyTargetQuantity;
  final int dailyProducedQuantity;
  final bool printerConnected;
  final String? printerName;
  final String? banner;
  final int bannerToken;

  bool get canAddUnit {
    final box = activeBox;
    final order = workOrder;
    if (box == null || order == null || packaging == null) return false;
    if (producedQuantity >= order.targetQuantity) return false;
    return box.contentCounter < box.maxCapacity;
  }

  /// The line can accept a scan even when the work order on screen is full.
  /// The barcode itself chooses the next open order.
  bool get canScan {
    if (packaging == null) return false;
    for (final order in workOrders) {
      if (order.status != WorkOrderStatus.closed) return true;
    }
    return false;
  }

  /// Live progress line, for example `Box #1: 15 / 20 Pcs`.
  String get progressLabel {
    final box = activeBox;
    if (box == null) return 'No open box';
    final sequence = ProductionCodes.sequenceOf(box.boxNumber);
    final number = sequence?.toString() ?? box.boxNumber;
    return 'Box #$number: ${box.contentCounter} / ${box.maxCapacity} Pcs';
  }

  bool get targetMet {
    final order = workOrder;
    if (order == null || order.targetQuantity <= 0) return false;
    return producedQuantity >= order.targetQuantity;
  }

  String packagingName(String packagingTypeId) {
    for (final type in packagingTypes) {
      if (type.id == packagingTypeId) return type.name;
    }
    return 'Packaging';
  }

  ProductionView withSnapshot(FloorSnapshot snapshot) {
    return ProductionView.fromSnapshot(
      snapshot,
      printerConnected: printerConnected,
      printerName: printerName,
    ).copyWith(
      orderTotals: orderTotals,
      bannerToken: bannerToken,
      clearBanner: true,
    );
  }

  ProductionView withBanner(String message) {
    return copyWith(banner: message, bannerToken: bannerToken + 1);
  }

  ProductionView copyWith({
    List<WorkOrderScanTotal>? orderTotals,
    bool? printerConnected,
    String? printerName,
    String? banner,
    int? bannerToken,
    bool clearBanner = false,
  }) {
    return ProductionView(
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      workOrder: workOrder,
      packaging: packaging,
      activeBox: activeBox,
      history: history,
      orderTotals: orderTotals ?? this.orderTotals,
      producedQuantity: producedQuantity,
      dailyOrderCount: dailyOrderCount,
      dailyTargetQuantity: dailyTargetQuantity,
      dailyProducedQuantity: dailyProducedQuantity,
      printerConnected: printerConnected ?? this.printerConnected,
      printerName: printerName ?? this.printerName,
      banner: clearBanner ? null : banner ?? this.banner,
      bannerToken: bannerToken ?? this.bannerToken,
    );
  }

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
    printerConnected,
    printerName,
    banner,
    bannerToken,
  ];
}

sealed class ProductionState extends Equatable {
  const ProductionState();

  ProductionView? get view => null;

  @override
  List<Object?> get props => const [];
}

final class ProductionInitial extends ProductionState {
  const ProductionInitial();
}

final class ProductionLoading extends ProductionState {
  const ProductionLoading();
}

final class ProductionFailure extends ProductionState {
  const ProductionFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class ProductionReady extends ProductionState {
  const ProductionReady(this.view);

  @override
  final ProductionView view;

  @override
  List<Object?> get props => [view];
}

final class ProductionBoxFull extends ProductionState {
  const ProductionBoxFull({required this.view, required this.label});

  @override
  final ProductionView view;
  final ProductionLabel label;

  @override
  List<Object?> get props => [view, label];
}
