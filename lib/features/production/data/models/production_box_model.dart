import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';

@HiveType(typeId: HiveTypeIds.productionBox)
class ProductionBoxModel {
  const ProductionBoxModel({
    required this.id,
    required this.boxNumber,
    required this.uniqueCode,
    required this.qrData,
    required this.workOrderId,
    required this.packagingTypeId,
    required this.maxCapacity,
    required this.contentCounter,
    required this.currentStatus,
    required this.createdAt,
    required this.updatedAt,
    this.inTransitAt,
    this.completedAt,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
    this.mixLines,
    this.isRepack = false,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String boxNumber;
  @HiveField(2)
  final String uniqueCode;
  @HiveField(3)
  final String qrData;
  @HiveField(4)
  final String workOrderId;
  @HiveField(5)
  final String packagingTypeId;
  @HiveField(6)
  final int maxCapacity;
  @HiveField(7)
  final int contentCounter;
  @HiveField(8)
  final ProductionBoxStatus currentStatus;
  @HiveField(9)
  final DateTime createdAt;
  @HiveField(10)
  final DateTime updatedAt;
  @HiveField(11)
  final DateTime? inTransitAt;
  @HiveField(12)
  final DateTime? completedAt;
  @HiveField(13)
  final SyncStatus syncStatus;
  @HiveField(14)
  final DateTime? lastSyncedAt;

  /// `workOrderId:count` when several products share this box.
  @HiveField(15)
  final String? mixLines;

  /// True when this box was created by QC/observation repack, not by production scan.
  @HiveField(16)
  final bool isRepack;

  ProductionBox toEntity() {
    return ProductionBox(
      id: id,
      boxNumber: boxNumber,
      uniqueCode: uniqueCode,
      qrData: qrData,
      workOrderId: workOrderId,
      packagingTypeId: packagingTypeId,
      maxCapacity: maxCapacity,
      contentCounter: contentCounter,
      currentStatus: currentStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
      inTransitAt: inTransitAt,
      completedAt: completedAt,
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
      mixLines: mixLines,
      isRepack: isRepack,
    );
  }

  factory ProductionBoxModel.fromEntity(ProductionBox entity) {
    return ProductionBoxModel(
      id: entity.id,
      boxNumber: entity.boxNumber,
      uniqueCode: entity.uniqueCode,
      qrData: entity.qrData,
      workOrderId: entity.workOrderId,
      packagingTypeId: entity.packagingTypeId,
      maxCapacity: entity.maxCapacity,
      contentCounter: entity.contentCounter,
      currentStatus: entity.currentStatus,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      inTransitAt: entity.inTransitAt,
      completedAt: entity.completedAt,
      syncStatus: entity.syncStatus,
      lastSyncedAt: entity.lastSyncedAt,
      mixLines: entity.mixLines,
      isRepack: entity.isRepack,
    );
  }

  ProductionBoxModel copyWith({
    String? boxNumber,
    String? uniqueCode,
    String? qrData,
    String? workOrderId,
    String? packagingTypeId,
    int? maxCapacity,
    int? contentCounter,
    ProductionBoxStatus? currentStatus,
    DateTime? updatedAt,
    DateTime? inTransitAt,
    DateTime? completedAt,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    String? mixLines,
    bool? isRepack,
    bool clearInTransitAt = false,
    bool clearCompletedAt = false,
    bool clearLastSyncedAt = false,
    bool clearMixLines = false,
  }) {
    return ProductionBoxModel(
      id: id,
      boxNumber: boxNumber ?? this.boxNumber,
      uniqueCode: uniqueCode ?? this.uniqueCode,
      qrData: qrData ?? this.qrData,
      workOrderId: workOrderId ?? this.workOrderId,
      packagingTypeId: packagingTypeId ?? this.packagingTypeId,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      contentCounter: contentCounter ?? this.contentCounter,
      currentStatus: currentStatus ?? this.currentStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      inTransitAt: clearInTransitAt ? null : inTransitAt ?? this.inTransitAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
      mixLines: clearMixLines ? null : mixLines ?? this.mixLines,
      isRepack: isRepack ?? this.isRepack,
    );
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'box_number': boxNumber,
      'unique_code': uniqueCode,
      'qr_data': qrData,
      'work_order_id': workOrderId,
      'packaging_type_id': packagingTypeId,
      'max_capacity': maxCapacity,
      'content_counter': contentCounter,
      'current_status': currentStatus.storageValue,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'in_transit_at': inTransitAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'sync_status': syncStatus.name,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'mix_lines': mixLines,
      'is_repack': isRepack,
    };
  }
}

class ProductionBoxModelAdapter extends TypeAdapter<ProductionBoxModel> {
  @override
  final int typeId = HiveTypeIds.productionBox;

  @override
  ProductionBoxModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProductionBoxModel(
      id: fields[0] as String,
      boxNumber: fields[1] as String,
      uniqueCode: fields[2] as String,
      qrData: fields[3] as String,
      workOrderId: fields[4] as String,
      packagingTypeId: fields[5] as String,
      maxCapacity: fields[6] as int,
      contentCounter: fields[7] as int,
      currentStatus: fields[8] as ProductionBoxStatus,
      createdAt: fields[9] as DateTime,
      updatedAt: fields[10] as DateTime,
      inTransitAt: fields[11] as DateTime?,
      completedAt: fields[12] as DateTime?,
      syncStatus: fields[13] as SyncStatus,
      lastSyncedAt: fields[14] as DateTime?,
      mixLines: fields[15] as String?,
      isRepack: fields[16] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, ProductionBoxModel obj) {
    writer
      ..writeByte(17)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.boxNumber)
      ..writeByte(2)
      ..write(obj.uniqueCode)
      ..writeByte(3)
      ..write(obj.qrData)
      ..writeByte(4)
      ..write(obj.workOrderId)
      ..writeByte(5)
      ..write(obj.packagingTypeId)
      ..writeByte(6)
      ..write(obj.maxCapacity)
      ..writeByte(7)
      ..write(obj.contentCounter)
      ..writeByte(8)
      ..write(obj.currentStatus)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.updatedAt)
      ..writeByte(11)
      ..write(obj.inTransitAt)
      ..writeByte(12)
      ..write(obj.completedAt)
      ..writeByte(13)
      ..write(obj.syncStatus)
      ..writeByte(14)
      ..write(obj.lastSyncedAt)
      ..writeByte(15)
      ..write(obj.mixLines)
      ..writeByte(16)
      ..write(obj.isRepack);
  }
}
