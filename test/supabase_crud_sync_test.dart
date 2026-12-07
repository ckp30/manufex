import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/bom/data/datasources/bom_local_services.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late WorkOrderLocalService workOrders;
  late PackagingTypeLocalService packagingTypes;
  late ProductionBoxLocalService boxes;
  late CatalogProductLocalService products;
  late UnitLocalService units;
  late ItemLocalService items;
  late BomLocalService boms;
  late _MemoryRemote remote;
  late SupabaseCrudSync sync;
  var online = true;
  var signedIn = true;
  const accountId = 'acct-test';

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_crud');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<CatalogProductModel>(HiveBoxes.catalogProducts);
    await Hive.openBox<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure);
    await Hive.openBox<InventoryItemModel>(HiveBoxes.inventoryItems);
    await Hive.openBox<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials);
  });

  setUp(() async {
    online = true;
    signedIn = true;
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<CatalogProductModel>(HiveBoxes.catalogProducts).clear();
    await Hive.box<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure).clear();
    await Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems).clear();
    await Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials).clear();
    workOrders = WorkOrderLocalService();
    packagingTypes = PackagingTypeLocalService();
    boxes = ProductionBoxLocalService();
    products = CatalogProductLocalService();
    units = UnitLocalService();
    items = ItemLocalService();
    boms = BomLocalService();
    remote = _MemoryRemote();
    sync = SupabaseCrudSync(
      remote: remote,
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      boxes: boxes,
      products: products,
      units: units,
      items: items,
      boms: boms,
      isReady: () => true,
      isOnline: () async => online,
      tenant: TenantContext(
        hasSession: () => signedIn,
        resolveAccountId: () async => accountId,
      ),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  test('does nothing while the device is offline', () async {
    online = false;
    await workOrders.put(_order());
    await sync.sync();
    expect(remote.upserts, isEmpty);
  });

  test('does nothing without a signed-in tenant session', () async {
    signedIn = false;
    await workOrders.put(_order());
    final ok = await sync.sync();
    expect(ok, isFalse);
    expect(remote.upserts, isEmpty);
  });

  test('stamps subscription_account_id on every push', () async {
    final now = DateTime.utc(2026, 10, 12, 3);
    await workOrders.put(_order());
    await packagingTypes.put(
      PackagingTypeModel(
        id: '22222222-2222-4222-8222-222222222221',
        code: 'CARTON-18',
        name: 'Carton 18',
        maxCapacity: 18,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await sync.sync();
    expect(remote.upserts, isNotEmpty);
    for (final row in remote.upserts) {
      expect(row['subscription_account_id'], accountId);
    }
  });

  test('seeds standard units for an empty tenant then pushes them', () async {
    expect(units.getAll(), isEmpty);
    remote.rows[SupabaseTables.unitsOfMeasure] = [];

    await sync.sync();

    expect(units.getAll(), isNotEmpty);
    final unitPushes = remote.upserts
        .where((row) => row['table'] == SupabaseTables.unitsOfMeasure)
        .toList();
    expect(unitPushes, isNotEmpty);
    expect(
      unitPushes.every((row) => row['subscription_account_id'] == accountId),
      isTrue,
    );
    expect(unitPushes.any((row) => row['id'] == 'pcs'), isTrue);
  });

  test('pushes master data and boxes, then pulls server rows', () async {
    final now = DateTime.utc(2026, 10, 12, 3);
    await workOrders.put(_order());
    await packagingTypes.put(
      PackagingTypeModel(
        id: '22222222-2222-4222-8222-222222222221',
        code: 'CARTON-18',
        name: 'Carton 18',
        maxCapacity: 18,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await products.put(
      CatalogProductModel(
        id: '33333333-3333-4333-8333-333333333331',
        name: 'Housing',
        barcode: '8901',
        isRegistered: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await boxes.put(_box(status: ProductionBoxStatus.inProduction));
    await boxes.put(
      _box(
        id: '44444444-4444-4444-8444-444444444442',
        status: ProductionBoxStatus.inTransit,
        counter: 18,
      ),
    );
    remote.rows[SupabaseTables.catalogProducts] = [
      {
        'id': '33333333-3333-4333-8333-333333333332',
        'name': 'Remote board',
        'barcode': '8902',
        'is_registered': true,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];

    await sync.sync();

    final tables = remote.upserts.map((row) => row['table']).toSet();
    expect(tables, contains(SupabaseTables.workOrders));
    expect(tables, contains(SupabaseTables.packagingTypes));
    expect(tables, contains(SupabaseTables.catalogProducts));
    expect(
      remote.upserts.singleWhere(
        (row) => row['id'] == '44444444-4444-4444-8444-444444444441',
      )['status'],
      'In-Production',
    );
    expect(
      remote.upserts.singleWhere(
        (row) => row['id'] == '44444444-4444-4444-8444-444444444442',
      )['status'],
      'In-Transit',
    );
    expect(
      products.getById('33333333-3333-4333-8333-333333333332')!.name,
      'Remote board',
    );
  });

  test('merges server rows and keeps local edits', () async {
    final now = DateTime.utc(2026, 10, 12, 3);
    await products.put(
      CatalogProductModel(
        id: '33333333-3333-4333-8333-333333333333',
        name: 'Local only',
        barcode: '1111',
        isRegistered: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await workOrders.put(_order());
    remote.rows[SupabaseTables.catalogProducts] = [
      {
        'id': '33333333-3333-4333-8333-333333333332',
        'name': 'Remote board',
        'barcode': '8902',
        'is_registered': true,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];
    remote.rows[SupabaseTables.workOrders] = [
      {
        'id': '11111111-1111-4111-8111-111111111112',
        'wo_code': 'WO-9',
        'product_name': 'Remote housing',
        'barcode': '8902',
        'target_quantity': 10,
        'status': 'open',
        'is_active': true,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];

    final replaced = await sync.replaceLocalWithRemote();

    expect(replaced, isTrue);
    expect(remote.upserts, isEmpty);
    expect(
      products.getById('33333333-3333-4333-8333-333333333333')!.name,
      'Local only',
    );
    expect(
      products.getById('33333333-3333-4333-8333-333333333332')!.name,
      'Remote board',
    );
    expect(
      workOrders.getById('11111111-1111-4111-8111-111111111111'),
      isNotNull,
    );
    expect(
      workOrders.getById('11111111-1111-4111-8111-111111111112')!.productName,
      'Remote housing',
    );
  });

  test('keeps local rows when the server cannot be read', () async {
    final now = DateTime.utc(2026, 10, 12, 3);
    await products.put(
      CatalogProductModel(
        id: '33333333-3333-4333-8333-333333333333',
        name: 'Local only',
        barcode: '1111',
        isRegistered: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    remote.failFetch = true;

    final replaced = await sync.replaceLocalWithRemote();

    expect(replaced, isFalse);
    expect(
      products.getById('33333333-3333-4333-8333-333333333333')!.name,
      'Local only',
    );
  });

  test('sends an offline delete after the network returns', () async {
    final now = DateTime.utc(2026, 10, 12, 3);
    remote.rows[SupabaseTables.packagingTypes] = [
      {
        'id': '22222222-2222-4222-8222-222222222221',
        'name': 'Carton 18',
        'code': 'CARTON-18',
        'max_capacity': 18,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];
    online = false;
    final result = await sync.deleteNow(
      SupabaseTables.packagingTypes,
      '22222222-2222-4222-8222-222222222221',
    );
    expect(result, RemoteWrite.unavailable);
    expect(remote.rows[SupabaseTables.packagingTypes], hasLength(1));

    online = true;
    await sync.sync();
    expect(remote.rows[SupabaseTables.packagingTypes], isEmpty);
  });

  test('keeps an open box when the server has no copy', () async {
    await boxes.put(_box());

    final merged = await sync.replaceLocalWithRemote();

    expect(merged, isTrue);
    expect(
      boxes.getById('44444444-4444-4444-8444-444444444441')!.contentCounter,
      0,
    );
    expect(
      boxes.getById('44444444-4444-4444-8444-444444444441')!.currentStatus,
      ProductionBoxStatus.inProduction,
    );
  });

  test('keeps a newer local box when the server row is older', () async {
    final older = DateTime.utc(2026, 10, 12, 1);
    final newer = DateTime.utc(2026, 10, 12, 5);
    await workOrders.put(_order());
    await packagingTypes.put(
      PackagingTypeModel(
        id: '22222222-2222-4222-8222-222222222221',
        code: 'CARTON-18',
        name: 'Carton 18',
        maxCapacity: 18,
        createdAt: newer,
        updatedAt: newer,
      ),
    );
    await boxes.put(
      _box(
        id: '44444444-4444-4444-8444-444444444442',
        status: ProductionBoxStatus.completed,
        counter: 18,
      ).copyWith(
        updatedAt: newer,
        completedAt: newer,
        syncStatus: SyncStatus.synced,
      ),
    );
    remote.rows[SupabaseTables.productionBoxes] = [
      {
        'id': '44444444-4444-4444-8444-444444444442',
        'unique_code': 'stale-code',
        'work_order_code': 'WO-1042',
        'packaging_name': 'Carton 18',
        'max_capacity': 18,
        'current_counter': 10,
        'box_number': 2,
        'status': 'In-Transit',
        'updated_at': older.toIso8601String(),
      },
    ];

    await sync.replaceLocalWithRemote();

    final kept = boxes.getById('44444444-4444-4444-8444-444444444442')!;
    expect(kept.uniqueCode, 'code-44444444-4444-4444-8444-444444444442');
    expect(kept.contentCounter, 18);
    expect(kept.currentStatus, ProductionBoxStatus.completed);
  });

  test('keeps a synced box when its server row cannot be matched', () async {
    await workOrders.put(_order());
    await packagingTypes.put(
      PackagingTypeModel(
        id: '22222222-2222-4222-8222-222222222221',
        code: 'CARTON-18',
        name: 'Carton 18',
        maxCapacity: 18,
        createdAt: DateTime.utc(2026, 10, 12, 3),
        updatedAt: DateTime.utc(2026, 10, 12, 3),
      ),
    );
    await boxes.put(
      _box(
        id: '44444444-4444-4444-8444-444444444442',
        status: ProductionBoxStatus.inTransit,
        counter: 18,
      ).copyWith(syncStatus: SyncStatus.synced),
    );
    remote.rows[SupabaseTables.productionBoxes] = [
      {
        'id': '44444444-4444-4444-8444-444444444442',
        'unique_code': 'server-code',
        'work_order_code': 'WO-MISSING',
        'packaging_name': 'Missing pack',
        'max_capacity': 18,
        'current_counter': 1,
        'box_number': 2,
        'status': 'In-Transit',
        'updated_at': '2026-10-12T08:00:00.000Z',
      },
    ];

    await sync.replaceLocalWithRemote();

    expect(
      boxes.getById('44444444-4444-4444-8444-444444444442')!.uniqueCode,
      'code-44444444-4444-4444-8444-444444444442',
    );
  });

  test('applies a newer server box over an older local copy', () async {
    final older = DateTime.utc(2026, 10, 12, 1);
    final newer = DateTime.utc(2026, 10, 12, 6);
    await workOrders.put(_order());
    await packagingTypes.put(
      PackagingTypeModel(
        id: '22222222-2222-4222-8222-222222222221',
        code: 'CARTON-18',
        name: 'Carton 18',
        maxCapacity: 18,
        createdAt: older,
        updatedAt: older,
      ),
    );
    await boxes.put(
      _box(
        id: '44444444-4444-4444-8444-444444444442',
        status: ProductionBoxStatus.inTransit,
        counter: 10,
      ).copyWith(updatedAt: older, syncStatus: SyncStatus.synced),
    );
    remote.rows[SupabaseTables.productionBoxes] = [
      {
        'id': '44444444-4444-4444-8444-444444444442',
        'unique_code': 'code-box-sealed',
        'work_order_code': 'WO-1042',
        'packaging_name': 'Carton 18',
        'max_capacity': 18,
        'current_counter': 18,
        'box_number': 2,
        'status': 'Completed',
        'updated_at': newer.toIso8601String(),
      },
    ];

    await sync.replaceLocalWithRemote();

    final stored = boxes.getById('44444444-4444-4444-8444-444444444442')!;
    expect(stored.currentStatus, ProductionBoxStatus.completed);
    expect(stored.contentCounter, 18);
    expect(stored.createdAt, DateTime.utc(2026, 10, 12, 3));
  });

  test('pushes and pulls inventory units and stock items', () async {
    final now = DateTime.utc(2026, 10, 30, 9);
    await units.put(
      UnitOfMeasureModel(
        id: 'pcs',
        code: 'PCS',
        nameId: 'Pcs',
        nameEn: 'Pieces',
        dimensionIndex: MeasureDimension.count.index,
        factorUnits: 1000000000,
        systemDefined: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await items.put(
      InventoryItemModel(
        id: '11111111-1111-1111-1111-111111111111',
        code: 'KULIT',
        name: 'Kulit',
        kindIndex: ItemKind.raw.index,
        categoryIndex: StockCategory.material.index,
        sectorIndex: ManufacturingSector.garment.index,
        baseUomId: 'pcs',
        description: '',
        active: true,
        stockUnits: 12000000000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    remote.rows[SupabaseTables.inventoryItems] = [
      {
        'id': '22222222-2222-2222-2222-222222222222',
        'code': 'BENANG',
        'name': 'Benang',
        'kind': 'raw',
        'category': 'supplies',
        'sector': 'garment',
        'base_uom_id': 'pcs',
        'description': 'roll',
        'active': true,
        'stock_units': 5000000000,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];

    await sync.sync();

    final unitPush = remote.upserts.singleWhere((row) => row['id'] == 'pcs');
    expect(unitPush['table'], SupabaseTables.unitsOfMeasure);
    expect(unitPush['dimension'], 'count');
    final itemPush = remote.upserts.singleWhere(
      (row) => row['id'] == '11111111-1111-1111-1111-111111111111',
    );
    expect(itemPush['table'], SupabaseTables.inventoryItems);
    expect(itemPush['code'], 'KULIT');
    expect(itemPush['stock_units'], 12000000000);
    expect(
      items.getById('22222222-2222-2222-2222-222222222222')!.name,
      'Benang',
    );
    expect(
      items.getById('22222222-2222-2222-2222-222222222222')!.categoryIndex,
      StockCategory.supplies.index,
    );
  });

  test('pushes and pulls bill of materials recipes with lines', () async {
    final now = DateTime.utc(2026, 10, 30, 11);
    const parentId = '33333333-3333-3333-3333-333333333333';
    const childId = '44444444-4444-4444-4444-444444444444';
    const bomId = '55555555-5555-5555-5555-555555555555';
    await units.put(
      UnitOfMeasureModel(
        id: 'pcs',
        code: 'PCS',
        nameId: 'Pcs',
        nameEn: 'Pieces',
        dimensionIndex: MeasureDimension.count.index,
        factorUnits: 1000000000,
        systemDefined: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await items.put(
      InventoryItemModel(
        id: parentId,
        code: 'SARUNG',
        name: 'Sarung',
        kindIndex: ItemKind.finished.index,
        sectorIndex: ManufacturingSector.garment.index,
        baseUomId: 'pcs',
        description: '',
        active: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await items.put(
      InventoryItemModel(
        id: childId,
        code: 'KULIT',
        name: 'Kulit',
        kindIndex: ItemKind.raw.index,
        sectorIndex: ManufacturingSector.garment.index,
        baseUomId: 'pcs',
        description: '',
        active: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await boms.put(
      BillOfMaterialsModel(
        id: bomId,
        code: 'BOM-SARUNG-1',
        parentItemId: parentId,
        version: '1',
        baseQuantityUnits: 1000000000,
        baseUomId: 'pcs',
        statusIndex: BomStatus.active.index,
        notes: 'v1',
        lines: [
          BomLineModel(
            id: '66666666-6666-6666-6666-666666666666',
            itemId: childId,
            quantityUnits: 2000000000,
            uomId: 'pcs',
            level: 1,
            scrapUnits: 50000000,
            phase: 'cut',
            position: 1,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
    );
    remote.rows[SupabaseTables.billsOfMaterials] = [
      {
        'id': '77777777-7777-7777-7777-777777777777',
        'code': 'BOM-REMOTE-1',
        'parent_item_id': parentId,
        'parent_catalog_id': '',
        'version': '2',
        'base_quantity_units': 1000000000,
        'base_uom_id': 'pcs',
        'order_quantity_units': null,
        'order_uom_id': null,
        'status': 'draft',
        'notes': '',
        'lines': [
          {
            'id': '88888888-8888-8888-8888-888888888888',
            'item_id': childId,
            'quantity_units': 3000000000,
            'uom_id': 'pcs',
            'level': 1,
            'scrap_units': 0,
            'phase': 'sew',
            'position': 1,
          },
        ],
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    ];

    await sync.sync();

    final pushed = remote.upserts.singleWhere((row) => row['id'] == bomId);
    expect(pushed['table'], SupabaseTables.billsOfMaterials);
    expect(pushed['status'], 'active');
    expect(pushed['lines'], isA<List>());
    expect((pushed['lines'] as List).single['phase'], 'cut');
    final pulled = boms.getById('77777777-7777-7777-7777-777777777777')!;
    expect(pulled.code, 'BOM-REMOTE-1');
    expect(pulled.lines.single.phase, 'sew');
    expect(pulled.statusIndex, BomStatus.draft.index);
  });

  test('keeps a newer local inventory item over an older server row', () async {
    final older = DateTime.utc(2026, 10, 30, 8);
    final newer = DateTime.utc(2026, 10, 30, 10);
    await units.put(
      UnitOfMeasureModel(
        id: 'pcs',
        code: 'PCS',
        nameId: 'Pcs',
        nameEn: 'Pieces',
        dimensionIndex: MeasureDimension.count.index,
        factorUnits: 1000000000,
        systemDefined: true,
        createdAt: older,
        updatedAt: older,
      ),
    );
    await items.put(
      InventoryItemModel(
        id: '11111111-1111-1111-1111-111111111111',
        code: 'KULIT',
        name: 'Kulit lokal',
        kindIndex: ItemKind.raw.index,
        sectorIndex: ManufacturingSector.garment.index,
        baseUomId: 'pcs',
        description: '',
        active: true,
        stockUnits: 9000000000,
        createdAt: older,
        updatedAt: newer,
      ),
    );
    remote.rows[SupabaseTables.inventoryItems] = [
      {
        'id': '11111111-1111-1111-1111-111111111111',
        'code': 'KULIT',
        'name': 'Kulit remote',
        'kind': 'raw',
        'category': 'material',
        'sector': 'general',
        'base_uom_id': 'pcs',
        'description': '',
        'active': true,
        'stock_units': 1000000000,
        'created_at': older.toIso8601String(),
        'updated_at': older.toIso8601String(),
      },
    ];

    await sync.replaceLocalWithRemote();

    expect(
      items.getById('11111111-1111-1111-1111-111111111111')!.name,
      'Kulit lokal',
    );
    expect(
      items.getById('11111111-1111-1111-1111-111111111111')!.stockUnits,
      9000000000,
    );
  });

  test('pulls a warehouse receipt into hive', () async {
    if (!Hive.isBoxOpen(HiveBoxes.warehouseInbounds)) {
      await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);
    }
    final inbounds = WarehouseInboundLocalService();
    await inbounds.clear();
    final receiptSync = SupabaseCrudSync(
      remote: remote,
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      boxes: boxes,
      products: products,
      inbounds: inbounds,
      isReady: () => true,
      isOnline: () async => true,
      tenant: TenantContext(
        hasSession: () => true,
        resolveAccountId: () async => accountId,
      ),
    );
    final at = DateTime.utc(2026, 10, 12, 4);
    remote.rows[SupabaseTables.warehouseReceipts] = [
      {
        'id': '55555555-5555-4555-8555-555555555551',
        'production_box_id': '44444444-4444-4444-8444-444444444443',
        'expected_quantity': 18,
        'received_quantity': 16,
        'variance_reason': 'Short',
        'created_at': at.toIso8601String(),
        'updated_at': at.toIso8601String(),
      },
    ];

    await receiptSync.sync();

    final stored = inbounds.getById('55555555-5555-4555-8555-555555555551')!;
    expect(stored.receivedQuantity, 16);
    expect(stored.varianceReason, 'Short');
    expect(stored.syncStatus, SyncStatus.synced);
  });
}

WorkOrderModel _order() {
  final now = DateTime.utc(2026, 10, 12, 3);
  return WorkOrderModel(
    id: '11111111-1111-4111-8111-111111111111',
    woNumber: 'WO-1042',
    productName: 'Housing',
    barcode: '8901',
    targetQuantity: 54,
    status: WorkOrderStatus.open,
    createdAt: now,
    updatedAt: now,
  );
}

ProductionBoxModel _box({
  String id = '44444444-4444-4444-8444-444444444441',
  ProductionBoxStatus status = ProductionBoxStatus.inProduction,
  int counter = 0,
}) {
  final now = DateTime.utc(2026, 10, 12, 3);
  return ProductionBoxModel(
    id: id,
    boxNumber: id == '44444444-4444-4444-8444-444444444441' ? 'B-001' : 'B-002',
    uniqueCode: 'code-$id',
    qrData: 'code-$id',
    workOrderId: '11111111-1111-4111-8111-111111111111',
    packagingTypeId: '22222222-2222-4222-8222-222222222221',
    maxCapacity: 18,
    contentCounter: counter,
    currentStatus: status,
    createdAt: now,
    updatedAt: now,
  );
}

class _MemoryRemote implements RemoteTableApi {
  final rows = <String, List<Map<String, dynamic>>>{};
  final upserts = <Map<String, dynamic>>[];
  var failFetch = false;

  @override
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  }) async {
    if (failFetch) throw StateError('server unavailable');
    return [
      for (final row in rows[table] ?? const <Map<String, dynamic>>[])
        Map<String, dynamic>.from(row),
    ];
  }

  @override
  Future<Map<String, dynamic>?> upsert(
    String table,
    Map<String, dynamic> row,
  ) async {
    final stored = Map<String, dynamic>.from(row);
    stored['updated_at'] ??= DateTime.now().toUtc().toIso8601String();
    final saved = Map<String, dynamic>.from(stored)..['table'] = table;
    upserts.add(saved);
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
