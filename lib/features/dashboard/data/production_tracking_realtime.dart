import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Subscribes to tenant-scoped Postgres changes that affect the tracking
/// dashboard. Emits a signal whenever a relevant row changes; consumers should
/// debounce reloads.
class ProductionTrackingRealtime {
  ProductionTrackingRealtime(this._client);

  final SupabaseClient Function() _client;

  RealtimeChannel? _channel;
  String? _accountId;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;
  String? get accountId => _accountId;

  Future<void> subscribe(String accountId) async {
    if (accountId.isEmpty) return;
    if (_channel != null && _accountId == accountId) return;
    await unsubscribe();
    _accountId = accountId;

    final client = _client();
    final channel = client.channel('tracking-dashboard-$accountId');
    void signal(PostgresChangePayload _) {
      if (!_changes.isClosed) _changes.add(null);
    }

    PostgresChangeFilter filter(String column) => PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: column,
      value: accountId,
    );

    for (final table in const [
      'work_orders',
      'production_boxes',
      'reject_scans',
      'warehouse_receipts',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: filter('subscription_account_id'),
        callback: signal,
      );
    }

    channel.subscribe((status, [error]) {
      if (error != null) {
        debugPrint('Tracking realtime $status: $error');
      }
    });
    _channel = channel;
  }

  Future<void> unsubscribe() async {
    final channel = _channel;
    _channel = null;
    _accountId = null;
    if (channel != null) {
      await _client().removeChannel(channel);
    }
  }

  Future<void> dispose() async {
    await unsubscribe();
    await _changes.close();
  }
}
