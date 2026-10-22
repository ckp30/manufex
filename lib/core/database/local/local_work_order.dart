import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';

/// Read-only cache of `public.work_orders`.
///
/// The floor does not create or edit these rows. Refresh them from Supabase.
@HiveType(typeId: HiveTypeIds.localWorkOrder)
class LocalWorkOrder {
  const LocalWorkOrder({
    required this.id,
    required this.woCode,
    required this.productName,
    required this.isActive,
    required this.updatedAt,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String woCode;

  @HiveField(2)
  final String productName;

  @HiveField(3)
  final bool isActive;

  @HiveField(4)
  final DateTime updatedAt;

  factory LocalWorkOrder.fromRemote(Map<String, dynamic> json) {
    return LocalWorkOrder(
      id: json['id'] as String,
      woCode: json['wo_code'] as String,
      productName: json['product_name'] as String,
      isActive: json['is_active'] as bool,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
    );
  }

  Map<String, dynamic> toRemote() {
    return {
      'id': id,
      'wo_code': woCode,
      'product_name': productName,
      'is_active': isActive,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalWorkOrder copyWith({
    String? woCode,
    String? productName,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return LocalWorkOrder(
      id: id,
      woCode: woCode ?? this.woCode,
      productName: productName ?? this.productName,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class LocalWorkOrderAdapter extends TypeAdapter<LocalWorkOrder> {
  @override
  final int typeId = HiveTypeIds.localWorkOrder;

  @override
  LocalWorkOrder read(BinaryReader reader) {
    final fields = _readFields(reader);
    return LocalWorkOrder(
      id: fields[0] as String,
      woCode: fields[1] as String,
      productName: fields[2] as String,
      isActive: fields[3] as bool,
      updatedAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, LocalWorkOrder obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.woCode)
      ..writeByte(2)
      ..write(obj.productName)
      ..writeByte(3)
      ..write(obj.isActive)
      ..writeByte(4)
      ..write(obj.updatedAt);
  }
}

Map<int, dynamic> _readFields(BinaryReader reader) {
  final count = reader.readByte();
  return <int, dynamic>{
    for (var index = 0; index < count; index++)
      reader.readByte(): reader.read(),
  };
}
