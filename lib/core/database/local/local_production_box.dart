import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/local/local_sync_flag.dart';

/// Offline copy of `public.production_boxes`, plus a device-only sync flag.
///
/// [syncStatus] is `0` until the row has been pushed. It is not a Supabase column.
@HiveType(typeId: HiveTypeIds.localProductionBox)
class LocalProductionBox {
  LocalProductionBox({
    required this.id,
    required this.uniqueCode,
    required this.workOrderCode,
    required this.packagingName,
    required this.maxCapacity,
    required this.currentCounter,
    required this.boxNumber,
    required this.status,
    required this.updatedAt,
    this.varianceReason,
    this.syncStatus = LocalSyncFlag.unsynced,
  }) {
    if (!LocalBoxStatus.values.contains(status)) {
      throw ArgumentError.value(
        status,
        'status',
        'Expected ${LocalBoxStatus.inTransit} or ${LocalBoxStatus.completed}.',
      );
    }
    if (syncStatus != LocalSyncFlag.unsynced &&
        syncStatus != LocalSyncFlag.synced) {
      throw ArgumentError.value(syncStatus, 'syncStatus', 'Expected 0 or 1.');
    }
  }

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String uniqueCode;

  @HiveField(2)
  final String workOrderCode;

  @HiveField(3)
  final String packagingName;

  @HiveField(4)
  final int maxCapacity;

  @HiveField(5)
  final int currentCounter;

  @HiveField(6)
  final int boxNumber;

  /// `In-Transit` or `Completed`.
  @HiveField(7)
  final String status;

  @HiveField(8)
  final String? varianceReason;

  @HiveField(9)
  final DateTime updatedAt;

  /// `0` unsynced, `1` synced. Stored only on the device.
  @HiveField(10)
  final int syncStatus;

  bool get isSynced => syncStatus == LocalSyncFlag.synced;

  /// A row pulled from Supabase is already on the server.
  factory LocalProductionBox.fromRemote(Map<String, dynamic> json) {
    return LocalProductionBox(
      id: json['id'] as String,
      uniqueCode: json['unique_code'] as String,
      workOrderCode: json['work_order_code'] as String,
      packagingName: json['packaging_name'] as String,
      maxCapacity: json['max_capacity'] as int,
      currentCounter: json['current_counter'] as int,
      boxNumber: json['box_number'] as int,
      status: json['status'] as String,
      varianceReason: json['variance_reason'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      syncStatus: LocalSyncFlag.synced,
    );
  }

  /// Payload for insert/update. Omits [syncStatus].
  Map<String, dynamic> toRemote() {
    return {
      'id': id,
      'unique_code': uniqueCode,
      'work_order_code': workOrderCode,
      'packaging_name': packagingName,
      'max_capacity': maxCapacity,
      'current_counter': currentCounter,
      'box_number': boxNumber,
      'status': status,
      'variance_reason': varianceReason,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalProductionBox copyWith({
    String? uniqueCode,
    String? workOrderCode,
    String? packagingName,
    int? maxCapacity,
    int? currentCounter,
    int? boxNumber,
    String? status,
    String? varianceReason,
    DateTime? updatedAt,
    int? syncStatus,
    bool clearVarianceReason = false,
  }) {
    return LocalProductionBox(
      id: id,
      uniqueCode: uniqueCode ?? this.uniqueCode,
      workOrderCode: workOrderCode ?? this.workOrderCode,
      packagingName: packagingName ?? this.packagingName,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      currentCounter: currentCounter ?? this.currentCounter,
      boxNumber: boxNumber ?? this.boxNumber,
      status: status ?? this.status,
      varianceReason: clearVarianceReason
          ? null
          : varianceReason ?? this.varianceReason,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

class LocalProductionBoxAdapter extends TypeAdapter<LocalProductionBox> {
  @override
  final int typeId = HiveTypeIds.localProductionBox;

  @override
  LocalProductionBox read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var index = 0; index < count; index++)
        reader.readByte(): reader.read(),
    };
    return LocalProductionBox(
      id: fields[0] as String,
      uniqueCode: fields[1] as String,
      workOrderCode: fields[2] as String,
      packagingName: fields[3] as String,
      maxCapacity: fields[4] as int,
      currentCounter: fields[5] as int,
      boxNumber: fields[6] as int,
      status: fields[7] as String,
      varianceReason: fields[8] as String?,
      updatedAt: fields[9] as DateTime,
      syncStatus: fields[10] as int? ?? LocalSyncFlag.unsynced,
    );
  }

  @override
  void write(BinaryWriter writer, LocalProductionBox obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.uniqueCode)
      ..writeByte(2)
      ..write(obj.workOrderCode)
      ..writeByte(3)
      ..write(obj.packagingName)
      ..writeByte(4)
      ..write(obj.maxCapacity)
      ..writeByte(5)
      ..write(obj.currentCounter)
      ..writeByte(6)
      ..write(obj.boxNumber)
      ..writeByte(7)
      ..write(obj.status)
      ..writeByte(8)
      ..write(obj.varianceReason)
      ..writeByte(9)
      ..write(obj.updatedAt)
      ..writeByte(10)
      ..write(obj.syncStatus);
  }
}
