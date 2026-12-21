import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_api.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/services/reject_claim_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/services/reject_scan_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_sync.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_manifest_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late WorkOrderLocalService workOrders;
  late PackagingTypeLocalService packagingTypes;
  late ProductionBoxLocalService boxes;
  late WarehouseInboundLocalService inbounds;
  late WarehouseReceiptService receipts;
  late _Api api;
  late _Remote remote;
  late WarehouseReceiptSync sync;
  var online = true;
  var ready = true;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_warehouse');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);
    await Hive.openBox<RejectScanModel>(HiveBoxes.rejectScans);
  });

  setUp(() async {
    online = true;
    ready = true;
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds).clear();
    await Hive.box<RejectScanModel>(HiveBoxes.rejectScans).clear();
    workOrders = WorkOrderLocalService();
    packagingTypes = PackagingTypeLocalService();
    boxes = ProductionBoxLocalService();
    inbounds = WarehouseInboundLocalService();
    receipts = WarehouseReceiptService(
      boxes: boxes,
      workOrders: workOrders,
      inbounds: inbounds,
      clock: () => DateTime.utc(2026, 10, 12, 4),
    );
    api = _Api();
    remote = _Remote();
    sync = WarehouseReceiptSync(
      api: api,
      remote: remote,
      boxes: boxes,
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      inbounds: inbounds,
      isReady: () => ready,
      isOnline: () async => online,
      tenant: TenantContext(
        hasSession: () => true,
        resolveAccountId: () async => 'acct-test',
      ),
    );
    await _seed(workOrders, packagingTypes, boxes);
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  test('lookup reads the sealed box and rejects an open box', () async {
    final manifest = receipts.lookup('wo-1-B-001-1');
    expect(manifest.woNumber, 'WO-1042');
    expect(manifest.boxNumber, 'B-001');
    expect(manifest.expectedQuantity, 18);

    await boxes.put(
      boxes
          .getByIdOrThrow('box-1')
          .copyWith(currentStatus: ProductionBoxStatus.inProduction),
    );
    expect(
      () => receipts.lookup('wo-1-B-001-1'),
      throwsA(isA<CacheException>()),
    );
  });

  test(
    'receipt stores the full box and leaves reject for quality control',
    () async {
      final saved = await receipts.confirm(boxId: 'box-1');
      expect(saved.alreadyReceived, isTrue);
      expect(saved.receivedQuantity, 18);
      expect(saved.rejectQuantity, 0);
      final check = receipts.orderChecks().single;
      expect(check.targetQuantity, 54);
      expect(check.receivedQuantity, 18);
      expect(check.matches, isFalse);
      expect(
        boxes.getById('box-1')!.currentStatus,
        ProductionBoxStatus.completed,
      );
      expect(receipts.stockOnHand(), 18);
      expect(inbounds.findByProductionBox('box-1')!.varianceReason, isNull);
    },
  );

  test('posts a completed receipt and marks it synced', () async {
    await receipts.confirm(boxId: 'box-1');
    online = false;
    await sync.sync();
    expect(api.posts, isEmpty);
    expect(
      inbounds.findByProductionBox('box-1')!.syncStatus,
      SyncStatus.pending,
    );

    online = true;
    await sync.sync();
    expect(api.posts.single['unique_code'], 'wo-1-B-001-1');
    expect(api.posts.single['received_quantity'], 18);
    final boxRow = remote.upserts.singleWhere(
      (row) => row['table'] == SupabaseTables.productionBoxes,
    );
    final receiptRow = remote.upserts.singleWhere(
      (row) => row['table'] == SupabaseTables.warehouseReceipts,
    );
    expect(boxRow['status'], 'Completed');
    expect(receiptRow['received_quantity'], 18);
    expect(
      inbounds.findByProductionBox('box-1')!.syncStatus,
      SyncStatus.synced,
    );
    expect(boxes.getById('box-1')!.syncStatus, SyncStatus.synced);
  });

  test(
    'quality control claims a reject without changing the received count',
    () async {
      await receipts.confirm(boxId: 'box-1');
      final claims = RejectClaimService(
        inbounds: inbounds,
        clock: () => DateTime.utc(2026, 10, 12, 5),
      );
      await expectLater(
        claims.claim(productionBoxId: 'box-1', quantity: 2, reason: ' '),
        throwsA(isA<CacheException>()),
      );

      await claims.claim(
        productionBoxId: 'box-1',
        quantity: 2,
        reason: 'Penyok',
      );
      final saved = inbounds.findByProductionBox('box-1')!;
      expect(saved.receivedQuantity, 18);
      expect(saved.rejectQuantity, 2);
      expect(saved.rejectReason, 'Penyok');
      expect(receipts.stockOnHand(), 18);
    },
  );

  testWidgets(
    'confirm receipt does not ask the warehouse for a reject reason',
    (tester) async {
      await sl.reset();
      sl.registerSingleton<WarehouseReceiptService>(receipts);
      addTearDown(sl.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const WarehouseManifestPage(code: 'wo-1-B-001-1'),
        ),
      );
      await tester.pump();

      expect(find.text('WO-1042 · Housing'), findsOneWidget);
      expect(find.text('B-001'), findsOneWidget);
      expect(find.text('Jumlah diharapkan'), findsOneWidget);
      expect(find.text('Reason for variance'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Konfirmasi penerimaan'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  test('a quality control scan is stored as one reject', () async {
    final recorder = RejectScanService(
      workOrders: workOrders,
      scans: RejectScanLocalService(),
      clock: () => DateTime.utc(2026, 10, 12, 5),
    );
    await expectLater(
      recorder.record('unknown'),
      throwsA(isA<CacheException>()),
    );
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-2',
        woNumber: 'WO-1043',
        productName: 'Bracket',
        barcode: '8902',
        targetQuantity: 18,
        status: WorkOrderStatus.inProgress,
        createdAt: DateTime.utc(2026, 10, 12, 3),
        updatedAt: DateTime.utc(2026, 10, 12, 3),
      ),
    );
    final saved = await recorder.record('8901');
    final second = await recorder.record('8902');
    expect(saved.productName, 'Housing');
    expect(saved.boxNumber, 'RB-001');
    expect(second.boxNumber, 'RB-001');
    expect(saved.isSealed, isFalse);
    expect(RejectScanLocalService().openBoxes().single.quantity, 2);

    final sealed = await recorder.sealBox('RB-001');
    expect(sealed.boxNumber, 'RB-001');
    expect(sealed.productName, 'Campuran');
    expect(sealed.quantity, 2);
    expect(sealed.lines, const ['Bracket · 1', 'Housing · 1']);
    expect(sealed.qrData, 'REJECT-wo-1-RB-001-1791781200000');
    expect(sealed.stage, RepairStage.waiting);
    expect(recorder.labelFor(sealed).woNumber, 'Campuran');
    expect(recorder.labelFor(sealed).detail, const [
      'Bracket · 1',
      'Housing · 1',
    ]);

    final repairing = await recorder.setBoxStage(
      rawCode: sealed.qrData!,
      stage: RepairStage.repairing,
    );
    expect(repairing.stage, RepairStage.repairing);
    expect(
      RejectScanLocalService()
          .findRepairBox('reject-wo-1-rb-001-1791781200000')!
          .stage,
      RepairStage.repairing,
    );
  });
}

