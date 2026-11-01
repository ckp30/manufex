import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:uuid/uuid.dart';

class MaterialIssueEvent {
  const MaterialIssueEvent({
    required this.id,
    required this.workOrderId,
    required this.itemName,
    required this.quantity,
    required this.createdAt,
  });

  final String id;
  final String workOrderId;
  final String itemName;
  final double quantity;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'work_order_id': workOrderId,
    'item_name': itemName,
    'quantity': quantity,
    'created_at': createdAt.toIso8601String(),
  };

  factory MaterialIssueEvent.fromJson(Map<String, dynamic> json) {
    return MaterialIssueEvent(
      id: json['id'] as String,
      workOrderId: json['work_order_id'] as String? ?? '',
      itemName: json['item_name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class DowntimeEvent {
  const DowntimeEvent({
    required this.id,
    required this.workOrderId,
    required this.reason,
    required this.minutes,
    required this.createdAt,
  });

  final String id;
  final String workOrderId;
  final String reason;
  final int minutes;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'work_order_id': workOrderId,
    'reason': reason,
    'minutes': minutes,
    'created_at': createdAt.toIso8601String(),
  };

  factory DowntimeEvent.fromJson(Map<String, dynamic> json) {
    return DowntimeEvent(
      id: json['id'] as String,
      workOrderId: json['work_order_id'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      minutes: json['minutes'] as int? ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ScrapEvent {
  const ScrapEvent({
    required this.id,
    required this.workOrderId,
    required this.quantity,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String workOrderId;
  final int quantity;
  final String reason;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'work_order_id': workOrderId,
    'quantity': quantity,
    'reason': reason,
    'created_at': createdAt.toIso8601String(),
  };

  factory ScrapEvent.fromJson(Map<String, dynamic> json) {
    return ScrapEvent(
      id: json['id'] as String,
      workOrderId: json['work_order_id'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      reason: json['reason'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class FloorEventsService {
  FloorEventsService({
    required SopJsonStore store,
    required WorkOrderLocalService workOrders,
    required AuditLogService audit,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _store = store,
       _workOrders = workOrders,
       _audit = audit,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final WorkOrderLocalService _workOrders;
  final AuditLogService _audit;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<WorkOrderModel> startWorkOrder(String workOrderId) async {
    final current = _require(workOrderId);
    if (!current.status.canStart) {
      throw CacheException(
        'Work order ${current.woNumber} is not released for start.',
      );
    }
    final updated = current.copyWith(
      status: WorkOrderStatus.inProgress,
      updatedAt: _clock(),
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _workOrders.put(updated);
    await _audit.record(
      action: 'wo.start',
      entityType: 'work_order',
      entityId: workOrderId,
      actorRole: 'operator',
      summary: 'Started ${updated.woNumber}',
    );
    return updated;
  }

  Future<WorkOrderModel> completeWorkOrder(
    String workOrderId, {
    required int producedQuantity,
  }) async {
    final current = _require(workOrderId);
    if (current.status == WorkOrderStatus.closed) return current;
    if (producedQuantity < current.targetQuantity) {
      throw CacheException(
        'WO ${current.woNumber} belum memenuhi target '
        '($producedQuantity/${current.targetQuantity}). '
        'Complete hanya diizinkan setelah target tercapai.',
      );
    }
    final updated = current.copyWith(
      status: WorkOrderStatus.closed,
      updatedAt: _clock(),
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _workOrders.put(updated);
    await _audit.record(
      action: 'wo.complete',
      entityType: 'work_order',
      entityId: workOrderId,
      actorRole: 'operator',
      summary: 'Completed ${updated.woNumber}',
    );
    return updated;
  }

  Future<MaterialIssueEvent> issueMaterial({
    required String workOrderId,
    required String itemName,
    required double quantity,
  }) async {
    _requireFloorActive(workOrderId);
    if (quantity <= 0) {
      throw const CacheException('Issue quantity must be positive.');
    }
    final event = MaterialIssueEvent(
      id: _uuid.v4(),
      workOrderId: workOrderId,
      itemName: itemName.trim(),
      quantity: quantity,
      createdAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.materialIssues,
      event.toJson(),
      idField: 'id',
    );
    return event;
  }

  Future<DowntimeEvent> logDowntime({
    required String workOrderId,
    required String reason,
    required int minutes,
  }) async {
    _requireFloorActive(workOrderId);
    if (minutes <= 0) {
      throw const CacheException('Downtime minutes must be positive.');
    }
    final event = DowntimeEvent(
      id: _uuid.v4(),
      workOrderId: workOrderId,
      reason: reason.trim().isEmpty ? 'Breakdown' : reason.trim(),
      minutes: minutes,
      createdAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.downtimeEvents,
      event.toJson(),
      idField: 'id',
    );
    return event;
  }

  Future<ScrapEvent> logScrap({
    required String workOrderId,
    required int quantity,
    required String reason,
  }) async {
    _requireFloorActive(workOrderId);
    if (quantity <= 0) {
      throw const CacheException('Scrap quantity must be positive.');
    }
    final event = ScrapEvent(
      id: _uuid.v4(),
      workOrderId: workOrderId,
      quantity: quantity,
      reason: reason.trim().isEmpty ? 'Defect' : reason.trim(),
      createdAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.scrapEvents,
      event.toJson(),
      idField: 'id',
    );
    return event;
  }

  List<MaterialIssueEvent> materialIssues({String? workOrderId}) {
    final rows = _store
        .readAll(SopStoreKeys.materialIssues)
        .map(MaterialIssueEvent.fromJson)
        .where((row) => workOrderId == null || row.workOrderId == workOrderId)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  List<DowntimeEvent> downtimeEvents({String? workOrderId}) {
    final rows = _store
        .readAll(SopStoreKeys.downtimeEvents)
        .map(DowntimeEvent.fromJson)
        .where((row) => workOrderId == null || row.workOrderId == workOrderId)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  List<ScrapEvent> scrapEvents({String? workOrderId}) {
    final rows = _store
        .readAll(SopStoreKeys.scrapEvents)
        .map(ScrapEvent.fromJson)
        .where((row) => workOrderId == null || row.workOrderId == workOrderId)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  int totalScrap({String? workOrderId}) => scrapEvents(
    workOrderId: workOrderId,
  ).fold<int>(0, (sum, row) => sum + row.quantity);

  int totalDowntimeMinutes({String? workOrderId}) => downtimeEvents(
    workOrderId: workOrderId,
  ).fold<int>(0, (sum, row) => sum + row.minutes);

  /// Availability proxy for OEE: planned minutes minus downtime / planned.
  double availabilityProxy({required int plannedMinutes}) {
    if (plannedMinutes <= 0) return 0;
    final down = totalDowntimeMinutes();
    final up = plannedMinutes - down;
    if (up <= 0) return 0;
    return up / plannedMinutes;
  }

  WorkOrderModel _require(String workOrderId) {
    final current = _workOrders.getById(workOrderId);
    if (current == null) {
      throw const NotFoundException('Work order not found.');
    }
    return current;
  }

  void _requireFloorActive(String workOrderId) {
    final current = _require(workOrderId);
    if (!current.status.isFloorReady) {
      throw CacheException(
        'Work order ${current.woNumber} is not active on the floor.',
      );
    }
  }
}
