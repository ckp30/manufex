import 'package:flutter/foundation.dart';
import 'package:manufex/core/error/error_sanitizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SyncPhase { idle, syncing, success, degraded, failed, offline }

class SyncIssue {
  const SyncIssue({
    required this.scope,
    required this.message,
    this.table,
    this.recordId,
    this.at,
    this.retryable = true,
  });

  final String scope;
  final String message;
  final String? table;
  final String? recordId;
  final DateTime? at;
  final bool retryable;

  SyncIssue copyWith({
    String? scope,
    String? message,
    String? table,
    String? recordId,
    DateTime? at,
    bool? retryable,
  }) {
    return SyncIssue(
      scope: scope ?? this.scope,
      message: message ?? this.message,
      table: table ?? this.table,
      recordId: recordId ?? this.recordId,
      at: at ?? this.at,
      retryable: retryable ?? this.retryable,
    );
  }
}

class SyncHealthSnapshot {
  const SyncHealthSnapshot({
    this.phase = SyncPhase.idle,
    this.lastStartedAt,
    this.lastSuccessAt,
    this.lastFailureAt,
    this.lastError,
    this.pendingDeleteCount = 0,
    this.consecutiveFailures = 0,
    this.nextRetryAt,
    this.issues = const <SyncIssue>[],
    this.activeScopes = const <String>{},
  });

  final SyncPhase phase;
  final DateTime? lastStartedAt;
  final DateTime? lastSuccessAt;
  final DateTime? lastFailureAt;
  final String? lastError;
  final int pendingDeleteCount;
  final int consecutiveFailures;
  final DateTime? nextRetryAt;
  final List<SyncIssue> issues;
  final Set<String> activeScopes;

  bool get hasFailures =>
      phase == SyncPhase.failed ||
      phase == SyncPhase.degraded ||
      issues.isNotEmpty;
  bool get isSyncing => phase == SyncPhase.syncing || activeScopes.isNotEmpty;

  SyncHealthSnapshot copyWith({
    SyncPhase? phase,
    DateTime? lastStartedAt,
    bool clearLastStartedAt = false,
    DateTime? lastSuccessAt,
    bool clearLastSuccessAt = false,
    DateTime? lastFailureAt,
    bool clearLastFailureAt = false,
    String? lastError,
    bool clearLastError = false,
    int? pendingDeleteCount,
    int? consecutiveFailures,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    List<SyncIssue>? issues,
    Set<String>? activeScopes,
  }) {
    return SyncHealthSnapshot(
      phase: phase ?? this.phase,
      lastStartedAt: clearLastStartedAt
          ? null
          : (lastStartedAt ?? this.lastStartedAt),
      lastSuccessAt: clearLastSuccessAt
          ? null
          : (lastSuccessAt ?? this.lastSuccessAt),
      lastFailureAt: clearLastFailureAt
          ? null
          : (lastFailureAt ?? this.lastFailureAt),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      pendingDeleteCount: pendingDeleteCount ?? this.pendingDeleteCount,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      nextRetryAt: clearNextRetryAt ? null : (nextRetryAt ?? this.nextRetryAt),
      issues: issues ?? this.issues,
      activeScopes: activeScopes ?? this.activeScopes,
    );
  }
}

/// Aggregates sync health for user visibility and retry decisions.
class SyncHealthStore extends ChangeNotifier {
  SyncHealthSnapshot _snapshot = const SyncHealthSnapshot();
  final List<SyncIssue> _issues = <SyncIssue>[];

  SyncHealthSnapshot get snapshot => _snapshot;

  void markSyncing(String scope) {
    final scopes = {..._snapshot.activeScopes, scope};
    _snapshot = _snapshot.copyWith(
      phase: SyncPhase.syncing,
      lastStartedAt: DateTime.now().toUtc(),
      activeScopes: scopes,
      clearNextRetryAt: true,
    );
    notifyListeners();
  }

  void markSuccess(String scope, {int pendingDeleteCount = 0}) {
    final scopes = {..._snapshot.activeScopes}..remove(scope);
    final phase = scopes.isNotEmpty
        ? SyncPhase.syncing
        : (_issues.isEmpty ? SyncPhase.success : SyncPhase.degraded);
    _snapshot = _snapshot.copyWith(
      phase: phase,
      activeScopes: scopes,
      pendingDeleteCount: pendingDeleteCount,
      consecutiveFailures: _issues.isEmpty ? 0 : _snapshot.consecutiveFailures,
      lastSuccessAt: _issues.isEmpty
          ? DateTime.now().toUtc()
          : _snapshot.lastSuccessAt,
      clearNextRetryAt: _issues.isEmpty,
      issues: List<SyncIssue>.unmodifiable(_issues),
      clearLastError: _issues.isEmpty,
    );
    notifyListeners();
  }

