import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';

class RejectScanLocalService extends HiveLocalService<RejectScanModel> {
  @override
  Box<RejectScanModel> get box =>
      Hive.box<RejectScanModel>(HiveBoxes.rejectScans);

  @override
  String idOf(RejectScanModel item) => item.id;

  @override
  SyncStatus? syncStatusOf(RejectScanModel item) => item.syncStatus;

  List<RejectScanModel> newestFirst() {
    final rows = getAll().toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  Future<void> markSynced(String id, {required DateTime syncedAt}) {
    final current = getByIdOrThrow(id);
    return put(
      current.copyWith(syncStatus: SyncStatus.synced, lastSyncedAt: syncedAt),
    );
  }
}
