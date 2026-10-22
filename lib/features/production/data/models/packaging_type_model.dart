import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/features/production/domain/entities/packaging_type.dart';

@HiveType(typeId: HiveTypeIds.packagingType)
class PackagingTypeModel {
  const PackagingTypeModel({
    required this.id,
    required this.code,
    required this.name,
    required this.maxCapacity,
    required this.createdAt,
    required this.updatedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String code;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final int maxCapacity;
  @HiveField(4)
  final DateTime createdAt;
  @HiveField(5)
  final DateTime updatedAt;

  PackagingType toEntity() {
    return PackagingType(
      id: id,
      code: code,
      name: name,
      maxCapacity: maxCapacity,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory PackagingTypeModel.fromEntity(PackagingType entity) {
    return PackagingTypeModel(
      id: entity.id,
      code: entity.code,
      name: entity.name,
      maxCapacity: entity.maxCapacity,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  PackagingTypeModel copyWith({
    String? code,
    String? name,
    int? maxCapacity,
    DateTime? updatedAt,
  }) {
    return PackagingTypeModel(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class PackagingTypeModelAdapter extends TypeAdapter<PackagingTypeModel> {
  @override
  final int typeId = HiveTypeIds.packagingType;

  @override
  PackagingTypeModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PackagingTypeModel(
      id: fields[0] as String,
      code: fields[1] as String,
      name: fields[2] as String,
      maxCapacity: fields[3] as int,
      createdAt: fields[4] as DateTime,
      updatedAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, PackagingTypeModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.code)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.maxCapacity)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.updatedAt);
  }
}
