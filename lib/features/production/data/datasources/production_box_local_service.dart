import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';

class ProductionBoxLocalService extends HiveLocalService<ProductionBoxModel> {
  @override
  Box<ProductionBoxModel> get box =>
      Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes);

  @override
  String idOf(ProductionBoxModel item) => item.id;

  @override
  SyncStatus? syncStatusOf(ProductionBoxModel item) => item.syncStatus;

  ProductionBoxModel? findByUniqueCode(String uniqueCode) {
    for (final item in getAll()) {
      if (item.uniqueCode == uniqueCode) {
        return item;
      }
    }
    return null;
  }

  List<ProductionBoxModel> findByWorkOrder(String workOrderId) {
    return getAll()
        .where((item) => item.workOrderId == workOrderId)
        .toList(growable: false);
  }

  List<ProductionBoxModel> findByStatus(ProductionBoxStatus status) {
    return getAll()
        .where((item) => item.currentStatus == status)
        .toList(growable: false);
  }

  @override
  Future<void> put(ProductionBoxModel item) {
    _assertUniqueCode(item);
    _assertCapacity(item.contentCounter, item.maxCapacity);
    return super.put(item);
  }

  Future<ProductionBoxModel> incrementContent(
    String id, {
    int by = 1,
    DateTime? at,
  }) async {
    final current = getByIdOrThrow(id);
    final nextCount = current.contentCounter + by;
    _assertCapacity(nextCount, current.maxCapacity);
    if (nextCount < 0) {
      throw const CapacityException('Content counter cannot be negative.');
    }
    final updated = current.copyWith(
      contentCounter: nextCount,
      updatedAt: at ?? DateTime.now(),
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await put(updated);
    return updated;
  }

  Future<ProductionBoxModel> markInTransit(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.inTransit,
        inTransitAt: item.inTransitAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<ProductionBoxModel> markQcPassed(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.qcPassed,
        inTransitAt: item.inTransitAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<ProductionBoxModel> markLocked(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.locked,
        inTransitAt: item.inTransitAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<ProductionBoxModel> markObservation(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.observation,
        inTransitAt: item.inTransitAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<ProductionBoxModel> markDispositioned(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.dispositioned,
        inTransitAt: item.inTransitAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<ProductionBoxModel> markCompleted(String id, {DateTime? at}) {
    return _update(id, (item, now) {
      return item.copyWith(
        currentStatus: ProductionBoxStatus.completed,
        completedAt: item.completedAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        clearLastSyncedAt: true,
      );
    }, at: at);
  }

  Future<void> markSynced(
    String id, {
    required DateTime syncedAt,
    DateTime? serverUpdatedAt,
  }) {
    final current = getByIdOrThrow(id);
    return super.put(
      current.copyWith(
        syncStatus: SyncStatus.synced,
        lastSyncedAt: syncedAt,
        updatedAt: serverUpdatedAt ?? current.updatedAt,
      ),
    );
  }

  Future<ProductionBoxModel> _update(
    String id,
    ProductionBoxModel Function(ProductionBoxModel, DateTime) apply, {
    DateTime? at,
  }) async {
    final current = getByIdOrThrow(id);
    final now = at ?? DateTime.now();
    final updated = apply(current, now);
    await put(updated);
    return updated;
  }

  void _assertCapacity(int counter, int maxCapacity) {
    if (maxCapacity <= 0) {
      throw const CapacityException('Packaging max capacity must be positive.');
    }
    if (counter > maxCapacity) {
      throw CapacityException(
        'Content counter $counter exceeds max capacity $maxCapacity.',
      );
    }
  }

  void _assertUniqueCode(ProductionBoxModel item) {
    final existing = findByUniqueCode(item.uniqueCode);
    if (existing != null && existing.id != item.id) {
      throw CacheException(
        'Production box unique code already exists: ${item.uniqueCode}',
      );
    }
  }
}
