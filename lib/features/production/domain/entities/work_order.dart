import 'package:equatable/equatable.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

class WorkOrder extends Equatable {
  const WorkOrder({
    required this.id,
    required this.woNumber,
    required this.productName,
    required this.barcode,
    required this.targetQuantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.packagingTypeId,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
  });

  final String id;
  final String woNumber;
  final String productName;
  final String barcode;
  final int targetQuantity;
  final String? packagingTypeId;
  final WorkOrderStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;

  @override
  List<Object?> get props => [
    id,
    woNumber,
    productName,
    barcode,
    targetQuantity,
    packagingTypeId,
    status,
    createdAt,
    updatedAt,
    syncStatus,
    lastSyncedAt,
  ];
}
