enum PurchaseRequisitionStatus {
  open,
  ordered,
  closed;

  String get storageValue => name;

  static PurchaseRequisitionStatus fromStorage(String? value) {
    return switch (value) {
      'ordered' => PurchaseRequisitionStatus.ordered,
      'closed' => PurchaseRequisitionStatus.closed,
      _ => PurchaseRequisitionStatus.open,
    };
  }
}

class PurchaseRequisition {
  const PurchaseRequisition({
    required this.id,
    required this.prNumber,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.sourceSoId,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String prNumber;
  final String itemName;
  final double quantity;
  final String unit;
  final String? sourceSoId;
  final PurchaseRequisitionStatus status;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'pr_number': prNumber,
    'item_name': itemName,
    'quantity': quantity,
    'unit': unit,
    'source_so_id': sourceSoId,
    'status': status.storageValue,
    'created_at': createdAt.toIso8601String(),
  };

  factory PurchaseRequisition.fromJson(Map<String, dynamic> json) {
    return PurchaseRequisition(
      id: json['id'] as String,
      prNumber: json['pr_number'] as String? ?? '',
      itemName: json['item_name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      unit: json['unit'] as String? ?? 'pcs',
      sourceSoId: json['source_so_id'] as String?,
      status: PurchaseRequisitionStatus.fromStorage(json['status'] as String?),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class MrpLineNeed {
  const MrpLineNeed({
    required this.itemName,
    required this.requiredQty,
    required this.onHand,
    required this.onOrder,
    required this.unit,
  });

  final String itemName;
  final double requiredQty;
  final double onHand;
  final double onOrder;
  final String unit;

  /// Net shortage after considering stock on hand AND open PO/on-order.
  double get shortfall {
    final gap = requiredQty - onHand - onOrder;
    return gap > 0 ? gap : 0;
  }

  bool get isShort => shortfall > 0;

  /// Physical stock-on-hand shortage (ignores on-order, which is not yet received).
  double get onHandShortfall {
    final gap = requiredQty - onHand;
    return gap > 0 ? gap : 0;
  }

  bool get isOnHandShort => onHandShortfall > 0;
}

class MrpRunResult {
  const MrpRunResult({
    required this.productName,
    required this.orderQty,
    required this.lines,
  });

  final String productName;
  final int orderQty;
  final List<MrpLineNeed> lines;

  /// Net shortages (after on-order). Used for PR creation.
  List<MrpLineNeed> get shortages =>
      lines.where((line) => line.isShort).toList();

  /// Physical on-hand shortages. Used to block WO creation.
  List<MrpLineNeed> get onHandShortages =>
      lines.where((line) => line.isOnHandShort).toList();
}

class WorkOrderPlan {
  const WorkOrderPlan({
    required this.workOrderId,
    required this.lineName,
    this.targetStart,
    this.targetEnd,
    this.salesOrderId,
  });

  final String workOrderId;
  final String lineName;
  final DateTime? targetStart;
  final DateTime? targetEnd;
  final String? salesOrderId;

  Map<String, dynamic> toJson() => {
    'work_order_id': workOrderId,
    'line_name': lineName,
    'target_start': targetStart?.toIso8601String(),
    'target_end': targetEnd?.toIso8601String(),
    'sales_order_id': salesOrderId,
  };

  factory WorkOrderPlan.fromJson(Map<String, dynamic> json) {
    return WorkOrderPlan(
      workOrderId: json['work_order_id'] as String,
      lineName: json['line_name'] as String? ?? '',
      targetStart: DateTime.tryParse(json['target_start'] as String? ?? ''),
      targetEnd: DateTime.tryParse(json['target_end'] as String? ?? ''),
      salesOrderId: json['sales_order_id'] as String?,
    );
  }
}
