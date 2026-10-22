import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';

/// One rejected unit scanned by quality control.
@HiveType(typeId: HiveTypeIds.rejectScan)
class RejectScanModel {
  const RejectScanModel({
    required this.id,
    required this.barcode,
    required this.workOrderId,
    required this.productName,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String barcode;
  @HiveField(2)
  final String workOrderId;
  @HiveField(3)
  final String productName;
  @HiveField(4)
  final DateTime createdAt;
  @HiveField(5)
  final DateTime updatedAt;
  @HiveField(6)
  final SyncStatus syncStatus;
  @HiveField(7)
  final DateTime? lastSyncedAt;

  RejectScanModel copyWith({
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) {
    return RejectScanModel(
      id: id,
      barcode: barcode,
      workOrderId: workOrderId,
      productName: productName,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'barcode': barcode,
      'work_order_id': workOrderId,
      'product_name': productName,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class RejectScanModelAdapter extends TypeAdapter<RejectScanModel> {
  @override
  final int typeId = HiveTypeIds.rejectScan;

  @override
  RejectScanModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RejectScanModel(
      id: fields[0] as String,
      barcode: fields[1] as String,
      workOrderId: fields[2] as String,
      productName: fields[3] as String,
      createdAt: fields[4] as DateTime,
      updatedAt: fields[5] as DateTime,
      syncStatus: fields[6] as SyncStatus,
      lastSyncedAt: fields[7] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, RejectScanModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.barcode)
      ..writeByte(2)
      ..write(obj.workOrderId)
      ..writeByte(3)
      ..write(obj.productName)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.updatedAt)
      ..writeByte(6)
      ..write(obj.syncStatus)
      ..writeByte(7)
      ..write(obj.lastSyncedAt);
  }
}
