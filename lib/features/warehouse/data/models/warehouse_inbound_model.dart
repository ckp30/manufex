import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_inbound.dart';

@HiveType(typeId: HiveTypeIds.warehouseInbound)
class WarehouseInboundModel {
  const WarehouseInboundModel({
    required this.id,
    required this.productionBoxId,
    required this.expectedQuantity,
    required this.receivedQuantity,
    required this.createdAt,
    required this.updatedAt,
    this.varianceReason,
    this.rejectQuantity = 0,
    this.rejectReason,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String productionBoxId;
  @HiveField(2)
  final int expectedQuantity;
  @HiveField(3)
  final int receivedQuantity;
  @HiveField(4)
  final String? varianceReason;
  @HiveField(5)
  final SyncStatus syncStatus;
  @HiveField(6)
  final DateTime? lastSyncedAt;
  @HiveField(7)
  final DateTime createdAt;
  @HiveField(8)
  final DateTime updatedAt;
  @HiveField(9)
  final int rejectQuantity;
  @HiveField(10)
  final String? rejectReason;

  bool get hasVariance => receivedQuantity != expectedQuantity;

  WarehouseInbound toEntity() {
    return WarehouseInbound(
      id: id,
      productionBoxId: productionBoxId,
      expectedQuantity: expectedQuantity,
      receivedQuantity: receivedQuantity,
      varianceReason: varianceReason,
      rejectQuantity: rejectQuantity,
      rejectReason: rejectReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
    );
  }

  factory WarehouseInboundModel.fromEntity(WarehouseInbound entity) {
    return WarehouseInboundModel(
      id: entity.id,
      productionBoxId: entity.productionBoxId,
      expectedQuantity: entity.expectedQuantity,
      receivedQuantity: entity.receivedQuantity,
      varianceReason: entity.varianceReason,
      rejectQuantity: entity.rejectQuantity,
      rejectReason: entity.rejectReason,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      syncStatus: entity.syncStatus,
      lastSyncedAt: entity.lastSyncedAt,
    );
  }

  WarehouseInboundModel copyWith({
    String? productionBoxId,
    int? expectedQuantity,
    int? receivedQuantity,
    String? varianceReason,
    int? rejectQuantity,
    String? rejectReason,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    DateTime? updatedAt,
    bool clearVarianceReason = false,
    bool clearRejectReason = false,
    bool clearLastSyncedAt = false,
  }) {
    return WarehouseInboundModel(
      id: id,
      productionBoxId: productionBoxId ?? this.productionBoxId,
      expectedQuantity: expectedQuantity ?? this.expectedQuantity,
      receivedQuantity: receivedQuantity ?? this.receivedQuantity,
      varianceReason: clearVarianceReason
          ? null
          : varianceReason ?? this.varianceReason,
      rejectQuantity: rejectQuantity ?? this.rejectQuantity,
      rejectReason: clearRejectReason
          ? null
          : rejectReason ?? this.rejectReason,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'production_box_id': productionBoxId,
      'expected_quantity': expectedQuantity,
      'received_quantity': receivedQuantity,
      'variance_reason': varianceReason,
      'reject_quantity': rejectQuantity,
      'reject_reason': rejectReason,
      'sync_status': syncStatus.name,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class WarehouseInboundModelAdapter extends TypeAdapter<WarehouseInboundModel> {
  @override
  final int typeId = HiveTypeIds.warehouseInbound;

  @override
  WarehouseInboundModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WarehouseInboundModel(
      id: fields[0] as String,
      productionBoxId: fields[1] as String,
      expectedQuantity: fields[2] as int,
      receivedQuantity: fields[3] as int,
      varianceReason: fields[4] as String?,
      syncStatus: fields[5] as SyncStatus,
      lastSyncedAt: fields[6] as DateTime?,
      createdAt: fields[7] as DateTime,
      updatedAt: fields[8] as DateTime,
      rejectQuantity: fields[9] as int? ?? 0,
      rejectReason: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, WarehouseInboundModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.productionBoxId)
      ..writeByte(2)
      ..write(obj.expectedQuantity)
      ..writeByte(3)
      ..write(obj.receivedQuantity)
      ..writeByte(4)
      ..write(obj.varianceReason)
      ..writeByte(5)
      ..write(obj.syncStatus)
      ..writeByte(6)
      ..write(obj.lastSyncedAt)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt)
      ..writeByte(9)
      ..write(obj.rejectQuantity)
      ..writeByte(10)
      ..write(obj.rejectReason);
  }
}
