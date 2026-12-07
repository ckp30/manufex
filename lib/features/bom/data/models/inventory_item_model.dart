import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

@HiveType(typeId: HiveTypeIds.inventoryItem)
class InventoryItemModel {
  const InventoryItemModel({
    required this.id,
    required this.code,
    required this.name,
    required this.kindIndex,
    required this.sectorIndex,
    required this.baseUomId,
    required this.description,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.stockUnits = 0,
    this.categoryIndex = 0,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String code;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final int kindIndex;
  @HiveField(4)
  final int sectorIndex;
  @HiveField(5)
  final String baseUomId;
  @HiveField(6)
  final String description;
  @HiveField(7)
  final bool active;
  @HiveField(8)
  final DateTime createdAt;
  @HiveField(9)
  final DateTime updatedAt;
  @HiveField(10)
  final int stockUnits;
  @HiveField(11)
  final int categoryIndex;

  InventoryItemModel copyWith({
    String? id,
    String? code,
    String? name,
    int? kindIndex,
    int? sectorIndex,
    String? baseUomId,
    String? description,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? stockUnits,
    int? categoryIndex,
  }) {
    return InventoryItemModel(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      kindIndex: kindIndex ?? this.kindIndex,
      sectorIndex: sectorIndex ?? this.sectorIndex,
      baseUomId: baseUomId ?? this.baseUomId,
      description: description ?? this.description,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      stockUnits: stockUnits ?? this.stockUnits,
      categoryIndex: categoryIndex ?? this.categoryIndex,
    );
  }

  factory InventoryItemModel.fromEntity(InventoryItem entity) {
    return InventoryItemModel(
      id: entity.id,
      code: entity.code,
      name: entity.name,
      kindIndex: entity.kind.index,
      sectorIndex: entity.sector.index,
      baseUomId: entity.baseUomId,
      description: entity.description,
      active: entity.active,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      stockUnits: entity.stock.units,
      categoryIndex: entity.category.index,
    );
  }

  InventoryItem toEntity() {
    return InventoryItem(
      id: id,
      code: code,
      name: name,
      kind: ItemKind.values[kindIndex],
      category: StockCategory.values[categoryIndex],
      sector: ManufacturingSector.values[sectorIndex],
      baseUomId: baseUomId,
      description: description,
      active: active,
      stock: ScaledQuantity.fromUnits(stockUnits),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'kind': ItemKind.values[kindIndex].name,
      'category': StockCategory.values[categoryIndex].name,
      'sector': ManufacturingSector.values[sectorIndex].name,
      'base_uom_id': baseUomId,
      'description': description,
      'active': active,
      'stock_units': stockUnits,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class InventoryItemModelAdapter extends TypeAdapter<InventoryItemModel> {
  @override
  final int typeId = HiveTypeIds.inventoryItem;

  @override
  InventoryItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return InventoryItemModel(
      id: fields[0] as String,
      code: fields[1] as String,
      name: fields[2] as String,
      kindIndex: fields[3] as int,
      sectorIndex: fields[4] as int,
      baseUomId: fields[5] as String,
      description: fields[6] as String,
      active: fields[7] as bool,
      createdAt: fields[8] as DateTime,
      updatedAt: fields[9] as DateTime,
      stockUnits: fields[10] as int? ?? 0,
      categoryIndex: fields[11] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, InventoryItemModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.code)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.kindIndex)
      ..writeByte(4)
      ..write(obj.sectorIndex)
      ..writeByte(5)
      ..write(obj.baseUomId)
      ..writeByte(6)
      ..write(obj.description)
      ..writeByte(7)
      ..write(obj.active)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.updatedAt)
      ..writeByte(10)
      ..write(obj.stockUnits)
      ..writeByte(11)
      ..write(obj.categoryIndex);
  }
}
