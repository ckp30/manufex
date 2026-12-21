import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/rules/production_box_rules.dart';
import 'package:uuid/uuid.dart';

enum QcInspectionKind { inLine, finalInspection }

enum QcDisposition { pending, passed, rework, rejected, locked }

class QcInspection {
  const QcInspection({
    required this.id,
    required this.boxId,
    required this.kind,
    required this.sampleSize,
    required this.passedQty,
    required this.reworkQty,
    required this.rejectedQty,
    required this.disposition,
    required this.coaText,
    required this.createdAt,
  });

  final String id;
  final String boxId;
  final QcInspectionKind kind;
  final int sampleSize;
  final int passedQty;
  final int reworkQty;
  final int rejectedQty;
  final QcDisposition disposition;
  final String coaText;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'box_id': boxId,
    'kind': kind.name,
    'sample_size': sampleSize,
    'passed_qty': passedQty,
    'rework_qty': reworkQty,
    'rejected_qty': rejectedQty,
    'disposition': disposition.name,
    'coa_text': coaText,
    'created_at': createdAt.toIso8601String(),
  };

  factory QcInspection.fromJson(Map<String, dynamic> json) {
    return QcInspection(
      id: json['id'] as String,
      boxId: json['box_id'] as String? ?? '',
      kind: (json['kind'] as String?) == 'finalInspection'
          ? QcInspectionKind.finalInspection
          : QcInspectionKind.inLine,
      sampleSize: json['sample_size'] as int? ?? 0,
      passedQty: json['passed_qty'] as int? ?? 0,
      reworkQty: json['rework_qty'] as int? ?? 0,
      rejectedQty: json['rejected_qty'] as int? ?? 0,
      disposition: switch (json['disposition'] as String?) {
        'passed' => QcDisposition.passed,
        'rework' => QcDisposition.rework,
        'rejected' => QcDisposition.rejected,
        'locked' => QcDisposition.locked,
        _ => QcDisposition.pending,
      },
      coaText: json['coa_text'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class QcInspectionService {
  QcInspectionService({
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

  List<ProductionBoxModel> inspectionQueue() {
    return _boxes
        .getAll()
        .where((box) => box.currentStatus == ProductionBoxStatus.inTransit)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  List<ProductionBoxModel> observationQueue() {
    return _boxes
        .getAll()
        .where((box) => box.currentStatus == ProductionBoxStatus.observation)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  List<QcInspection> inspections({String? boxId}) {
    final rows = _store
        .readAll(SopStoreKeys.qcInspections)
        .map(QcInspection.fromJson)
        .where((row) => boxId == null || row.boxId == boxId)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  Future<Map<String, dynamic>> flagForObservation({
    required String boxId,
    required String reason,
    String actorRole = 'quality_control',
  }) async {
    final box = _boxes.getById(boxId);
    if (box == null) {
      throw const NotFoundException('Production box not found.');
    }
    ProductionBoxRules.ensureCanObserve(box.currentStatus);
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw const CacheException('Observation reason is required.');
    }
    final now = _clock();
    await _boxes.markObservation(box.id, at: now);
    final record = <String, dynamic>{
      'id': _uuid.v4(),
      'box_id': boxId,
      'box_number': box.boxNumber,
      'unique_code': box.uniqueCode,
      'work_order_id': box.workOrderId,
      'product_qty': box.contentCounter,
      'reason': trimmed,
      'actor_role': actorRole,
      'status': 'observation',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
    await _store.upsert(SopStoreKeys.qcObservations, record, idField: 'id');
    await _audit.record(
      action: 'qc.observe',
      entityType: 'production_box',
      entityId: boxId,
      actorRole: actorRole,
      summary: 'Observation for ${box.uniqueCode}: $trimmed',
    );
    return record;
  }

  Future<Map<String, dynamic>> recordDisposition({
    required String boxId,
    required int okQty,
    required int reworkQty,
    required int rejectQty,
    String note = '',
    String actorRole = 'quality_control',
  }) async {
    final box = _boxes.getById(boxId);
    if (box == null) {
      throw const NotFoundException('Production box not found.');
    }
    ProductionBoxRules.ensureCanDispose(box.currentStatus);
    if (okQty < 0 || reworkQty < 0 || rejectQty < 0) {
      throw const CacheException('Disposition quantities cannot be negative.');
    }
    final total = okQty + reworkQty + rejectQty;
    if (total != box.contentCounter) {
      throw CacheException(
        'Disposition total must match box quantity (${box.contentCounter}).',
      );
    }
    final now = _clock();
    final disposition = <String, dynamic>{
      'id': _uuid.v4(),
      'box_id': boxId,
      'box_number': box.boxNumber,
      'unique_code': box.uniqueCode,
      'work_order_id': box.workOrderId,
      'product_name': '',
      'ok_qty': okQty,
      'rework_qty': reworkQty,
      'reject_qty': rejectQty,
      'total_qty': box.contentCounter,
      'note': note.trim(),
      'actor_role': actorRole,
      'status': 'dispositioned',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
    await _store.upsert(
      SopStoreKeys.qcObservations,
      disposition,
      idField: 'id',
    );

    // Create repack/repair tasks approved by QC. Operator executes seal/repack.
    Future<void> addTask(String type, int qty, String status) async {
      if (qty <= 0) return;
      await _store.upsert(SopStoreKeys.repackTasks, {
        'id': _uuid.v4(),
        'source_box_id': boxId,
        'source_unique_code': box.uniqueCode,
        'work_order_id': box.workOrderId,
        'type': type,
        'qty': qty,
        'status': status,
        'approved_by_role': actorRole,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      }, idField: 'id');
    }

    await addTask('repack_ok', okQty, 'approved_waiting_repack');
    await addTask('repair', reworkQty, 'approved_waiting_repair');
    await addTask('reject', rejectQty, 'rejected');

    await _boxes.markDispositioned(box.id, at: now);
    await _audit.record(
      action: 'qc.disposition',
      entityType: 'production_box',
      entityId: boxId,
      actorRole: actorRole,
      summary:
          'Disposition ${box.uniqueCode}: ok=$okQty rework=$reworkQty reject=$rejectQty',
    );
    return disposition;
  }

  Future<QcInspection> recordInspection({
    required String boxId,
    required QcInspectionKind kind,
    required int sampleSize,
    required int passedQty,
    required int reworkQty,
    required int rejectedQty,
  }) async {
    final box = _boxes.getById(boxId);
    if (box == null) {
      throw const NotFoundException('Production box not found.');
    }
    ProductionBoxRules.ensureCanInspect(box.currentStatus);
    if (sampleSize < 0 || passedQty < 0 || reworkQty < 0 || rejectedQty < 0) {
      throw const CacheException('Inspection quantities cannot be negative.');
    }

    final fail = rejectedQty > 0 || (sampleSize > 0 && passedQty == 0);
    final disposition = fail
        ? QcDisposition.locked
        : (reworkQty > 0 ? QcDisposition.rework : QcDisposition.passed);

    final now = _clock();
    var coa = '';
    final nextStatus = ProductionBoxRules.statusAfterInspection(
      passed: disposition == QcDisposition.passed,
      locked: disposition == QcDisposition.locked,
    );

    // Apply box transition before recording so state and record stay consistent.
    if (nextStatus == ProductionBoxStatus.qcPassed) {
      await _boxes.markQcPassed(box.id, at: now);
      coa =
          'CoA ${box.uniqueCode} · passed $passedQty / sample $sampleSize · '
          '${now.toIso8601String()}';
    } else if (nextStatus == ProductionBoxStatus.locked) {
      await _boxes.markLocked(box.id, at: now);
    }

    final inspection = QcInspection(
      id: _uuid.v4(),
      boxId: boxId,
      kind: kind,
      sampleSize: sampleSize,
      passedQty: passedQty,
      reworkQty: reworkQty,
      rejectedQty: rejectedQty,
      disposition: disposition,
      coaText: coa,
      createdAt: now,
    );
    await _store.upsert(
      SopStoreKeys.qcInspections,
      inspection.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: disposition == QcDisposition.locked ? 'qc.lock' : 'qc.release',
      entityType: 'production_box',
      entityId: boxId,
      actorRole: 'quality_control',
      summary: '${disposition.name} for ${box.uniqueCode}',
    );
    return inspection;
  }
}
