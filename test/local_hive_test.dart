import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/local/local_hive_service.dart';
import 'package:manufex/core/database/local/local_packaging_type.dart';
import 'package:manufex/core/database/local/local_production_box.dart';
import 'package:manufex/core/database/local/local_sync_flag.dart';
import 'package:manufex/core/database/local/local_work_order.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late LocalHiveService hive;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_local_hive');
    Hive.init(directory.path);
    hive = LocalHiveService();
    await hive.open();
  });

  tearDown(() async {
    await hive.workOrders.clear();
    await hive.packagingTypes.clear();
    await hive.productionBoxes.clear();
  });

  tearDownAll(() async {
    await hive.workOrders.close();
    await hive.packagingTypes.close();
    await hive.productionBoxes.close();
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  test('caches master data and keeps an unsynced box on device', () async {
    final updatedAt = DateTime.utc(2026, 10, 12, 3);
    await hive.workOrders.put(
      'wo-1',
      LocalWorkOrder(
        id: 'wo-1',
        woCode: 'WO-1042',
        productName: 'Aluminum Housing',
        isActive: true,
        updatedAt: updatedAt,
      ),
    );
    await hive.packagingTypes.put(
      'pkg-1',
      LocalPackagingType(
        id: 'pkg-1',
        name: 'Carton 18',
        maxCapacity: 18,
        updatedAt: updatedAt,
      ),
    );
    await hive.productionBoxes.put(
      'box-1',
      LocalProductionBox(
        id: 'box-1',
        uniqueCode: 'wo-1-1-1728697200000',
        workOrderCode: 'WO-1042',
        packagingName: 'Carton 18',
        maxCapacity: 18,
        currentCounter: 18,
        boxNumber: 1,
        status: LocalBoxStatus.inTransit,
        updatedAt: updatedAt,
      ),
    );

    expect(hive.activeWorkOrders().single.woCode, 'WO-1042');
    expect(hive.packagingTypes.get('pkg-1')!.maxCapacity, 18);
    final stored = hive.unsyncedBoxes().single;
    expect(stored.syncStatus, LocalSyncFlag.unsynced);
    expect(stored.toRemote().containsKey('sync_status'), isFalse);
    expect(stored.toRemote()['status'], 'In-Transit');
  });

  test('a remote box is stored as synced', () {
    final box = LocalProductionBox.fromRemote({
      'id': 'box-2',
      'unique_code': 'WO-1048-2-1',
      'work_order_code': 'WO-1048',
      'packaging_name': 'Crate 12',
      'max_capacity': 12,
      'current_counter': 12,
      'box_number': 2,
      'status': 'Completed',
      'variance_reason': 'One unit short',
      'updated_at': '2026-10-12T03:00:00.000Z',
    });

    expect(box.isSynced, isTrue);
    expect(box.varianceReason, 'One unit short');
    expect(box.boxNumber, 2);
  });
}
