import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:uuid/uuid.dart';

class QcRepackService {
  QcRepackService({
    required SopJsonStore store,
    required ProductionBoxLocalService boxes,
    required AuditLogService audit,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _store = store,
       _boxes = boxes,
       _audit = audit,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final ProductionBoxLocalService _boxes;
  final AuditLogService _audit;
  final Uuid _uuid;
  final DateTime Function() _clock;

  List<Map<String, dynamic>> pendingTasks({String? type}) {
    final rows = _store.readAll(SopStoreKeys.repackTasks).where((row) {
      final status = (row['status'] as String? ?? '').toLowerCase();
      if (status == 'done' || status == 'rejected') return false;
      if (type == null) return true;
      return row['type'] == type;
    }).toList();
    rows.sort((a, b) {
      final ta =
          DateTime.tryParse(a['created_at'] as String? ?? '') ?? DateTime(0);
      final tb =
          DateTime.tryParse(b['created_at'] as String? ?? '') ?? DateTime(0);
      return ta.compareTo(tb);
    });
    return rows;
  }

  /// Operator executes repack seal for QC-approved tasks.
  /// Creates a NEW repack box (new QR) and does NOT count as production output.
  Future<ProductionBoxModel> sealRepackBox({
    required List<String> taskIds,
    required String actorRole,
    required int maxCapacity,
    required ProductionBoxStatus resultStatus,
  }) async {
    if (actorRole != 'operator' && actorRole != 'admin') {
      throw const CacheException(
        'Hanya operator/admin yang boleh melakukan seal repack.',
      );
    }
    if (taskIds.isEmpty) {
      throw const CacheException('Pilih minimal satu task repack.');
    }
    final tasks = pendingTasks();
    final selected = <Map<String, dynamic>>[];
    for (final id in taskIds) {
      final task = tasks.where((t) => t['id'] == id).firstOrNull;
      if (task == null) {
        throw const CacheException(
          'Task repack tidak ditemukan / sudah selesai.',
        );
      }
      selected.add(task);
    }
    final workOrderId = selected.first['work_order_id'] as String? ?? '';
    if (workOrderId.isEmpty) {
      throw const CacheException(
        'Task repack tidak valid (work order kosong).',
      );
    }
    for (final task in selected) {
      if ((task['work_order_id'] as String? ?? '') != workOrderId) {
        throw const CacheException(
          'Task repack harus dari produk/work order yang sama.',
        );
      }
      if (task['type'] == 'reject') {
        throw const CacheException(
          'Task reject tidak bisa di-seal sebagai box.',
        );
      }
    }
    final qty = selected.fold<int>(
      0,
      (sum, t) => sum + ((t['qty'] as num?)?.toInt() ?? 0),
    );
    if (qty <= 0) {
      throw const CacheException('Qty repack tidak valid.');
    }
    if (maxCapacity <= 0) {
      throw const CacheException('Kapasitas box tidak valid.');
    }
    if (qty > maxCapacity) {
      throw const CacheException('Qty repack melebihi kapasitas box.');
    }

    final now = _clock();
    final boxId = _uuid.v4();
    // Use a stable box number sequence based on existing boxes for this work order.
    final existing = _boxes.findByWorkOrder(workOrderId);
    var maxSeq = 0;
    final pattern = RegExp(r'^B-(\d+)$');
    for (final box in existing) {
      final m = pattern.firstMatch(box.boxNumber);
      final seq = m == null ? 0 : int.tryParse(m.group(1)!) ?? 0;
      if (seq > maxSeq) maxSeq = seq;
    }
    final boxNumber = ProductionCodes.boxNumber(maxSeq + 1);
    final payload = ProductionCodes.sealedPayload(
      workOrderId: workOrderId,
      boxNumber: boxNumber,
      at: now,
    );

    final packagingTypeId = existing.isNotEmpty
        ? existing.first.packagingTypeId
        : 'repack';
    final box = ProductionBoxModel(
      id: boxId,
      boxNumber: boxNumber,
      uniqueCode: payload,
      qrData: payload,
      workOrderId: workOrderId,
      packagingTypeId: packagingTypeId,
      maxCapacity: maxCapacity,
      contentCounter: qty,
      currentStatus: resultStatus,
      createdAt: now,
      updatedAt: now,
      inTransitAt: now,
      syncStatus: SyncStatus.pending,
      isRepack: true,
    );
    await _boxes.put(box);

    for (final task in selected) {
      final updated = Map<String, dynamic>.from(task);
      updated['status'] = 'done';
      updated['result_box_id'] = boxId;
      updated['result_unique_code'] = payload;
      updated['sealed_by_role'] = actorRole;
      updated['sealed_at'] = now.toIso8601String();
      updated['updated_at'] = now.toIso8601String();
      await _store.upsert(SopStoreKeys.repackTasks, updated, idField: 'id');
    }

    await _audit.record(
      action: 'qc.repack_seal',
      entityType: 'production_box',
      entityId: boxId,
      actorRole: actorRole,
      summary:
          'Repack seal $payload from tasks=${taskIds.join(',')} qty=$qty status=${resultStatus.storageValue}',
    );
    return box;
  }
}
