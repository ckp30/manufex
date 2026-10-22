import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/supabase/database_bloat_maintenance.dart';

void main() {
  test('calls bersihkan_database_bloat when a check is due', () async {
    final calls = <String>[];
    DateTime? saved;
    final maintenance = DatabaseBloatMaintenance(
      rpc: () async {
        calls.add(DatabaseBloatMaintenance.rpcName);
        return {'bloated': false, 'tables': <Object?>[]};
      },
      isReady: () => true,
      isOnline: () async => true,
      clock: () => DateTime.utc(2026, 10, 17, 4),
      rememberCheckedAt: (checkedAt) async {
        saved = checkedAt;
      },
    );

    await maintenance.check();

    expect(calls, [DatabaseBloatMaintenance.rpcName]);
    expect(saved, DateTime.utc(2026, 10, 17, 4));
  });

  test('skips the rpc until the interval has passed', () async {
    var calls = 0;
    final maintenance = DatabaseBloatMaintenance(
      rpc: () async {
        calls += 1;
        return {'bloated': true};
      },
      isReady: () => true,
      isOnline: () async => true,
      clock: () => DateTime.utc(2026, 10, 17, 8),
      lastCheckedAt: () => DateTime.utc(2026, 10, 17, 4),
    );

    await maintenance.check();

    expect(calls, 0);
  });

  test('skips the rpc while offline or disconnected', () async {
    var calls = 0;
    final offline = DatabaseBloatMaintenance(
      rpc: () async {
        calls += 1;
        return {'bloated': false};
      },
      isReady: () => true,
      isOnline: () async => false,
    );
    final disconnected = DatabaseBloatMaintenance(
      rpc: () async {
        calls += 1;
        return {'bloated': false};
      },
      isReady: () => false,
      isOnline: () async => true,
    );

    await offline.check();
    await disconnected.check();

    expect(calls, 0);
  });

  test('a failed rpc does not count as a completed check', () async {
    var remembered = false;
    final maintenance = DatabaseBloatMaintenance(
      rpc: () async => throw StateError('missing function'),
      isReady: () => true,
      isOnline: () async => true,
      rememberCheckedAt: (_) async {
        remembered = true;
      },
    );

    await maintenance.check();

    expect(remembered, isFalse);
  });
}
