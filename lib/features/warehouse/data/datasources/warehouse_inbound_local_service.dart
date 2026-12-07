import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

class WarehouseInboundLocalService
    extends HiveLocalService<WarehouseInboundModel> {
  @override
  Box<WarehouseInboundModel> get box =>
      Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);

  @override
  String idOf(WarehouseInboundModel item) => item.id;

  @override
  SyncStatus? syncStatusOf(WarehouseInboundModel item) => item.syncStatus;

  WarehouseInboundModel? findByProductionBox(String productionBoxId) {
    for (final item in getAll()) {
      if (item.productionBoxId == productionBoxId) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<void> put(WarehouseInboundModel item) {
    if (item.hasVariance &&
        (item.varianceReason == null || item.varianceReason!.trim().isEmpty)) {
      throw const CacheException(
        'Variance reason is required when received quantity differs.',
      );
    }
    if (item.rejectQuantity < 0 ||
        item.rejectQuantity > item.receivedQuantity) {
      throw const CacheException(
        'Reject quantity must be within the received count.',
      );
    }
    if (item.rejectQuantity > 0 &&
        (item.rejectReason == null || item.rejectReason!.trim().isEmpty)) {
      throw const CacheException('A reject reason is required.');
    }
    return super.put(item);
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
}
