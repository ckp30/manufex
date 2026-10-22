import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';

/// Read-only cache of `public.packaging_types`.
///
/// The floor does not create or edit these rows. Refresh them from Supabase.
@HiveType(typeId: HiveTypeIds.localPackagingType)
class LocalPackagingType {
  const LocalPackagingType({
    required this.id,
    required this.name,
    required this.maxCapacity,
    required this.updatedAt,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int maxCapacity;

  @HiveField(3)
  final DateTime updatedAt;

  factory LocalPackagingType.fromRemote(Map<String, dynamic> json) {
    return LocalPackagingType(
      id: json['id'] as String,
      name: json['name'] as String,
      maxCapacity: json['max_capacity'] as int,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
    );
  }

  Map<String, dynamic> toRemote() {
    return {
      'id': id,
      'name': name,
      'max_capacity': maxCapacity,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalPackagingType copyWith({
    String? name,
    int? maxCapacity,
    DateTime? updatedAt,
  }) {
    return LocalPackagingType(
      id: id,
      name: name ?? this.name,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class LocalPackagingTypeAdapter extends TypeAdapter<LocalPackagingType> {
  @override
  final int typeId = HiveTypeIds.localPackagingType;

  @override
  LocalPackagingType read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var index = 0; index < count; index++)
        reader.readByte(): reader.read(),
    };
    return LocalPackagingType(
      id: fields[0] as String,
      name: fields[1] as String,
      maxCapacity: fields[2] as int,
      updatedAt: fields[3] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, LocalPackagingType obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.maxCapacity)
      ..writeByte(3)
      ..write(obj.updatedAt);
  }
}
