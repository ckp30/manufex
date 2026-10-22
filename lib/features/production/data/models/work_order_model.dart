import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

@HiveType(typeId: HiveTypeIds.workOrder)
class WorkOrderModel {
  const WorkOrderModel({
    required this.id,
    required this.woNumber,
    required this.productName,
    this.barcode = '',
    required this.targetQuantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.packagingTypeId,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String woNumber;
  @HiveField(2)
  final String productName;
  @HiveField(10)
  final String barcode;
  @HiveField(3)
  final int targetQuantity;
  @HiveField(4)
  final String? packagingTypeId;
  @HiveField(5)
  final WorkOrderStatus status;
  @HiveField(6)
  final DateTime createdAt;
  @HiveField(7)
  final DateTime updatedAt;
  @HiveField(8)
  final SyncStatus syncStatus;
  @HiveField(9)
  final DateTime? lastSyncedAt;

  WorkOrder toEntity() {
    return WorkOrder(
      id: id,
      woNumber: woNumber,
      productName: productName,
      barcode: barcode,
      targetQuantity: targetQuantity,
      packagingTypeId: packagingTypeId,
      status: status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
    );
  }

  factory WorkOrderModel.fromEntity(WorkOrder entity) {
    return WorkOrderModel(
      id: entity.id,
      woNumber: entity.woNumber,
      productName: entity.productName,
      barcode: entity.barcode,
      targetQuantity: entity.targetQuantity,
      packagingTypeId: entity.packagingTypeId,
      status: entity.status,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      syncStatus: entity.syncStatus,
      lastSyncedAt: entity.lastSyncedAt,
    );
  }

  WorkOrderModel copyWith({
    String? woNumber,
    String? productName,
    String? barcode,
    int? targetQuantity,
    String? packagingTypeId,
    WorkOrderStatus? status,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    bool clearPackagingTypeId = false,
    bool clearLastSyncedAt = false,
  }) {
    return WorkOrderModel(
      id: id,
      woNumber: woNumber ?? this.woNumber,
      productName: productName ?? this.productName,
      barcode: barcode ?? this.barcode,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      packagingTypeId: clearPackagingTypeId
          ? null
          : packagingTypeId ?? this.packagingTypeId,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'wo_number': woNumber,
      'product_name': productName,
      'barcode': barcode,
      'target_quantity': targetQuantity,
      'packaging_type_id': packagingTypeId,
      'status': status.storageValue,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'sync_status': syncStatus.name,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
    };
  }
}

class WorkOrderModelAdapter extends TypeAdapter<WorkOrderModel> {
  @override
  final int typeId = HiveTypeIds.workOrder;

  @override
  WorkOrderModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WorkOrderModel(
      id: fields[0] as String,
      woNumber: fields[1] as String,
      productName: fields[2] as String,
      barcode: fields[10] as String? ?? '',
      targetQuantity: fields[3] as int,
      packagingTypeId: fields[4] as String?,
      status: fields[5] as WorkOrderStatus,
      createdAt: fields[6] as DateTime,
      updatedAt: fields[7] as DateTime,
      syncStatus: fields[8] as SyncStatus,
      lastSyncedAt: fields[9] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, WorkOrderModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.woNumber)
      ..writeByte(2)
      ..write(obj.productName)
      ..writeByte(3)
      ..write(obj.targetQuantity)
      ..writeByte(10)
      ..write(obj.barcode)
      ..writeByte(4)
      ..write(obj.packagingTypeId)
      ..writeByte(5)
      ..write(obj.status)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt)
      ..writeByte(8)
      ..write(obj.syncStatus)
      ..writeByte(9)
      ..write(obj.lastSyncedAt);
  }
}