Future<void> _seed(
  WorkOrderLocalService workOrders,
  PackagingTypeLocalService packagingTypes,
  ProductionBoxLocalService boxes,
) async {
  final now = DateTime.utc(2026, 10, 12, 3);
  await workOrders.put(
    WorkOrderModel(
      id: 'wo-1',
      woNumber: 'WO-1042',
      productName: 'Housing',
      barcode: '8901',
      targetQuantity: 54,
      status: WorkOrderStatus.inProgress,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await packagingTypes.put(
    PackagingTypeModel(
      id: 'pkg-1',
      code: '18-PCS',
      name: '18 pcs',
      maxCapacity: 18,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await boxes.put(
    ProductionBoxModel(
      id: 'box-1',
      boxNumber: 'B-001',
      uniqueCode: 'wo-1-B-001-1',
      qrData: 'wo-1-B-001-1',
      workOrderId: 'wo-1',
      packagingTypeId: 'pkg-1',
      maxCapacity: 18,
      contentCounter: 18,
      currentStatus: ProductionBoxStatus.inTransit,
      createdAt: now,
      updatedAt: now,
    ),
  );
}

class _Api implements WarehouseReceiptApi {
  final posts = <Map<String, dynamic>>[];

  @override
  bool deliversRemotely = true;

  @override
  Future<void> postReceipt(Map<String, dynamic> receipt) async {
    posts.add(Map<String, dynamic>.from(receipt));
  }
}

class _Remote implements RemoteTableApi {
  final upserts = <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  }) async {
    return const [];
  }

  @override
  Future<Map<String, dynamic>?> upsert(
    String table,
    Map<String, dynamic> row,
  ) async {
    final stored = {
      ...row,
      'updated_at':
          row['updated_at'] ?? DateTime.now().toUtc().toIso8601String(),
    };
    upserts.add({...stored, 'table': table});
    return Map<String, dynamic>.from(stored);
  }

  @override
  Future<void> deleteById(String table, String id) async {}
}
