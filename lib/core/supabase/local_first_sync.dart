import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/database/local/local_hive_service.dart';
import 'package:manufex/core/database/local/local_packaging_type.dart';
import 'package:manufex/core/database/local/local_production_box.dart';
import 'package:manufex/core/database/local/local_sync_flag.dart';
import 'package:manufex/core/database/local/local_work_order.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/sync_cursor_store.dart';
import 'package:manufex/core/supabase/sync_gate.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/sync/sync_health.dart';

/// Legacy/disabled: duplicate of SupabaseCrudSync on the same Supabase tables.
///
/// Kept for rollback/reference. Runtime wiring was removed from
/// FloorSyncCoordinator; do not re-enable without consolidating conflict rules.
@Deprecated(
  'Legacy duplicate of SupabaseCrudSync; disabled in FloorSyncCoordinator. '
  'Keep for rollback/reference only.',
)
class LocalFirstSync {
  LocalFirstSync({
    required this.remote,
    required this.local,
    required this.cursors,
    required this.isReady,
    required this.isOnline,
    TenantContext? tenant,
    this.onOnline,
    SyncGate? gate,
    SyncHealthStore? health,
  }) : tenant =
           tenant ??
           TenantContext(
             hasSession: () => false,
             resolveAccountId: () async => null,
           ),
       _gate = gate ?? SyncGate(),
       _health = health;

  final RemoteTableApi remote;
  final LocalHiveService local;
  final SyncCursorStore cursors;
  final bool Function() isReady;
  final Future<bool> Function() isOnline;
  final TenantContext tenant;
  final Stream<bool>? onOnline;
  final SyncGate _gate;
  final SyncHealthStore? _health;

  /// Re-reads rows slightly behind the cursor so a write that landed during
  /// the previous fetch is not skipped forever.
  static const _cursorOverlap = Duration(minutes: 2);
  static const _scope = 'local_cache';

  Future<void>? _inFlight;
  StreamSubscription<bool>? _subscription;
  Timer? _retryTimer;
  final SyncBackoff _backoff = SyncBackoff();

  Future<void> start() async {
    await sync();
    _subscription ??= onOnline?.listen((online) {
      if (online) {
        _backoff.reset();
        unawaited(sync());
      } else {
        _retryTimer?.cancel();
        _health?.markOffline(_scope, message: 'Perangkat offline');
      }
    });
  }

  void _scheduleRetry(String message) {
    _retryTimer?.cancel();
    if (!isReady() || !tenant.hasSession) return;
    final delay = _backoff.nextDelay();
    _health?.markFailure(
      _scope,
      message: message,
      nextRetryAt: DateTime.now().toUtc().add(delay),
    );
    _retryTimer = Timer(delay, () {
      unawaited(sync());
    });
  }

  Future<void> sync() {
    final existing = _inFlight;
    if (existing != null) return existing;
    late final Future<void> run;
    run = _run().whenComplete(() {
      if (identical(_inFlight, run)) _inFlight = null;
    });
    _inFlight = run;
    return run;
  }

  Future<void> _run() {
    return _gate.run(() async {
      _health?.markSyncing(_scope);
      if (!isReady()) {
        _health?.markOffline(_scope, message: 'Supabase belum siap');
        return;
      }
      try {
        if (!await isOnline()) {
          _health?.markOffline(_scope, message: 'Perangkat offline');
          return;
        }
        if (!tenant.hasSession) {
          _health?.markOffline(
            _scope,
            message: 'Sinkronisasi cloud tidak aktif (sesi lokal)',
          );
          _backoff.reset();
          return;
        }
        final accountId = await tenant.accountId();
        if (accountId == null || accountId.isEmpty) {
          _health?.markFailure(_scope, message: 'Tenant tidak tersedia');
          return;
        }
        _health?.clearScopeIssues(_scope);
        final pushFailures = await _pushBoxes(accountId);
        await _replaceWorkOrders();
        await _replacePackagingTypes();
        await _pullBoxes();
        await local.flush();
        if (pushFailures > 0) {
          _scheduleRetry('$pushFailures box lokal belum berhasil disinkronkan');
          return;
        }
        _backoff.reset();
        _health?.markSuccess(_scope);
      } catch (error, stackTrace) {
        final message =
            'Sinkronisasi cache lokal gagal: ${summarizeSyncError(error)}';
        debugPrint('Supabase sync failed: $error\n$stackTrace');
        _health?.reportIssue(SyncIssue(scope: _scope, message: message));
        _scheduleRetry(message);
      }
    });
  }

