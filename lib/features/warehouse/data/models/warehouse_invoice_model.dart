import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';

/// Invoice created when scanned outbound boxes match a buyer demand.
@HiveType(typeId: HiveTypeIds.warehouseInvoice)
class WarehouseInvoiceModel {
  const WarehouseInvoiceModel({
    required this.id,
    required this.number,
    required this.buyerName,
    required this.productName,
    required this.quantity,
    required this.boxIds,
    required this.createdAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String number;
  @HiveField(2)
  final String buyerName;
  @HiveField(3)
  final String productName;
  @HiveField(4)
  final int quantity;
  @HiveField(5)
  final String boxIds;
  @HiveField(6)
  final DateTime createdAt;

  List<String> get boxes =>
      boxIds.split(',').where((id) => id.isNotEmpty).toList();
}

class WarehouseInvoiceModelAdapter extends TypeAdapter<WarehouseInvoiceModel> {
  @override
  final int typeId = HiveTypeIds.warehouseInvoice;

  @override
  WarehouseInvoiceModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WarehouseInvoiceModel(
      id: fields[0] as String,
      number: fields[1] as String,
      buyerName: fields[2] as String,
      productName: fields[3] as String,
      quantity: fields[4] as int,
      boxIds: fields[5] as String,
      createdAt: fields[6] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, WarehouseInvoiceModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.number)
      ..writeByte(2)
      ..write(obj.buyerName)
      ..writeByte(3)
      ..write(obj.productName)
      ..writeByte(4)
      ..write(obj.quantity)
      ..writeByte(5)
      ..write(obj.boxIds)
      ..writeByte(6)
      ..write(obj.createdAt);
  }
}
