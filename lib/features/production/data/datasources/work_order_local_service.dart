import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';

class WorkOrderLocalService extends HiveLocalService<WorkOrderModel> {
  @override
  Box<WorkOrderModel> get box => Hive.box<WorkOrderModel>(HiveBoxes.workOrders);

  @override
  String idOf(WorkOrderModel item) => item.id;

  @override
  SyncStatus? syncStatusOf(WorkOrderModel item) => item.syncStatus;

  WorkOrderModel? findByNumber(String woNumber) {
    for (final item in getAll()) {
      if (item.woNumber == woNumber) {
        return item;
      }
    }
    return null;
  }

  WorkOrderModel? findByBarcode(String barcode) {
    for (final item in getAll()) {
      if (item.barcode == barcode) {
        return item;
      }
    }
    return null;
  }

  Future<void> markSynced(
    String id, {
    required DateTime syncedAt,
    DateTime? serverUpdatedAt,
  }) {
    final current = getByIdOrThrow(id);
    return put(
      current.copyWith(
        syncStatus: SyncStatus.synced,
        lastSyncedAt: syncedAt,
        updatedAt: serverUpdatedAt ?? current.updatedAt,
      ),
    );
  }
}
