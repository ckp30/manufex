import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';

/// Centralizes production-box lifecycle and handoff rules across modules.
abstract final class ProductionBoxRules {
  static void ensureCanSeal(ProductionBoxStatus status) {
    if (status == ProductionBoxStatus.inProduction) return;
    throw CacheException(
      'Only an in-production box can be sealed (current: ${status.storageValue}).',
    );
  }

  static void ensureCanInspect(ProductionBoxStatus status) {
    if (status == ProductionBoxStatus.inTransit) return;
    if (status == ProductionBoxStatus.locked) {
      throw const CacheException('Box is already locked.');
    }
    if (status == ProductionBoxStatus.observation) {
      throw const CacheException(
        'Box is under observation. Record a disposition before QC decision.',
      );
    }
    if (status == ProductionBoxStatus.dispositioned) {
      throw const CacheException('Box has already been dispositioned.');
    }
    throw CacheException(
      'Only an in-transit box can be inspected (current: ${status.storageValue}).',
    );
  }

  static void ensureCanObserve(ProductionBoxStatus status) {
    if (status == ProductionBoxStatus.inTransit) return;
    if (status == ProductionBoxStatus.observation) {
      throw const CacheException('Box is already under observation.');
    }
    if (status == ProductionBoxStatus.dispositioned) {
      throw const CacheException('Box has already been dispositioned.');
    }
    throw CacheException(
      'Only an in-transit box can be moved to observation (current: ${status.storageValue}).',
    );
  }

  static void ensureCanDispose(ProductionBoxStatus status) {
    if (status == ProductionBoxStatus.observation) return;
    throw CacheException(
      'Only an observation box can be dispositioned (current: ${status.storageValue}).',
    );
  }

  static void ensureCanReceive({
    required ProductionBoxStatus status,
    required bool allowCompletedAsIdempotent,
  }) {
    if (status == ProductionBoxStatus.inProduction) {
      throw const CacheException('This box is still in production.');
    }
    if (status == ProductionBoxStatus.locked) {
      throw const CacheException('This box is locked by QC quarantine.');
    }
    if (status.isReceivableByWarehouse) return;
    if (allowCompletedAsIdempotent && status == ProductionBoxStatus.completed) {
      return;
    }
    throw CacheException(
      'Box is not ready for warehouse receipt (current: ${status.storageValue}).',
    );
  }

  static void ensureCanPutaway(ProductionBoxStatus status) {
    if (status == ProductionBoxStatus.locked) {
      throw const CacheException('Locked QC boxes cannot be put away.');
    }
    if (status.isReceivableByWarehouse ||
        status == ProductionBoxStatus.completed) {
      return;
    }
    throw const CacheException('Box is not ready for putaway.');
  }

  /// Applies QC disposition to box status. Returns `null` when no transition.
  static ProductionBoxStatus? statusAfterInspection({
    required bool passed,
    required bool locked,
  }) {
    if (passed) return ProductionBoxStatus.qcPassed;
    if (locked) return ProductionBoxStatus.locked;
    return null; // rework/pending keeps current (in-transit) state
  }
}
