import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

@HiveType(typeId: HiveTypeIds.bomLine)
class BomLineModel {
  const BomLineModel({
    required this.id,
    required this.itemId,
    required this.quantityUnits,
    required this.uomId,
    required this.level,
    required this.scrapUnits,
    required this.phase,
    required this.position,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String itemId;
  @HiveField(2)
  final int quantityUnits;
  @HiveField(3)
  final String uomId;
  @HiveField(4)
  final int level;
  @HiveField(5)
  final int scrapUnits;
  @HiveField(6)
  final String phase;
  @HiveField(7)
  final int position;

  factory BomLineModel.fromEntity(BomLine entity) {
    return BomLineModel(
      id: entity.id,
      itemId: entity.itemId,
      quantityUnits: entity.quantity.units,
      uomId: entity.uomId,
      level: entity.level,
      scrapUnits: entity.scrapPercent.units,
      phase: entity.phase,
      position: entity.position,
    );
  }

  BomLine toEntity() {
    return BomLine(
      id: id,
      itemId: itemId,
      quantity: ScaledQuantity.fromUnits(quantityUnits),
      uomId: uomId,
      level: level,
      scrapPercent: ScaledQuantity.fromUnits(scrapUnits),
      phase: phase,
      position: position,
    );
  }
}

class BomLineModelAdapter extends TypeAdapter<BomLineModel> {
  @override
  final int typeId = HiveTypeIds.bomLine;

  @override
  BomLineModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BomLineModel(
      id: fields[0] as String,
      itemId: fields[1] as String,
      quantityUnits: fields[2] as int,
      uomId: fields[3] as String,
      level: fields[4] as int,
      scrapUnits: fields[5] as int,
      phase: fields[6] as String,
      position: fields[7] as int,
    );
  }

  @override
  void write(BinaryWriter writer, BomLineModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.itemId)
      ..writeByte(2)
      ..write(obj.quantityUnits)
      ..writeByte(3)
      ..write(obj.uomId)
      ..writeByte(4)
      ..write(obj.level)
      ..writeByte(5)
      ..write(obj.scrapUnits)
      ..writeByte(6)
      ..write(obj.phase)
      ..writeByte(7)
      ..write(obj.position);
  }
}

@HiveType(typeId: HiveTypeIds.billOfMaterials)
class BillOfMaterialsModel {
  const BillOfMaterialsModel({
    required this.id,
    required this.code,
    required this.parentItemId,
    required this.version,
    required this.baseQuantityUnits,
    required this.baseUomId,
    required this.statusIndex,
    required this.notes,
    required this.lines,
    required this.createdAt,
    required this.updatedAt,
    this.parentCatalogId = '',
    this.orderQuantityUnits,
    this.orderUomId = '',
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String code;
  @HiveField(2)
  final String parentItemId;
  @HiveField(3)
  final String version;
  @HiveField(4)
  final int baseQuantityUnits;
  @HiveField(5)
  final String baseUomId;
  @HiveField(6)
  final int statusIndex;
  @HiveField(7)
  final String notes;
  @HiveField(8)
  final List<BomLineModel> lines;
  @HiveField(9)
  final DateTime createdAt;
  @HiveField(10)
  final DateTime updatedAt;
  @HiveField(11)
  final String parentCatalogId;
  @HiveField(12)
  final int? orderQuantityUnits;
  @HiveField(13)
  final String orderUomId;

  factory BillOfMaterialsModel.fromEntity(BillOfMaterials entity) {
    return BillOfMaterialsModel(
      id: entity.id,
      code: entity.code,
      parentItemId: entity.parentItemId,
      version: entity.version,
      baseQuantityUnits: entity.baseQuantity.units,
      baseUomId: entity.baseUomId,
      statusIndex: entity.status.index,
      notes: entity.notes,
      lines: entity.lines.map(BomLineModel.fromEntity).toList(growable: false),
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      parentCatalogId: entity.parentCatalogId,
      orderQuantityUnits: entity.orderQuantity?.units,
      orderUomId: entity.orderUomId,
    );
  }

  BillOfMaterials toEntity() {
    return BillOfMaterials(
      id: id,
      code: code,
      parentItemId: parentItemId,
      version: version,
      baseQuantity: ScaledQuantity.fromUnits(baseQuantityUnits),
      baseUomId: baseUomId,
      status: BomStatus.values[statusIndex],
      notes: notes,
      lines: lines.map((line) => line.toEntity()).toList(growable: false),
      createdAt: createdAt,
      updatedAt: updatedAt,
      parentCatalogId: parentCatalogId,
      orderQuantity: orderQuantityUnits == null
          ? null
          : ScaledQuantity.fromUnits(orderQuantityUnits!),
      orderUomId: orderUomId,
    );
  }
}

class BillOfMaterialsModelAdapter extends TypeAdapter<BillOfMaterialsModel> {
  @override
  final int typeId = HiveTypeIds.billOfMaterials;

  @override
  BillOfMaterialsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final rawLines = fields[8] as List;
    return BillOfMaterialsModel(
      id: fields[0] as String,
      code: fields[1] as String,
      parentItemId: fields[2] as String,
      version: fields[3] as String,
      baseQuantityUnits: fields[4] as int,
      baseUomId: fields[5] as String,
      statusIndex: fields[6] as int,
      notes: fields[7] as String,
      lines: rawLines.cast<BomLineModel>(),
      createdAt: fields[9] as DateTime,
      updatedAt: fields[10] as DateTime,
      parentCatalogId: fields[11] as String? ?? '',
      orderQuantityUnits: fields[12] as int?,
      orderUomId: fields[13] as String? ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, BillOfMaterialsModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.code)
      ..writeByte(2)
      ..write(obj.parentItemId)
      ..writeByte(3)
      ..write(obj.version)
      ..writeByte(4)
      ..write(obj.baseQuantityUnits)
      ..writeByte(5)
      ..write(obj.baseUomId)
      ..writeByte(6)
      ..write(obj.statusIndex)
      ..writeByte(7)
      ..write(obj.notes)
      ..writeByte(8)
      ..write(obj.lines)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.updatedAt)
      ..writeByte(11)
      ..write(obj.parentCatalogId)
      ..writeByte(12)
      ..write(obj.orderQuantityUnits)
      ..writeByte(13)
      ..write(obj.orderUomId);
  }
}
