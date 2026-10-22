import 'package:equatable/equatable.dart';
import 'package:manufex/core/sync/sync_status.dart';

/// Production box shown to warehouse staff after a QR scan.
class WarehouseManifest extends Equatable {
  const WarehouseManifest({
    required this.boxId,
    required this.uniqueCode,
    required this.woNumber,
    required this.productName,
    required this.boxNumber,
    required this.expectedQuantity,
    this.receivedQuantity,
    this.varianceReason,
    this.rejectQuantity = 0,
    this.rejectReason,
    this.syncStatus = SyncStatus.pending,
    required this.alreadyReceived,
  });

  final String boxId;
  final String uniqueCode;
  final String woNumber;
  final String productName;
  final String boxNumber;
  final int expectedQuantity;
  final int? receivedQuantity;
  final String? varianceReason;
  final int rejectQuantity;
  final String? rejectReason;
  final SyncStatus syncStatus;
  final bool alreadyReceived;

  @override
  List<Object?> get props => [
    boxId,
    uniqueCode,
    woNumber,
    productName,
    boxNumber,
    expectedQuantity,
    receivedQuantity,
    varianceReason,
    rejectQuantity,
    rejectReason,
    syncStatus,
    alreadyReceived,
  ];
}
