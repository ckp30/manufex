import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_work_order_panel.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

void _log(String message) {
  stderr.writeln('WOTEST $message');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_admin_wo');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<CatalogProductModel>(HiveBoxes.catalogProducts);
  });

  setUp(() async {
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<CatalogProductModel>(HiveBoxes.catalogProducts).clear();
    await sl.reset();
    sl.registerSingleton<WorkOrderAdminService>(
      WorkOrderAdminService(
        WorkOrderLocalService(),
        boxes: ProductionBoxLocalService(),
      ),
    );
    sl.registerSingleton<CatalogService>(
      CatalogService(CatalogProductLocalService()),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  testWidgets('create dialog stays on screen while the keyboard is open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SingleChildScrollView(child: AdminWorkOrderPanel()),
        ),
      ),
    );
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(find.text('Buat work order'), findsOneWidget);
    expect(find.text('Jumlah target'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Jumlah target'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reload tick shows work orders written after the first paint', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(0));
    await tester.pump();
    expect(find.text('Belum ada work order.'), findsOneWidget);

    await tester.runAsync(_putOrder);
    await tester.pumpWidget(_panel(1));
    await tester.pump();

    expect(find.text('WO-1 · Dus Karton'), findsOneWidget);
  });

  testWidgets('tap edits a work order and long press deletes it', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await _putOrder();
      await _putProduct(name: 'Dus Baru', barcode: '123');
    });
    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _log('tap edit');

    await tester.tap(find.text('WO-1 · Dus Karton'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _log('dialog');
    expect(find.text('Perbarui work order'), findsOneWidget);
    _log('enter');
    await tester.enterText(find.byType(TextField).at(1), 'Dus Baru');
    _log('save');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Perbarui'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('WO-1 · Dus Baru'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Hapus work order'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Hapus WO-1 · Dus Baru?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Belum ada work order.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).flush();
      await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).flush();
    });
  });

  testWidgets('create stores the catalog barcode for the product name', (
    tester,
  ) async {
    await tester.runAsync(
      () => _putProduct(name: 'Dus Karton', barcode: '8901'),
    );
    await tester.pumpWidget(_app());
    await tester.pump();

    await tester.tap(find.text('Tambah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Barcode'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), 'WO-9');
    await tester.enterText(find.byType(TextField).at(1), 'Dus');
    await tester.pump();
    expect(find.text('Dus Karton'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'Dus Karton');
    await tester.pump();
    expect(find.text('Barcode 8901'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(2), '12');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Buat'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final saved = Hive.box<WorkOrderModel>(HiveBoxes.workOrders).values.single;
    expect(saved.productName, 'Dus Karton');
    expect(saved.barcode, '8901');
    expect(find.text('WO-9 · Dus Karton'), findsOneWidget);
  });

  test(
    'update keeps the same barcode and delete refuses existing boxes',
    () async {
      await _putOrder();
      await _putOrder(
        id: 'wo-2',
        number: 'WO-2',
        barcode: '456',
        product: 'Lain',
      );
      final orders = sl<WorkOrderAdminService>();

      final updated = await orders.update(
        id: 'wo-1',
        woNumber: 'WO-1',
        productName: 'Dus Baru',
        barcode: '123',
        targetQuantity: 30,
      );
      expect(updated.productName, 'Dus Baru');
      expect(updated.targetQuantity, 30);

      await expectLater(
        orders.update(
          id: 'wo-2',
          woNumber: 'WO-9',
          productName: 'Lain',
          barcode: '123',
          targetQuantity: 4,
        ),
        throwsA(
          isA<CacheException>().having(
            (error) => error.message,
            'message',
            'That barcode is already used.',
          ),
        ),
      );

      final now = DateTime(2026, 10, 14);
      await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).put(
        'box-1',
        ProductionBoxModel(
          id: 'box-1',
          boxNumber: 'B-001',
          uniqueCode: 'box-1',
          qrData: 'box-1',
          workOrderId: 'wo-1',
          packagingTypeId: 'pkg-1',
          maxCapacity: 20,
          contentCounter: 2,
          currentStatus: ProductionBoxStatus.inProduction,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await expectLater(orders.delete('wo-1'), throwsA(isA<CacheException>()));
      expect(orders.list(), hasLength(2));

      await orders.delete('wo-2');
      expect(orders.list().single.id, 'wo-1');
    },
  );

  test('an open box at zero is deleted with the work order', () async {
    await _putOrder();
    final now = DateTime(2026, 10, 14);
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).put(
      'box-empty',
      ProductionBoxModel(
        id: 'box-empty',
        boxNumber: 'B-001',
        uniqueCode: 'box-empty',
        qrData: 'box-empty',
        workOrderId: 'wo-1',
        packagingTypeId: 'pkg-1',
        maxCapacity: 12,
        contentCounter: 0,
        currentStatus: ProductionBoxStatus.inProduction,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await sl<WorkOrderAdminService>().delete('wo-1');

    expect(sl<WorkOrderAdminService>().list(), isEmpty);
    expect(
      Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).isEmpty,
      isTrue,
    );
  });

  test('a shortage is the target minus units already scanned', () async {
    await _putOrder();
    await _putOrder(
      id: 'wo-2',
      number: 'WO-2',
      product: 'Lain',
      barcode: '456',
    );
    final now = DateTime(2026, 10, 14);
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).put(
      'box-1',
      ProductionBoxModel(
        id: 'box-1',
        boxNumber: 'B-001',
        uniqueCode: 'box-1',
        qrData: 'box-1',
        workOrderId: 'wo-1',
        packagingTypeId: 'pkg-1',
        maxCapacity: 20,
        contentCounter: 7,
        currentStatus: ProductionBoxStatus.inProduction,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).put(
      'box-2',
      ProductionBoxModel(
        id: 'box-2',
        boxNumber: 'B-002',
        uniqueCode: 'box-2',
        qrData: 'box-2',
        workOrderId: 'wo-1',
        packagingTypeId: 'pkg-1',
        maxCapacity: 20,
        contentCounter: 5,
        currentStatus: ProductionBoxStatus.inTransit,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).put(
      'box-3',
      ProductionBoxModel(
        id: 'box-3',
        boxNumber: 'B-001',
        uniqueCode: 'box-3',
        qrData: 'box-3',
        workOrderId: 'wo-2',
        packagingTypeId: 'pkg-1',
        maxCapacity: 20,
        contentCounter: 20,
        currentStatus: ProductionBoxStatus.completed,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final rows = sl<WorkOrderAdminService>().shortages();
    expect(rows, hasLength(1));
    expect(rows.single.name, 'Dus Karton');
    expect(rows.single.workOrderNumber, 'WO-1');
    expect(rows.single.target, 20);
    expect(rows.single.completed, 12);
    expect(rows.single.shortage, 8);
  });
}

Widget _app() => _panel(0);

Widget _panel(int reloadTick) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: AdminWorkOrderPanel(reloadTick: reloadTick),
      ),
    ),
  );
}

Future<void> _putProduct({
  String id = 'prd-1',
  String name = 'Dus Karton',
  String barcode = '123',
}) {
  final now = DateTime(2026, 10, 14);
  return Hive.box<CatalogProductModel>(HiveBoxes.catalogProducts).put(
    id,
    CatalogProductModel(
      id: id,
      name: name,
      barcode: barcode,
      isRegistered: true,
      createdAt: now,
      updatedAt: now,
    ),
  );
}

Future<void> _putOrder({
  String id = 'wo-1',
  String number = 'WO-1',
  String product = 'Dus Karton',
  String barcode = '123',
}) {
  final now = DateTime(2026, 10, 14);
  return Hive.box<WorkOrderModel>(HiveBoxes.workOrders).put(
    id,
    WorkOrderModel(
      id: id,
      woNumber: number,
      productName: product,
      barcode: barcode,
      targetQuantity: 20,
      status: WorkOrderStatus.open,
      createdAt: now,
      updatedAt: now,
    ),
  );
}
