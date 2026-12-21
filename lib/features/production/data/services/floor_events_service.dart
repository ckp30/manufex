import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/rules/work_order_rules.dart';
import 'package:uuid/uuid.dart';

class MaterialIssueEvent {
  const MaterialIssueEvent({
    required this.id,
    required this.workOrderId,
    required this.itemName,
    required this.quantity,
    required this.createdAt,
    this.itemId,
  });

  final String id;
  final String workOrderId;

  /// Stable inventory item id when known. Null for legacy/manual rows.
  final String? itemId;
  final String itemName;
  final double quantity;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'work_order_id': workOrderId,
    'item_id': itemId,
    'item_name': itemName,
    'quantity': quantity,
    'created_at': createdAt.toIso8601String(),
  };

  factory MaterialIssueEvent.fromJson(Map<String, dynamic> json) {
    final rawItemId = (json['item_id'] as String?)?.trim();
    return MaterialIssueEvent(
      id: json['id'] as String,
      workOrderId: json['work_order_id'] as String? ?? '',
      itemId: rawItemId == null || rawItemId.isEmpty ? null : rawItemId,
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

enum ReplenishmentStatus {
  requested,
  prepared,
  delivered;

  String get storageValue => name;

  static ReplenishmentStatus fromStorage(String? value) {
    return switch (value) {
      'prepared' => ReplenishmentStatus.prepared,
      'delivered' => ReplenishmentStatus.delivered,
      _ => ReplenishmentStatus.requested,
    };
  }
}

class ReplenishmentRequest {
  const ReplenishmentRequest({
    required this.id,
    required this.workOrderId,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.deliveredAt,
  });

  final String id;
  final String workOrderId;
  final String itemId;
  final String itemName;
  final double quantity;
  final ReplenishmentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deliveredAt;

  ReplenishmentRequest copyWith({
    ReplenishmentStatus? status,
    DateTime? updatedAt,
    DateTime? deliveredAt,
    bool clearDeliveredAt = false,
  }) {
    return ReplenishmentRequest(
      id: id,
      workOrderId: workOrderId,
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deliveredAt: clearDeliveredAt ? null : (deliveredAt ?? this.deliveredAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'work_order_id': workOrderId,
    'item_id': itemId,
    'item_name': itemName,
    'quantity': quantity,
    'status': status.storageValue,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'delivered_at': deliveredAt?.toIso8601String(),
  };

  factory ReplenishmentRequest.fromJson(Map<String, dynamic> json) {
    return ReplenishmentRequest(
      id: json['id'] as String,
      workOrderId: json['work_order_id'] as String? ?? '',
      itemId: json['item_id'] as String? ?? '',
      itemName: json['item_name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      status: ReplenishmentStatus.fromStorage(json['status'] as String?),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
      deliveredAt: DateTime.tryParse(json['delivered_at'] as String? ?? ''),
    );
  }
}

class FloorEventsService {
  FloorEventsService({
    required SopJsonStore store,
    required WorkOrderLocalService workOrders,
    required AuditLogService audit,
    BomDirectory? bomDirectory,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _store = store,
       _workOrders = workOrders,
       _audit = audit,
       _bomDirectory = bomDirectory,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final WorkOrderLocalService _workOrders;
  final AuditLogService _audit;
  final BomDirectory? _bomDirectory;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<WorkOrderModel> startWorkOrder(String workOrderId) async {
    final current = _require(workOrderId);
    WorkOrderRules.ensureCanStart(
      woNumber: current.woNumber,
      status: current.status,
    );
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
    WorkOrderRules.ensureCanComplete(
      woNumber: current.woNumber,
      status: current.status,
      producedQuantity: producedQuantity,
      targetQuantity: current.targetQuantity,
    );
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
    String? itemId,
  }) async {
    _requireFloorActive(workOrderId);
    if (quantity <= 0) {
      throw const CacheException('Issue quantity must be positive.');
    }
    final normalizedItemId = itemId?.trim();
    final event = MaterialIssueEvent(
      id: _uuid.v4(),
      workOrderId: workOrderId,
      itemId: (normalizedItemId == null || normalizedItemId.isEmpty)
          ? null
          : normalizedItemId,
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

  int totalScrap({String? workOrderId}) =>
      scrapEvents(workOrderId: workOrderId)
          .fold<int>(0, (sum, row) => sum + row.quantity);

  int totalDowntimeMinutes({String? workOrderId}) =>
      downtimeEvents(workOrderId: workOrderId)
          .fold<int>(0, (sum, row) => sum + row.minutes);

  /// Availability proxy for OEE: planned minutes minus downtime / planned.
  double availabilityProxy({required int plannedMinutes}) {
    if (plannedMinutes <= 0) return 0;
    final down = totalDowntimeMinutes();
    final up = plannedMinutes - down;
    if (up <= 0) return 0;
    return up / plannedMinutes;
  }

  List<ReplenishmentRequest> replenishments({String? workOrderId}) {
    final rows = _store
        .readAll(SopStoreKeys.replenishments)
        .map(ReplenishmentRequest.fromJson)
        .where((row) => workOrderId == null || row.workOrderId == workOrderId)
        .toList();
    rows.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return rows;
  }

  Future<ReplenishmentRequest> createReplenishment({
    required String workOrderId,
    required String itemId,
    required String itemName,
    required double quantity,
  }) async {
    _requireFloorActive(workOrderId);
    if (itemId.trim().isEmpty || itemName.trim().isEmpty) {
      throw const CacheException('Pilih bahan yang valid.');
    }
    if (quantity <= 0) {
      throw const CacheException('Qty replenishment harus lebih dari 0.');
    }
    final now = _clock();
    final request = ReplenishmentRequest(
      id: _uuid.v4(),
      workOrderId: workOrderId,
      itemId: itemId.trim(),
      itemName: itemName.trim(),
      quantity: quantity,
      status: ReplenishmentStatus.requested,
      createdAt: now,
      updatedAt: now,
    );
    await _store.upsert(
      SopStoreKeys.replenishments,
      request.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: 'replenishment.create',
      entityType: 'replenishment',
      entityId: request.id,
      actorRole: 'water_spider',
      summary:
          'Requested ${request.itemName} x${request.quantity} for WO $workOrderId',
    );
    return request;
  }

  Future<ReplenishmentRequest> markReplenishmentPrepared(String id) async {
    final current = _replenishmentById(id);
    _requireFloorActive(current.workOrderId);
    if (current.status == ReplenishmentStatus.delivered) {
      return current;
    }
    final updated = current.copyWith(
      status: ReplenishmentStatus.prepared,
      updatedAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.replenishments,
      updated.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: 'replenishment.prepare',
      entityType: 'replenishment',
      entityId: id,
      actorRole: 'water_spider',
      summary: 'Prepared ${updated.itemName} x${updated.quantity}',
    );
    return updated;
  }

  Future<ReplenishmentRequest> confirmReplenishmentDelivery(String id) async {
    final current = _replenishmentById(id);
    _requireFloorActive(current.workOrderId);
    if (current.status == ReplenishmentStatus.delivered) {
      return current;
    }
    final bom = _bomDirectory;
    if (bom == null) {
      throw const CacheException('Inventory service tidak tersedia.');
    }
    // Connect to inventory stock: deduct on-hand when delivered to line.
    await bom.consumeStock(itemId: current.itemId, quantity: current.quantity);

    final now = _clock();
    final updated = current.copyWith(
      status: ReplenishmentStatus.delivered,
      updatedAt: now,
      deliveredAt: now,
    );
    await _store.upsert(
      SopStoreKeys.replenishments,
      updated.toJson(),
      idField: 'id',
    );

    // Traceability: delivery confirmation is also a material issue record.
    await issueMaterial(
      workOrderId: current.workOrderId,
      itemId: current.itemId,
      itemName: current.itemName,
      quantity: current.quantity,
    );

    await _audit.record(
      action: 'replenishment.deliver',
      entityType: 'replenishment',
      entityId: id,
      actorRole: 'water_spider',
      summary:
          'Delivered ${updated.itemName} x${updated.quantity} (stock deducted)',
    );
    return updated;
  }

  ReplenishmentRequest _replenishmentById(String id) {
    for (final row in replenishments()) {
      if (row.id == id) return row;
    }
    throw const NotFoundException('Replenishment request tidak ditemukan.');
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
