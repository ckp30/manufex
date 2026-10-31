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

/// Pushes sealed boxes, then refreshes the Hive cache from Supabase.
///
/// Work orders and packaging types are replaced from the server when that
/// read actually returns rows. An empty read keeps the cache. A local box
/// that is still unsynced and newer than the server row is kept.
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
  }) : tenant =
           tenant ??
           TenantContext(
             hasSession: () => false,
             resolveAccountId: () async => null,
           ),
       _gate = gate ?? SyncGate();

  final RemoteTableApi remote;
  final LocalHiveService local;
  final SyncCursorStore cursors;
  final bool Function() isReady;
  final Future<bool> Function() isOnline;
  final TenantContext tenant;
  final Stream<bool>? onOnline;
  final SyncGate _gate;

  /// Re-reads rows slightly behind the cursor so a write that landed during
  /// the previous fetch is not skipped forever.
  static const _cursorOverlap = Duration(minutes: 2);

  Future<void>? _inFlight;
  StreamSubscription<bool>? _subscription;

  Future<void> start() async {
    await sync();
    _subscription ??= onOnline?.listen((online) {
      if (online) unawaited(sync());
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
      if (!isReady()) return;
      try {
        if (!await isOnline()) return;
        if (!tenant.hasSession) return;
        final accountId = await tenant.accountId();
        if (accountId == null || accountId.isEmpty) return;
        await _pushBoxes(accountId);
        await _replaceWorkOrders();
        await _replacePackagingTypes();
        await _pullBoxes();
        await local.flush();
      } catch (error, stackTrace) {
        debugPrint('Supabase sync failed: $error\n$stackTrace');
      }
    });
  }

  Future<void> _pushBoxes(String accountId) async {
    for (final box in local.unsyncedBoxes()) {
      try {
        await remote.upsert(
          SupabaseTables.productionBoxes,
          tenant.stamp(box.toRemote(), accountId),
        );
        await local.productionBoxes.put(
          box.id,
          box.copyWith(syncStatus: LocalSyncFlag.synced),
        );
      } catch (error) {
        debugPrint('Supabase push failed for box ${box.id}: $error');
      }
    }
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
