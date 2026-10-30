import 'package:equatable/equatable.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

/// Family of units that can be converted into each other.
///
/// Cross-family conversion is refused. A kilogram cannot become a liter
/// without a density the recipe does not carry.
enum MeasureDimension { count, mass, volume, length, area }

enum ItemKind { finished, semiFinished, raw, packaging }

/// Stock grouping on the inventory desk.
///
/// Bahan covers materials consumed by a recipe. Barang perlengkapan covers
/// supplies that stay in stock without becoming a product component.
enum StockCategory { material, supplies }

enum ManufacturingSector {
  food,
  beverage,
  automotive,
  textile,
  garment,
  furniture,
  electronics,
  general,

  /// Appended after [general] so stored Hive sector indexes stay stable.
  footwear,
}

enum BomStatus { draft, active, deprecated }

class UnitOfMeasure extends Equatable {
  const UnitOfMeasure({
    required this.id,
    required this.code,
    required this.nameId,
    required this.nameEn,
    required this.dimension,
    required this.factorToBase,
    required this.systemDefined,
  });

  final String id;
  final String code;
  final String nameId;
  final String nameEn;
  final MeasureDimension dimension;
  final ScaledQuantity factorToBase;
  final bool systemDefined;

  String name(bool indonesian) => indonesian ? nameId : nameEn;

  @override
  List<Object?> get props => [
    id,
    code,
    nameId,
    nameEn,
    dimension,
    factorToBase,
    systemDefined,
  ];
}

class InventoryItem extends Equatable {
  const InventoryItem({
    required this.id,
    required this.code,
    required this.name,
    required this.kind,
    this.category = StockCategory.material,
    required this.sector,
    required this.baseUomId,
    required this.description,
    required this.active,
    this.stock = ScaledQuantity.zero,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final ItemKind kind;
  final StockCategory category;
  final ManufacturingSector sector;
  final String baseUomId;
  final String description;
  final bool active;

  /// On-hand quantity in [baseUomId].
  final ScaledQuantity stock;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get canBeParent =>
      kind == ItemKind.finished || kind == ItemKind.semiFinished;

  InventoryItem copyWith({
    String? code,
    String? name,
    ItemKind? kind,
    StockCategory? category,
    ManufacturingSector? sector,
    String? baseUomId,
    String? description,
    bool? active,
    ScaledQuantity? stock,
    DateTime? updatedAt,
  }) {
    return InventoryItem(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      sector: sector ?? this.sector,
      baseUomId: baseUomId ?? this.baseUomId,
      description: description ?? this.description,
      active: active ?? this.active,
      stock: stock ?? this.stock,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    code,
    name,
    kind,
    category,
    sector,
    baseUomId,
    description,
    active,
    stock,
    createdAt,
    updatedAt,
  ];
}

class BomLine extends Equatable {
  const BomLine({
    required this.id,
    required this.itemId,
    required this.quantity,
    required this.uomId,
    required this.level,
    required this.scrapPercent,
    required this.phase,
    required this.position,
  });

  final String id;
  final String itemId;
  final ScaledQuantity quantity;
  final String uomId;

  /// Position in the assembly. Level 0 is the parent on the header.
  /// Lines start at 1.
  final int level;

  /// `5` means 5 percent extra material is required.
  final ScaledQuantity scrapPercent;
  final String phase;
  final int position;

  BomLine copyWith({
    String? itemId,
    ScaledQuantity? quantity,
    String? uomId,
    int? level,
    ScaledQuantity? scrapPercent,
    String? phase,
    int? position,
  }) {
    return BomLine(
      id: id,
      itemId: itemId ?? this.itemId,
      quantity: quantity ?? this.quantity,
      uomId: uomId ?? this.uomId,
      level: level ?? this.level,
      scrapPercent: scrapPercent ?? this.scrapPercent,
      phase: phase ?? this.phase,
      position: position ?? this.position,
    );
  }

  @override
  List<Object?> get props => [
    id,
    itemId,
    quantity,
    uomId,
    level,
    scrapPercent,
    phase,
    position,
  ];
}

class BillOfMaterials extends Equatable {
  const BillOfMaterials({
    required this.id,
    required this.code,
    required this.parentItemId,
    this.parentCatalogId = '',
    required this.version,
    required this.baseQuantity,
    required this.baseUomId,
    this.orderQuantity,
    this.orderUomId = '',
    required this.status,
    required this.notes,
    required this.lines,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String parentItemId;

  /// Admin catalog product this recipe makes. Empty on older inventory parents.
  final String parentCatalogId;
  final String version;
  final ScaledQuantity baseQuantity;
  final String baseUomId;

  /// Production quantity on the needs card. Null on recipes saved before it existed.
  final ScaledQuantity? orderQuantity;
  final String orderUomId;
  final BomStatus status;
  final String notes;
  final List<BomLine> lines;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLocked => status != BomStatus.draft;

  /// Catalog product when one is chosen, otherwise the inventory parent.
  String get assemblyId =>
      parentCatalogId.isNotEmpty ? parentCatalogId : parentItemId;

  BillOfMaterials copyWith({
    String? code,
    String? parentItemId,
    String? parentCatalogId,
    String? version,
    ScaledQuantity? baseQuantity,
    String? baseUomId,
    ScaledQuantity? orderQuantity,
    String? orderUomId,
    BomStatus? status,
    String? notes,
    List<BomLine>? lines,
    DateTime? updatedAt,
  }) {
    return BillOfMaterials(
      id: id,
      code: code ?? this.code,
      parentItemId: parentItemId ?? this.parentItemId,
      parentCatalogId: parentCatalogId ?? this.parentCatalogId,
      version: version ?? this.version,
      baseQuantity: baseQuantity ?? this.baseQuantity,
      baseUomId: baseUomId ?? this.baseUomId,
      orderQuantity: orderQuantity ?? this.orderQuantity,
      orderUomId: orderUomId ?? this.orderUomId,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      lines: lines ?? this.lines,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    code,
    parentItemId,
    parentCatalogId,
    version,
    baseQuantity,
    baseUomId,
    orderQuantity,
    orderUomId,
    status,
    notes,
    lines,
    createdAt,
    updatedAt,
  ];
}

class BomIssue extends Equatable {
  const BomIssue(this.code, {this.subject = ''});

  final String code;
  final String subject;

  @override
  List<Object?> get props => [code, subject];
}

class BomWarning extends Equatable {
  const BomWarning(this.code, {this.subject = ''});

  final String code;
  final String subject;

  @override
  List<Object?> get props => [code, subject];
}
