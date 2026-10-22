import 'package:equatable/equatable.dart';
import 'package:manufex/core/sync/sync_status.dart';

class WarehouseInbound extends Equatable {
  const WarehouseInbound({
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

  final String id;
  final String productionBoxId;
  final int expectedQuantity;
  final int receivedQuantity;
  final String? varianceReason;

  /// Units quality control claimed as reject after the warehouse receipt.
  final int rejectQuantity;
  final String? rejectReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;

  int get variance => receivedQuantity - expectedQuantity;

  bool get hasVariance => variance != 0;

  @override
  List<Object?> get props => [
    id,
    productionBoxId,
    expectedQuantity,
    receivedQuantity,
    varianceReason,
    rejectQuantity,
    rejectReason,
    createdAt,
    updatedAt,
    syncStatus,
    lastSyncedAt,
  ];
}
