import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

/// Centralizes work-order lifecycle rules used across floor, events, and sync.
abstract final class WorkOrderRules {
  static void ensureCanStart({
    required String woNumber,
    required WorkOrderStatus status,
  }) {
    if (status.canStart) return;
    throw CacheException(
      'Work order $woNumber cannot be started from ${status.storageValue}.',
    );
  }

  static void ensureCanComplete({
    required String woNumber,
    required WorkOrderStatus status,
    required int producedQuantity,
    required int targetQuantity,
  }) {
    if (status == WorkOrderStatus.closed) return;
    if (producedQuantity < targetQuantity) {
      throw CacheException(
        'WO $woNumber belum memenuhi target '
        '($producedQuantity/$targetQuantity). '
        'Complete hanya diizinkan setelah target tercapai.',
      );
    }
  }

  /// Status after production progress is recorded.
  ///
  /// Returns `null` when no transition is required.
  static WorkOrderStatus? progressStatus({
    required WorkOrderStatus current,
    required int producedQuantity,
    required int targetQuantity,
  }) {
    if (producedQuantity >= targetQuantity) {
      return current == WorkOrderStatus.closed ? null : WorkOrderStatus.closed;
    }
    if (producedQuantity > 0 && current.canStart) {
      return WorkOrderStatus.inProgress;
    }
    return null;
  }
}
