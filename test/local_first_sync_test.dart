import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/local/local_hive_service.dart';
import 'package:manufex/core/database/local/local_production_box.dart';
import 'package:manufex/core/database/local/local_sync_flag.dart';
import 'package:manufex/core/database/local/local_work_order.dart';
import 'package:manufex/core/supabase/local_first_sync.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/sync_cursor_store.dart';
import 'package:manufex/core/supabase/tenant_context.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late LocalHiveService hive;
  late MemoryRemote remote;
  late MemoryCursors cursors;
  late LocalFirstSync sync;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_sync');
    Hive.init(directory.path);
    hive = LocalHiveService();
    await hive.open();
  });

  setUp(() async {
    await hive.workOrders.clear();
    await hive.packagingTypes.clear();
    await hive.productionBoxes.clear();
    remote = MemoryRemote();
    cursors = MemoryCursors();
    sync = LocalFirstSync(
      remote: remote,
      local: hive,
      cursors: cursors,
      isReady: () => true,
      isOnline: () async => true,
      tenant: TenantContext(
        hasSession: () => true,
        resolveAccountId: () async => 'acct-test',
      ),
    );
  });

  tearDownAll(() async {
    await hive.workOrders.close();
    await hive.packagingTypes.close();
    await hive.productionBoxes.close();
  });

  test('replaces master data from the server', () async {
    await hive.workOrders.put(
      'stale',
      LocalWorkOrder(
        id: 'stale',
        woCode: 'WO-OLD',
        productName: 'Old',
        isActive: true,
        updatedAt: DateTime.utc(2026, 10, 1),
      ),
    );
    remote.rows[SupabaseTables.workOrders] = [
      {
        'id': 'wo-1',
        'wo_code': 'WO-1042',
        'product_name': 'Aluminum Housing',
        'is_active': true,
        'updated_at': '2026-10-12T03:00:00.000Z',
      },
    ];
    remote.rows[SupabaseTables.packagingTypes] = [
      {
        'id': 'pkg-1',
        'name': 'Carton 18',
        'max_capacity': 18,
        'updated_at': '2026-10-12T03:00:00.000Z',
      },
    ];

    await sync.sync();

    expect(hive.workOrders.containsKey('stale'), isFalse);
    expect(hive.activeWorkOrders().single.woCode, 'WO-1042');
    expect(hive.packagingTypes.get('pkg-1')!.maxCapacity, 18);
  });

  test('pushes an unsynced box and keeps a newer local edit', () async {
    final older = DateTime.utc(2026, 10, 12, 1);
    final newer = DateTime.utc(2026, 10, 12, 4);
    await hive.productionBoxes.put(
      'box-local',
      LocalProductionBox(
        id: 'box-local',
        uniqueCode: 'local-code',
        workOrderCode: 'WO-1042',
        packagingName: 'Carton 18',
        maxCapacity: 18,
        currentCounter: 18,
        boxNumber: 3,
        status: LocalBoxStatus.inTransit,
        updatedAt: newer,
      ),
    );
    remote.rows[SupabaseTables.productionBoxes] = [
      {
        'id': 'box-local',
        'unique_code': 'server-code',
        'work_order_code': 'WO-1042',
        'packaging_name': 'Carton 18',
        'max_capacity': 18,
        'current_counter': 10,
        'box_number': 3,
        'status': 'In-Transit',
        'variance_reason': null,
        'updated_at': older.toIso8601String(),
      },
      {
        'id': 'box-remote',
        'unique_code': 'remote-code',
        'work_order_code': 'WO-1042',
        'packaging_name': 'Carton 18',
        'max_capacity': 18,
        'current_counter': 18,
        'box_number': 4,
        'status': 'Completed',
        'variance_reason': 'Short one',
        'updated_at': '2026-10-12T05:00:00.000Z',
      },
    ];

    await sync.sync();

    final kept = hive.productionBoxes.get('box-local')!;
    expect(kept.uniqueCode, 'local-code');
    expect(kept.isSynced, isTrue);
    expect(remote.upserts.single['unique_code'], 'local-code');
    expect(hive.productionBoxes.get('box-remote')!.varianceReason, 'Short one');
    expect(cursors.values[SupabaseTables.productionBoxes], isNotNull);
  });

  test('keeps a newer unsynced box when the push fails', () async {
    remote.failUpserts = true;
    final newer = DateTime.utc(2026, 10, 12, 4);
    await hive.productionBoxes.put(
      'box-local',
      LocalProductionBox(
        id: 'box-local',
        uniqueCode: 'local-code',
        workOrderCode: 'WO-1042',
        packagingName: 'Carton 18',
        maxCapacity: 18,
        currentCounter: 18,
        boxNumber: 3,
        status: LocalBoxStatus.inTransit,
        updatedAt: newer,
      ),
    );
    remote.rows[SupabaseTables.productionBoxes] = [
      {
        'id': 'box-local',
        'unique_code': 'server-code',
        'work_order_code': 'WO-1042',
        'packaging_name': 'Carton 18',
        'max_capacity': 18,
        'current_counter': 10,
        'box_number': 3,
        'status': 'In-Transit',
        'variance_reason': null,
        'updated_at': '2026-10-12T01:00:00.000Z',
      },
    ];

    await sync.sync();

    final kept = hive.productionBoxes.get('box-local')!;
    expect(kept.uniqueCode, 'local-code');
    expect(kept.syncStatus, LocalSyncFlag.unsynced);
  });

  test('keeps cached master data when the server read is empty', () async {
    await hive.workOrders.put(
      'stale',
      LocalWorkOrder(
        id: 'stale',
        woCode: 'WO-OLD',
        productName: 'Old',
        isActive: true,
        updatedAt: DateTime.utc(2026, 10, 1),
      ),
    );

    await sync.sync();

    expect(hive.workOrders.containsKey('stale'), isTrue);
    expect(hive.workOrders.get('stale')!.woCode, 'WO-OLD');
  });
}

class MemoryRemote implements RemoteTableApi {
  final rows = <String, List<Map<String, dynamic>>>{};
  final upserts = <Map<String, dynamic>>[];
  var failUpserts = false;

  @override
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  }) async {
    final all = rows[table] ?? const <Map<String, dynamic>>[];
    final matched = updatedAfter == null
        ? all
        : all.where((row) {
            final at = DateTime.parse(row['updated_at'] as String).toUtc();
            return !at.isBefore(updatedAfter);
          });
    return [for (final row in matched) Map<String, dynamic>.from(row)];
  }

  @override
  Future<Map<String, dynamic>?> upsert(
    String table,
    Map<String, dynamic> row,
  ) async {
    if (failUpserts) throw Exception('offline');
    final stored = Map<String, dynamic>.from(row);
    stored['updated_at'] ??= DateTime.now().toUtc().toIso8601String();
    upserts.add(Map<String, dynamic>.from(stored));
    final list = rows.putIfAbsent(table, () => []);
    list.removeWhere((item) => item['id'] == row['id']);
    list.add(Map<String, dynamic>.from(stored));
    return Map<String, dynamic>.from(stored);
  }

  @override
  Future<void> deleteById(String table, String id) async {
    rows[table]?.removeWhere((row) => row['id'] == id);
  }
}

class MemoryCursors implements SyncCursorStore {
  final values = <String, DateTime>{};

  @override
  DateTime? read(String table) => values[table];

  @override
  Future<void> write(String table, DateTime value) async {
    values[table] = value.toUtc();
  }
}
