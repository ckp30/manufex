import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';

/// Repair progress of the reject box that holds this unit.
enum RepairStage {
  waiting,
  repairing,
  repaired;

  static RepairStage fromStorage(String? value) {
    return switch (value) {
      'repairing' => RepairStage.repairing,
      'repaired' => RepairStage.repaired,
      _ => RepairStage.waiting,
    };
  }
}

/// One rejected unit scanned by quality control.
///
/// The same product barcode means "passed" when scanned by a production
/// operator, and "rejected" when scanned by quality control. Rejected units
/// are packed into a reject box identified by [boxNumber] and [qrData].
@HiveType(typeId: HiveTypeIds.rejectScan)
class RejectScanModel {
  const RejectScanModel({
    required this.id,
    required this.barcode,
    required this.workOrderId,
    required this.productName,
    required this.createdAt,
    required this.updatedAt,
    this.boxNumber,
    this.qrData,
    this.stage = RepairStage.waiting,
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

  /// Reject box number, such as RB-001.
  @HiveField(8)
  final String? boxNumber;

  @HiveField(9)
  final RepairStage stage;

  /// Reject QR payload once the box is sealed for repair stock.
  @HiveField(10)
  final String? qrData;

  bool get isSealed => qrData != null && qrData!.isNotEmpty;

  RejectScanModel copyWith({
    DateTime? updatedAt,
    String? boxNumber,
    String? qrData,
    RepairStage? stage,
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
      updatedAt: updatedAt ?? this.updatedAt,
      boxNumber: boxNumber ?? this.boxNumber,
      qrData: qrData ?? this.qrData,
      stage: stage ?? this.stage,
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
      'box_number': boxNumber,
      'qr_data': qrData,
      'stage': stage.name,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

/// Summary of one mixed reject box packed by quality control for repair stock.
class RejectRepairBox {
  const RejectRepairBox({
    required this.boxNumber,
    required this.workOrderId,
    required this.productName,
    required this.quantity,
    required this.stage,
    required this.updatedAt,
    this.lines = const [],
    this.qrData,
  });

  final String boxNumber;
  final String workOrderId;
  final String productName;
  final int quantity;
  final RepairStage stage;
  final DateTime updatedAt;
  final List<String> lines;
  final String? qrData;

  bool get isSealed => qrData != null && qrData!.isNotEmpty;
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
      boxNumber: fields[8] as String?,
      stage: RepairStage.fromStorage(fields[9] as String?),
      qrData: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, RejectScanModel obj) {
    writer
      ..writeByte(11)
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
      ..write(obj.lastSyncedAt)
      ..writeByte(8)
      ..write(obj.boxNumber)
      ..writeByte(9)
      ..write(obj.stage.name)
      ..writeByte(10)
      ..write(obj.qrData);
  }
}
