enum SalesOrderStatus {
  draft,
  pendingPlanning,
  confirmed,
  delayed,
  closed;

  String get storageValue => switch (this) {
    SalesOrderStatus.draft => 'draft',
    SalesOrderStatus.pendingPlanning => 'pending_planning',
    SalesOrderStatus.confirmed => 'confirmed',
    SalesOrderStatus.delayed => 'delayed',
    SalesOrderStatus.closed => 'closed',
  };

  static SalesOrderStatus fromStorage(String? value) {
    return switch (value) {
      'pending_planning' => SalesOrderStatus.pendingPlanning,
      'confirmed' => SalesOrderStatus.confirmed,
      'delayed' => SalesOrderStatus.delayed,
      'closed' => SalesOrderStatus.closed,
      _ => SalesOrderStatus.draft,
    };
  }
}

class BuyerProfile {
  const BuyerProfile({
    required this.id,
    required this.name,
    required this.creditLimit,
    required this.minPrice,
  });

  final String id;
  final String name;
  final double creditLimit;
  final double minPrice;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'credit_limit': creditLimit,
    'min_price': minPrice,
  };

  factory BuyerProfile.fromJson(Map<String, dynamic> json) {
    return BuyerProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      creditLimit: (json['credit_limit'] as num?)?.toDouble() ?? 0,
      minPrice: (json['min_price'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SalesOrder {
  const SalesOrder({
    required this.id,
    required this.soNumber,
    required this.buyerName,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.targetDate,
    required this.shipTo,
    required this.specialSpec,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.plannedDate,
  });

  final String id;
  final String soNumber;
  final String buyerName;
  final String productName;
  final int quantity;
  final double unitPrice;
  final DateTime targetDate;
  final String shipTo;
  final String specialSpec;
  final SalesOrderStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? plannedDate;

  double get lineTotal => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
    'id': id,
    'so_number': soNumber,
    'buyer_name': buyerName,
    'product_name': productName,
    'quantity': quantity,
    'unit_price': unitPrice,
    'target_date': targetDate.toIso8601String(),
    'ship_to': shipTo,
    'special_spec': specialSpec,
    'status': status.storageValue,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'planned_date': plannedDate?.toIso8601String(),
  };

  factory SalesOrder.fromJson(Map<String, dynamic> json) {
    return SalesOrder(
      id: json['id'] as String,
      soNumber: json['so_number'] as String? ?? '',
      buyerName: json['buyer_name'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      targetDate:
          DateTime.tryParse(json['target_date'] as String? ?? '') ??
          DateTime.now(),
      shipTo: json['ship_to'] as String? ?? '',
      specialSpec: json['special_spec'] as String? ?? '',
      status: SalesOrderStatus.fromStorage(json['status'] as String?),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
      plannedDate: DateTime.tryParse(json['planned_date'] as String? ?? ''),
    );
  }

  SalesOrder copyWith({
    String? buyerName,
    String? productName,
    int? quantity,
    double? unitPrice,
    DateTime? targetDate,
    String? shipTo,
    String? specialSpec,
    SalesOrderStatus? status,
    DateTime? updatedAt,
    DateTime? plannedDate,
    bool clearPlannedDate = false,
  }) {
    return SalesOrder(
      id: id,
      soNumber: soNumber,
      buyerName: buyerName ?? this.buyerName,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      targetDate: targetDate ?? this.targetDate,
      shipTo: shipTo ?? this.shipTo,
      specialSpec: specialSpec ?? this.specialSpec,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      plannedDate: clearPlannedDate ? null : plannedDate ?? this.plannedDate,
    );
  }
}