  void markOffline(String scope, {String? message}) {
    final scopes = {..._snapshot.activeScopes}..remove(scope);
    _snapshot = _snapshot.copyWith(
      phase: SyncPhase.offline,
      activeScopes: scopes,
      lastError: message ?? _snapshot.lastError,
      issues: List<SyncIssue>.unmodifiable(_issues),
    );
    notifyListeners();
  }

  void reportIssue(SyncIssue issue) {
    final stamped = issue.at == null
        ? issue.copyWith(at: DateTime.now().toUtc())
        : issue;
    final key =
        '${stamped.scope}|${stamped.table ?? ''}|${stamped.recordId ?? ''}|${stamped.message}';
    _issues.removeWhere(
      (existing) =>
          '${existing.scope}|${existing.table ?? ''}|${existing.recordId ?? ''}|${existing.message}' ==
          key,
    );
    _issues.add(stamped);
    if (_issues.length > 50) {
      _issues.removeRange(0, _issues.length - 50);
    }
    _snapshot = _snapshot.copyWith(
      phase: _snapshot.activeScopes.isNotEmpty
          ? SyncPhase.syncing
          : SyncPhase.degraded,
      lastFailureAt: DateTime.now().toUtc(),
      lastError: stamped.message,
      issues: List<SyncIssue>.unmodifiable(_issues),
    );
    notifyListeners();
  }

  void clearScopeIssues(String scope) {
    _issues.removeWhere((issue) => issue.scope == scope);
    _snapshot = _snapshot.copyWith(
      issues: List<SyncIssue>.unmodifiable(_issues),
      phase: _snapshot.activeScopes.isNotEmpty
          ? SyncPhase.syncing
          : (_issues.isEmpty ? SyncPhase.success : SyncPhase.degraded),
      clearLastError: _issues.isEmpty,
    );
    notifyListeners();
  }

  void markFailure(
    String scope, {
    required String message,
    DateTime? nextRetryAt,
    int pendingDeleteCount = 0,
  }) {
    final scopes = {..._snapshot.activeScopes}..remove(scope);
    _snapshot = _snapshot.copyWith(
      phase: scopes.isNotEmpty ? SyncPhase.syncing : SyncPhase.failed,
      activeScopes: scopes,
      lastFailureAt: DateTime.now().toUtc(),
      lastError: message,
      pendingDeleteCount: pendingDeleteCount,
      consecutiveFailures: _snapshot.consecutiveFailures + 1,
      nextRetryAt: nextRetryAt,
      issues: List<SyncIssue>.unmodifiable(_issues),
    );
    notifyListeners();
  }

  void clearAll() {
    _issues.clear();
    _snapshot = const SyncHealthSnapshot(phase: SyncPhase.idle);
    notifyListeners();
  }
}

/// Lightweight retry/backoff helper for sync runs.
class SyncBackoff {
  SyncBackoff({
    this.initial = const Duration(seconds: 5),
    this.max = const Duration(minutes: 5),
    this.factor = 2.0,
  });

  final Duration initial;
  final Duration max;
  final double factor;
  var _attempt = 0;

  void reset() => _attempt = 0;

  Duration nextDelay() {
    final baseMs = initial.inMilliseconds * (1 << (_attempt.clamp(0, 8)));
    final cappedMs = baseMs > max.inMilliseconds ? max.inMilliseconds : baseMs;
    _attempt++;
    return Duration(milliseconds: cappedMs);
  }
}

String summarizeSyncError(Object error, {String? entity}) {
  final compact = compactSyncError(error, entity: entity).trim();
  if (compact.isEmpty) return 'Unknown sync error';
  return compact.length > 180 ? '${compact.substring(0, 177)}...' : compact;
}

/// Compact, user-safe sync error for mobile UI.
/// Shows entity/code/detail only (no full exception dump).
String compactSyncError(Object error, {String? entity}) {
  final ent = (entity ?? '').trim();
  if (error is PostgrestException) {
    final code = (error.code ?? '').trim();
    final detail = _safeDetail(error);
    final parts = <String>[
      if (ent.isNotEmpty) 'Entitas: $ent',
      if (code.isNotEmpty) 'Kode: $code',
      if (detail.isNotEmpty) 'Detail: $detail',
    ];
    return parts.isEmpty ? 'Permintaan data gagal.' : parts.join(' | ');
  }

  final safe = sanitizeUserFacingError(
    error,
    fallback: 'Terjadi kesalahan sinkronisasi.',
  );
  if (ent.isEmpty) return safe;
  return 'Entitas: $ent | Detail: $safe';
}

String _safeDetail(PostgrestException error) {
  final raw = '${error.details ?? ''}'.trim();
  final message = (error.message).trim();
  final picked = (raw.isNotEmpty && raw != 'null') ? raw : message;
  final redacted = redactSensitive(picked);
  if (redacted.isEmpty || redacted == 'null') return '';
  // Avoid leaking schema/table internals in very long details.
  if (redacted.length > 120) return '${redacted.substring(0, 117)}...';
  return redacted;
}
