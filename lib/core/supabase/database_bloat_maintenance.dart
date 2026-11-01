import 'dart:async';

import 'package:flutter/foundation.dart';

/// Calls the Supabase RPC [rpcName] on a fixed interval.
///
/// The database function checks dead row versions and analyzes a table when
/// that table is bloated. Autovacuum, configured in the schema, reclaims the
/// space. A device that already checked inside [interval] waits.
class DatabaseBloatMaintenance {
  DatabaseBloatMaintenance({
    required this.rpc,
    required this.isReady,
    required this.isOnline,
    this.onOnline,
    DateTime Function()? clock,
    this.interval = const Duration(hours: 6),
    DateTime? Function()? lastCheckedAt,
    Future<void> Function(DateTime checkedAt)? rememberCheckedAt,
  }) : _clock = clock ?? DateTime.now,
       _lastCheckedAt = lastCheckedAt ?? (() => null),
       _rememberCheckedAt = rememberCheckedAt ?? ((_) async {});

  static const rpcName = 'bersihkan_database_bloat';

  final Future<dynamic> Function() rpc;
  final bool Function() isReady;
  final Future<bool> Function() isOnline;
  final Stream<bool>? onOnline;
  final Duration interval;
  final DateTime Function() _clock;
  final DateTime? Function() _lastCheckedAt;
  final Future<void> Function(DateTime checkedAt) _rememberCheckedAt;

  Timer? _timer;
  StreamSubscription<bool>? _subscription;
  Future<void>? _inFlight;

  /// Checks once, then again every [interval] and whenever the device is online.
  void start() {
    unawaited(check());
    _timer ??= Timer.periodic(interval, (_) {
      unawaited(check());
    });
    _subscription ??= onOnline?.listen((online) {
      if (online) unawaited(check());
    });
  }

  Future<void> check() {
    final existing = _inFlight;
    if (existing != null) return existing;
    late final Future<void> run;
    run = _run().whenComplete(() {
      if (identical(_inFlight, run)) _inFlight = null;
    });
    _inFlight = run;
    return run;
  }

  Future<void> _run() async {
    if (!isReady()) return;
    try {
      if (!await isOnline()) return;
    } catch (error, stackTrace) {
      debugPrint('Database bloat check skipped: $error\n$stackTrace');
      return;
    }
    final now = _clock();
    final previous = _lastCheckedAt();
    if (previous != null && now.difference(previous) < interval) return;
    try {
      final report = await rpc();
      await _rememberCheckedAt(now);
      if (_isBloated(report)) {
        debugPrint('Database bloat detected: $report');
      }
    } catch (error, stackTrace) {
      final message = error.toString();
      // Expected when JWT is missing or EXECUTE was not granted on remote.
      if (message.contains('42501') ||
          message.contains('permission denied')) {
        debugPrint('Database bloat check skipped (no permission)');
        return;
      }
      debugPrint('Database bloat check failed: $error\n$stackTrace');
    }
  }

  bool _isBloated(dynamic report) {
    if (report is Map) return report['bloated'] == true;
    return false;
  }
}
