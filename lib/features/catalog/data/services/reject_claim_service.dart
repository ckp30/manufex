import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Records a quality-control reject against a box the warehouse already received.
class RejectClaimService {
  RejectClaimService({
    required WarehouseInboundLocalService inbounds,
    Future<void> Function()? onChanged,
    DateTime Function()? clock,
  }) : _inbounds = inbounds,
       _onChanged = onChanged,
       _clock = clock ?? DateTime.now;

  final WarehouseInboundLocalService _inbounds;
  final Future<void> Function()? _onChanged;
  final DateTime Function() _clock;

  Future<void> claim({
    required String productionBoxId,
    required int quantity,
    required String reason,
  }) async {
    final inbound = _inbounds.findByProductionBox(productionBoxId);
    if (inbound == null) {
      throw const CacheException('This box has not been received yet.');
    }
    if (quantity < 0 || quantity > inbound.receivedQuantity) {
      throw const CacheException(
        'Reject quantity must be within the received count.',
      );
    }
    final trimmed = reason.trim();
    if (quantity > 0 && trimmed.isEmpty) {
      throw const CacheException('A reject reason is required.');
    }
    await _inbounds.put(
      inbound.copyWith(
        rejectQuantity: quantity,
        rejectReason: trimmed,
        clearRejectReason: quantity == 0,
        syncStatus: SyncStatus.pending,
        updatedAt: _clock(),
      ),
    );
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
  }
}
