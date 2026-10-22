import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';

/// Manual count of goods a buyer sent back.
@HiveType(typeId: HiveTypeIds.warehouseReturn)
class WarehouseReturnModel {
  const WarehouseReturnModel({
    required this.id,
    required this.buyerName,
    required this.productName,
    required this.quantity,
    required this.createdAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String buyerName;
  @HiveField(2)
  final String productName;
  @HiveField(3)
  final int quantity;
  @HiveField(4)
  final DateTime createdAt;
}

class WarehouseReturnModelAdapter extends TypeAdapter<WarehouseReturnModel> {
  @override
  final int typeId = HiveTypeIds.warehouseReturn;

  @override
  WarehouseReturnModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WarehouseReturnModel(
      id: fields[0] as String,
      buyerName: fields[1] as String,
      productName: fields[2] as String,
      quantity: fields[3] as int,
      createdAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, WarehouseReturnModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.buyerName)
      ..writeByte(2)
      ..write(obj.productName)
      ..writeByte(3)
      ..write(obj.quantity)
      ..writeByte(4)
      ..write(obj.createdAt);
  }
}
