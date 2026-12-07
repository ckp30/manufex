import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

@HiveType(typeId: HiveTypeIds.unitOfMeasure)
class UnitOfMeasureModel {
  const UnitOfMeasureModel({
    required this.id,
    required this.code,
    required this.nameId,
    required this.nameEn,
    required this.dimensionIndex,
    required this.factorUnits,
    required this.systemDefined,
    this.createdAt,
    this.updatedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String code;
  @HiveField(2)
  final String nameId;
  @HiveField(3)
  final String nameEn;
  @HiveField(4)
  final int dimensionIndex;
  @HiveField(5)
  final int factorUnits;
  @HiveField(6)
  final bool systemDefined;
  @HiveField(7)
  final DateTime? createdAt;
  @HiveField(8)
  final DateTime? updatedAt;

  UnitOfMeasureModel copyWith({
    String? id,
    String? code,
    String? nameId,
    String? nameEn,
    int? dimensionIndex,
    int? factorUnits,
    bool? systemDefined,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UnitOfMeasureModel(
      id: id ?? this.id,
      code: code ?? this.code,
      nameId: nameId ?? this.nameId,
      nameEn: nameEn ?? this.nameEn,
      dimensionIndex: dimensionIndex ?? this.dimensionIndex,
      factorUnits: factorUnits ?? this.factorUnits,
      systemDefined: systemDefined ?? this.systemDefined,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UnitOfMeasureModel.fromEntity(
    UnitOfMeasure entity, {
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UnitOfMeasureModel(
      id: entity.id,
      code: entity.code,
      nameId: entity.nameId,
      nameEn: entity.nameEn,
      dimensionIndex: entity.dimension.index,
      factorUnits: entity.factorToBase.units,
      systemDefined: entity.systemDefined,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  UnitOfMeasure toEntity() {
    return UnitOfMeasure(
      id: id,
      code: code,
      nameId: nameId,
      nameEn: nameEn,
      dimension: MeasureDimension.values[dimensionIndex],
      factorToBase: ScaledQuantity.fromUnits(factorUnits),
      systemDefined: systemDefined,
    );
  }

  Map<String, dynamic> toSyncJson() {
    final stamped = updatedAt ?? createdAt ?? DateTime.now().toUtc();
    return {
      'id': id,
      'code': code,
      'name_id': nameId,
      'name_en': nameEn,
      'dimension': MeasureDimension.values[dimensionIndex].name,
      'factor_units': factorUnits,
      'system_defined': systemDefined,
      'created_at': (createdAt ?? stamped).toUtc().toIso8601String(),
      'updated_at': stamped.toUtc().toIso8601String(),
    };
  }
}

class UnitOfMeasureModelAdapter extends TypeAdapter<UnitOfMeasureModel> {
  @override
  final int typeId = HiveTypeIds.unitOfMeasure;

  @override
  UnitOfMeasureModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UnitOfMeasureModel(
      id: fields[0] as String,
      code: fields[1] as String,
      nameId: fields[2] as String,
      nameEn: fields[3] as String,
      dimensionIndex: fields[4] as int,
      factorUnits: fields[5] as int,
      systemDefined: fields[6] as bool,
      createdAt: fields[7] as DateTime?,
      updatedAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, UnitOfMeasureModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.code)
      ..writeByte(2)
      ..write(obj.nameId)
      ..writeByte(3)
      ..write(obj.nameEn)
      ..writeByte(4)
      ..write(obj.dimensionIndex)
      ..writeByte(5)
      ..write(obj.factorUnits)
      ..writeByte(6)
      ..write(obj.systemDefined)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt);
  }
}