  Future<int> _pushBoxes(String accountId) async {
    var failures = 0;
    for (final box in local.unsyncedBoxes()) {
      try {
        final remoteRow = await remote.upsert(
          SupabaseTables.productionBoxes,
          tenant.stamp(box.toRemote(), accountId),
        );
        final serverUpdatedAt = _serverUpdatedAt(remoteRow);
        await local.productionBoxes.put(
          box.id,
          box.copyWith(
            syncStatus: LocalSyncFlag.synced,
            updatedAt: serverUpdatedAt ?? box.updatedAt,
          ),
        );
      } catch (error) {
        failures++;
        _health?.reportIssue(
          SyncIssue(
            scope: _scope,
            table: SupabaseTables.productionBoxes,
            recordId: box.id,
            message:
                'Gagal mengirim box lokal ${box.boxNumber}: ${summarizeSyncError(error)}',
          ),
        );
        debugPrint('Supabase push failed for box ${box.id}: $error');
      }
    }
    return failures;
  }

  Future<void> _replaceWorkOrders() async {
    final rows = await remote.fetchAll(SupabaseTables.workOrders);
    if (rows.isEmpty && local.workOrders.isNotEmpty) return;
    final incoming = [
      for (final row in rows) LocalWorkOrder.fromRemote(_normalize(row)),
    ];
    final ids = incoming.map((order) => order.id).toSet();
    final stale = local.workOrders.keys.where((key) => !ids.contains(key));
    await local.workOrders.deleteAll(stale);
    for (final order in incoming) {
      await local.workOrders.put(order.id, order);
    }
  }

  Future<void> _replacePackagingTypes() async {
    final rows = await remote.fetchAll(SupabaseTables.packagingTypes);
    if (rows.isEmpty && local.packagingTypes.isNotEmpty) return;
    final incoming = [
      for (final row in rows) LocalPackagingType.fromRemote(_normalize(row)),
    ];
    final ids = incoming.map((type) => type.id).toSet();
    final stale = local.packagingTypes.keys.where((key) => !ids.contains(key));
    await local.packagingTypes.deleteAll(stale);
    for (final type in incoming) {
      await local.packagingTypes.put(type.id, type);
    }
  }

  Future<void> _pullBoxes() async {
    final stored = cursors.read(SupabaseTables.productionBoxes);
    final since = stored?.subtract(_cursorOverlap);
    final rows = await remote.fetchAll(
      SupabaseTables.productionBoxes,
      updatedAfter: since,
    );
    DateTime? latest = since;
    for (final row in rows) {
      final remoteBox = LocalProductionBox.fromRemote(_normalize(row));
      final current = local.productionBoxes.get(remoteBox.id);
      if (latest == null || remoteBox.updatedAt.isAfter(latest)) {
        latest = remoteBox.updatedAt;
      }
      if (current != null &&
          current.syncStatus == LocalSyncFlag.unsynced &&
          !current.updatedAt.isBefore(remoteBox.updatedAt)) {
        continue;
      }
      if (current == null || !remoteBox.updatedAt.isBefore(current.updatedAt)) {
        await local.productionBoxes.put(remoteBox.id, remoteBox);
      }
    }
    if (rows.isNotEmpty && latest != null) {
      await cursors.write(SupabaseTables.productionBoxes, latest);
    }
  }
}

Map<String, dynamic> _normalize(Map<String, dynamic> row) {
  return {
    for (final entry in row.entries)
      entry.key: entry.value is double
          ? (entry.value as double).toInt()
          : entry.value,
  };
}

DateTime? _serverUpdatedAt(Map<String, dynamic>? row) {
  final raw = row?['updated_at'];
  if (raw is DateTime) return raw.toUtc();
  if (raw is String) return DateTime.tryParse(raw)?.toUtc();
  return null;
}
