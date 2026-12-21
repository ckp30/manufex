import 'package:equatable/equatable.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';

class ProductionBox extends Equatable {
  const ProductionBox({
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

  final String id;
  final String boxNumber;
  final String uniqueCode;
  final String qrData;
  final String workOrderId;
  final String packagingTypeId;
  final int maxCapacity;
  final int contentCounter;
  final ProductionBoxStatus currentStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? inTransitAt;
  final DateTime? completedAt;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;

  /// `workOrderId:count` lines when this box holds more than one product.
  final String? mixLines;

  /// True when this box was created by QC/observation repack, not by production scan.
  final bool isRepack;

  bool get isAtCapacity => contentCounter >= maxCapacity;

  bool canAccept(int count) {
    if (count < 0) {
      return contentCounter + count >= 0;
    }
    return contentCounter + count <= maxCapacity;
  }

  int get remainingCapacity =>
      (maxCapacity - contentCounter).clamp(0, maxCapacity);

  @override
  List<Object?> get props => [
    id,
    boxNumber,
    uniqueCode,
    qrData,
    workOrderId,
    packagingTypeId,
    maxCapacity,
    contentCounter,
    currentStatus,
    createdAt,
    updatedAt,
    inTransitAt,
    completedAt,
    syncStatus,
    lastSyncedAt,
    mixLines,
    isRepack,
  ];
}
