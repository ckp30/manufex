import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/production/domain/mix_box.dart';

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

  /// Sealed mixed reject boxes waiting for or going through repair.
  List<RejectRepairBox> repairBoxes() {
    final grouped = <String, List<RejectScanModel>>{};
    for (final scan in getAll()) {
      final number = scan.boxNumber;
      if (number == null || !scan.isSealed) continue;
      grouped.putIfAbsent(number, () => []).add(scan);
    }
    final boxes = [
      for (final entry in grouped.entries) _buildBox(entry.key, entry.value),
    ];
    const rank = {
      RepairStage.repairing: 0,
      RepairStage.waiting: 1,
      RepairStage.repaired: 2,
    };
    boxes.sort((a, b) {
      final byStage = rank[a.stage]!.compareTo(rank[b.stage]!);
      if (byStage != 0) return byStage;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return boxes;
  }

  /// Open mixed reject boxes still being packed by quality control.
  List<RejectRepairBox> openBoxes() {
    final grouped = <String, List<RejectScanModel>>{};
    for (final scan in getAll()) {
      final number = scan.boxNumber;
      if (number == null || scan.isSealed) continue;
      grouped.putIfAbsent(number, () => []).add(scan);
    }
    final boxes = [
      for (final entry in grouped.entries) _buildBox(entry.key, entry.value),
    ];
    boxes.sort((a, b) => a.boxNumber.compareTo(b.boxNumber));
    return boxes;
  }

  RejectRepairBox _buildBox(String boxNumber, List<RejectScanModel> rows) {
    final first = rows.first;
    var latest = first.updatedAt;
    final counts = <String, int>{};
    for (final row in rows) {
      if (row.updatedAt.isAfter(latest)) latest = row.updatedAt;
      counts[row.productName] = (counts[row.productName] ?? 0) + 1;
    }
    final names = counts.keys.toList()..sort();
    return RejectRepairBox(
      boxNumber: boxNumber,
      workOrderId: first.workOrderId,
      productName: MixBox.name,
      quantity: rows.length,
      stage: first.stage,
      updatedAt: latest,
      lines: [for (final name in names) '$name · ${counts[name]}'],
      qrData: first.qrData,
    );
  }

  RejectRepairBox? findRepairBox(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) return null;
    final upper = code.toUpperCase();
    for (final box in repairBoxes()) {
      if (box.boxNumber.toUpperCase() == upper ||
          box.qrData?.toUpperCase() == upper) {
        return box;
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
