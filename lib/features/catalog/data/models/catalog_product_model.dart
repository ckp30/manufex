import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';

@HiveType(typeId: HiveTypeIds.catalogProduct)
class CatalogProductModel {
  const CatalogProductModel({
    required this.id,
    required this.name,
    required this.barcode,
    required this.isRegistered,
    required this.createdAt,
    required this.updatedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String name;
  @HiveField(2)
  final String barcode;
  @HiveField(3)
  final bool isRegistered;
  @HiveField(4)
  final DateTime createdAt;
  @HiveField(5)
  final DateTime updatedAt;

  CatalogProduct toEntity() {
    return CatalogProduct(
      id: id,
      name: name,
      barcode: barcode,
      isRegistered: isRegistered,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory CatalogProductModel.fromEntity(CatalogProduct entity) {
    return CatalogProductModel(
      id: entity.id,
      name: entity.name,
      barcode: entity.barcode,
      isRegistered: entity.isRegistered,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  CatalogProductModel copyWith({
    String? name,
    String? barcode,
    bool? isRegistered,
    DateTime? updatedAt,
  }) {
    return CatalogProductModel(
      id: id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      isRegistered: isRegistered ?? this.isRegistered,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class CatalogProductModelAdapter extends TypeAdapter<CatalogProductModel> {
  @override
  final int typeId = HiveTypeIds.catalogProduct;

  @override
  CatalogProductModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CatalogProductModel(
      id: fields[0] as String,
      name: fields[1] as String,
      barcode: fields[2] as String,
      isRegistered: fields[3] as bool,
      createdAt: fields[4] as DateTime,
      updatedAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, CatalogProductModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.barcode)
      ..writeByte(3)
      ..write(obj.isRegistered)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.updatedAt);
  }
}
