import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:uuid/uuid.dart';

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.actorRole,
    required this.summary,
    required this.createdAt,
  });

  final String id;
  final String action;
  final String entityType;
  final String entityId;
  final String actorRole;
  final String summary;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'action': action,
    'entity_type': entityType,
    'entity_id': entityId,
    'actor_role': actorRole,
    'summary': summary,
    'created_at': createdAt.toIso8601String(),
  };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      id: json['id'] as String,
      action: json['action'] as String? ?? '',
      entityType: json['entity_type'] as String? ?? '',
      entityId: json['entity_id'] as String? ?? '',
      actorRole: json['actor_role'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class AuditLogService {
  AuditLogService(this._store, {Uuid? uuid, DateTime Function()? clock})
    : _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final Uuid _uuid;
  final DateTime Function() _clock;

  List<AuditLogEntry> newestFirst({int limit = 100}) {
    final rows = _store
        .readAll(SopStoreKeys.auditLogs)
        .map(AuditLogEntry.fromJson)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (rows.length <= limit) return rows;
    return rows.take(limit).toList();
  }

  Future<AuditLogEntry> record({
    required String action,
    required String entityType,
    required String entityId,
    required String actorRole,
    required String summary,
  }) async {
    final entry = AuditLogEntry(
      id: _uuid.v4(),
      action: action,
      entityType: entityType,
      entityId: entityId,
      actorRole: actorRole,
      summary: summary,
      createdAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.auditLogs,
      entry.toJson(),
      idField: 'id',
    );
    return entry;
  }
}
