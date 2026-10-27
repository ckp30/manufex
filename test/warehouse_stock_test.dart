import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';
import 'package:manufex/features/auth/domain/usecases/login.dart';
import 'package:manufex/features/auth/domain/usecases/logout.dart';
import 'package:manufex/features/auth/domain/usecases/restore_session.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_return_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_invoice_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_return_model.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late WorkOrderLocalService workOrders;
  late ProductionBoxLocalService boxes;
  late WarehouseInvoiceLocalService invoices;
  late WarehouseReceiptService receipts;
  late WarehouseStockService stock;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_stock');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);
    await Hive.openBox<WarehouseInvoiceModel>(HiveBoxes.warehouseInvoices);
    await Hive.openBox<WarehouseReturnModel>(HiveBoxes.warehouseReturns);
  });

  setUp(() async {
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds).clear();
    await Hive.box<WarehouseInvoiceModel>(HiveBoxes.warehouseInvoices).clear();
    await Hive.box<WarehouseReturnModel>(HiveBoxes.warehouseReturns).clear();
    final now = DateTime.utc(2026, 10, 12, 3);
    workOrders = WorkOrderLocalService();
    final packaging = PackagingTypeLocalService();
    boxes = ProductionBoxLocalService();
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-1',
        woNumber: 'WO-1042',
        productName: 'Housing',
        barcode: '8901',
        targetQuantity: 18,
        status: WorkOrderStatus.inProgress,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await packaging.put(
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
    receipts = WarehouseReceiptService(
      boxes: boxes,
      workOrders: workOrders,
      inbounds: WarehouseInboundLocalService(),
      clock: () => DateTime.utc(2026, 10, 12, 4),
    );
    invoices = WarehouseInvoiceLocalService();
    stock = WarehouseStockService(
      receipts: receipts,
      invoices: invoices,
      returns: WarehouseReturnLocalService(),
      clock: () => DateTime.utc(2026, 10, 12, 5),
    );
    await receipts.confirm(boxId: 'box-1');
  });

  tearDownAll(() async {
    try {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    } on FileSystemException {
      // Hive still holds the box files after the warehouse page test.
    }
  });

  test('invoice is created only when scanned boxes match the demand', () async {
    expect(stock.snapshot().onHand, 18);
    stock.beginOutbound(
      buyerName: 'Buyer A',
      productName: 'Housing',
      demand: 18,
    );
    expect(
      () => stock.addScannedBox('missing'),
      throwsA(isA<NotFoundException>()),
    );
    stock.addScannedBox('wo-1-B-001-1');
    expect(stock.session!.matches, isTrue);

    final invoice = await stock.createInvoice();
    expect(invoice.number, 'INV-0001');
    expect(invoice.quantity, 18);
    expect(stock.snapshot().onHand, 0);
    expect(stock.session, isNull);
  });

  test('a box larger than the remaining demand is refused', () async {
    stock.beginOutbound(
      buyerName: 'Buyer A',
      productName: 'Housing',
      demand: 10,
    );
    expect(
      () => stock.addScannedBox('wo-1-B-001-1'),
      throwsA(isA<CacheException>()),
    );
    expect(stock.snapshot().shipped, 0);
  });

  test(
    'search reads each box id and explains what is still in the warehouse',
    () async {
      final now = DateTime.utc(2026, 10, 12, 6);
      await boxes.put(
        ProductionBoxModel(
          id: 'box-2',
          boxNumber: 'B-002',
          uniqueCode: 'wo-1-B-002-2',
          qrData: 'wo-1-B-002-2',
          workOrderId: 'wo-1',
          packagingTypeId: 'pkg-1',
          maxCapacity: 18,
          contentCounter: 10,
          currentStatus: ProductionBoxStatus.inTransit,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await receipts.confirm(boxId: 'box-2');

      final both = stock.explain('housing');
      expect(both, hasLength(1));
      expect(both.single.productName, 'Housing');
      expect(both.single.quantity, 28);
      expect(both.single.boxCount, 2);
      expect(both.single.boxes.map((box) => box.code), ['B-001', 'B-002']);
      expect(both.single.boxes.map((box) => box.quantity), [18, 10]);
      expect(
        stock.readBox(boxId: 'box-2', productName: 'Housing')?.quantity,
        10,
      );

      await invoices.put(
        WarehouseInvoiceModel(
          id: 'inv-ship',
          number: 'INV-0099',
          buyerName: 'Buyer A',
          productName: 'Housing',
          quantity: 18,
          boxIds: 'box-1',
          createdAt: now,
        ),
      );
      final left = stock.explain('Housing', boxIds: const ['box-1', 'box-2']);
      expect(left.single.quantity, 10);
      expect(left.single.boxes.single.boxId, 'box-2');
      expect(stock.readBox(boxId: 'box-1', productName: 'Housing'), isNull);
    },
  );

  test('search splits a mix box into the products inside it', () async {
    final now = DateTime.utc(2026, 10, 12, 6);
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-37',
        woNumber: 'WO-37',
        productName: 'Dissa Brown - 37',
        barcode: '37',
        targetQuantity: 7,
        status: WorkOrderStatus.inProgress,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-38',
        woNumber: 'WO-38',
        productName: 'Dissa Brown - 38',
        barcode: '38',
        targetQuantity: 5,
        status: WorkOrderStatus.inProgress,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await boxes.put(
      ProductionBoxModel(
        id: 'mix-1',
        boxNumber: 'B-009',
        uniqueCode: 'mix-1',
        qrData: 'mix-1',
        workOrderId: 'wo-37',
        packagingTypeId: 'pkg-1',
        maxCapacity: 12,
        contentCounter: 12,
        currentStatus: ProductionBoxStatus.inTransit,
        createdAt: now,
        updatedAt: now,
        mixLines: MixLines.encode(const {'wo-37': 7, 'wo-38': 5}),
      ),
    );
    await receipts.confirm(boxId: 'mix-1');

    final found = stock.explain('dissa');
    expect(found.map((item) => item.productName), [
      'Dissa Brown - 37',
      'Dissa Brown - 38',
    ]);
    expect(found[0].quantity, 7);
    expect(found[0].boxCount, 1);
    expect(found[0].boxes.single.code, 'B-009');
    expect(found[1].quantity, 5);
    expect(found[1].boxes.single.boxId, 'mix-1');
    expect(stock.explain('Housing').single.boxCount, 1);
  });

  test('a buyer return increases production stock', () async {
    await stock.recordReturn(
      buyerName: 'Buyer A',
      productName: 'Housing',
      quantity: 2,
    );
    final snapshot = stock.snapshot();
    expect(snapshot.returned, 2);
    expect(snapshot.onHand, 20);
  });

  testWidgets('warehouse home shows stock, inbound match, and a buyer return', (
    tester,
  ) async {
    await sl.reset();
    sl.registerSingleton<WarehouseReceiptService>(receipts);
    sl.registerSingleton<WarehouseStockService>(stock);
    sl.registerSingleton(WarehouseInboundLocalService());
    sl.registerSingleton(WarehouseInvoiceLocalService());
    sl.registerSingleton(WarehouseReturnLocalService());
    addTearDown(sl.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => AuthBloc(
            login: Login(_UnusedAuth()),
            logout: Logout(_UnusedAuth()),
            restoreSession: RestoreSession(_UnusedAuth()),
          ),
          child: const WarehousePage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Stok produksi'), findsOneWidget);
    expect(find.text('18 pcs'), findsOneWidget);
    expect(find.text('Cari barang'), findsOneWidget);
    expect(find.text('Isi box 18 / target 18'), findsOneWidget);
    expect(find.text('Sesuai'), findsOneWidget);
    expect(find.text('Scan box inbound'), findsOneWidget);
    expect(find.text('Outbound'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pump();
    await tester.tap(find.text('Pengembalian buyer'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Jumlah'), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Buyer A');
    await tester.enterText(fields.at(1), 'Housing');
    await tester.enterText(fields.at(2), '2');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('20 pcs'), findsOneWidget);
    expect(find.text('Diterima 18 · Terkirim 0 · Kembali 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _UnusedAuth implements AuthRepository {
  @override
  ResultFuture<User> login({
    required String username,
    required String password,
  }) async {
    return const Left(AuthFailure('unused'));
  }

  @override
  Future<Either<Failure, Unit>> logout() async => const Right(unit);

  @override
  ResultFuture<User?> restoreSession() async => const Right(null);
}
