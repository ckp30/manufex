import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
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
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/pages/production_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('work-order totals update live from a later scan snapshot', () {
    const opening = WorkOrderScanTotal(
      workOrderId: 'wo-1042',
      woNumber: 'WO-1042',
      productName: 'Aluminum Housing',
      scannedQuantity: 30,
      targetQuantity: 100,
    );
    const view = ProductionView(
      workOrders: [],
      packagingTypes: [],
      producedQuantity: 30,
      orderTotals: [opening],
    );
    final next = view.withSnapshot(
      const FloorSnapshot(
        workOrders: [],
        packagingTypes: [],
        producedQuantity: 31,
        orderTotals: [
          WorkOrderScanTotal(
            workOrderId: 'wo-1042',
            woNumber: 'WO-1042',
            productName: 'Aluminum Housing',
            scannedQuantity: 31,
            targetQuantity: 100,
          ),
        ],
      ),
    );

    expect(next.producedQuantity, 31);
    expect(next.orderTotals.single.scannedQuantity, 31);
    expect(next.orderTotals.single.targetQuantity, 100);
  });

  testWidgets('dashboard shows batch progress and the open box', (
    tester,
  ) async {
    late Directory directory;
    late ProductionBloc bloc;

    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('manufex_dashboard');
      Hive.init(directory.path);
      registerHiveAdapters();
      await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
      await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
      await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);

      final workOrders = WorkOrderLocalService();
      final packagingTypes = PackagingTypeLocalService();
      final boxes = ProductionBoxLocalService();
      final now = DateTime(2026, 1, 2, 8);

      await packagingTypes.put(
        PackagingTypeModel(
          id: 'pkg-12',
          code: 'P12',
          name: '12 pcs',
          maxCapacity: 12,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await packagingTypes.put(
        PackagingTypeModel(
          id: 'pkg-18',
          code: 'P18',
          name: '18 pcs',
          maxCapacity: 18,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await packagingTypes.put(
        PackagingTypeModel(
          id: 'pkg-20',
          code: 'P20',
          name: '20 pcs',
          maxCapacity: 20,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await workOrders.put(
        WorkOrderModel(
          id: 'wo-1042',
          woNumber: 'WO-1042',
          productName: 'Aluminum Housing',
          barcode: 'WO-1042',
          targetQuantity: 54,
          packagingTypeId: 'pkg-18',
          status: WorkOrderStatus.inProgress,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await boxes.put(
        ProductionBoxModel(
          id: 'box-1',
          boxNumber: 'B-001',
          uniqueCode: 'BOX-WO-1042-001',
          qrData: 'BOX-WO-1042-001',
          workOrderId: 'wo-1042',
          packagingTypeId: 'pkg-18',
          maxCapacity: 18,
          contentCounter: 18,
          currentStatus: ProductionBoxStatus.inTransit,
          createdAt: now,
          updatedAt: now,
          inTransitAt: now,
        ),
      );
      await boxes.put(
        ProductionBoxModel(
          id: 'box-2',
          boxNumber: 'B-002',
          uniqueCode: 'BOX-WO-1042-002',
          qrData: 'BOX-WO-1042-002',
          workOrderId: 'wo-1042',
          packagingTypeId: 'pkg-18',
          maxCapacity: 18,
          contentCounter: 12,
          currentStatus: ProductionBoxStatus.inProduction,
          createdAt: now,
          updatedAt: now,
        ),
      );

      bloc = ProductionBloc(
        floor: ProductionFloorService(
          workOrders: workOrders,
          packagingTypes: packagingTypes,
          boxes: boxes,
        ),
        printer: _SilentPrinter(),
      );
      bloc.add(const ProductionStarted());
      await bloc.stream.firstWhere((state) => state is ProductionReady);
    });

    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bloc),
            BlocProvider(
              create: (_) => AuthBloc(
                login: Login(_UnusedAuth()),
                logout: Logout(_UnusedAuth()),
                restoreSession: RestoreSession(_UnusedAuth()),
              ),
            ),
          ],
          child: const ProductionPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Aluminum Housing'), findsWidgets);
    expect(find.text('B-002'), findsWidgets);
    expect(find.text('12/18'), findsWidgets);
    expect(find.text('30 / 54'), findsOneWidget);
    expect(find.text('Batch harian'), findsOneWidget);
    expect(find.text('54 pcs'), findsOneWidget);
    expect(find.text('1 work order · 30 diproduksi'), findsOneWidget);
    expect(find.textContaining('Terdeteksi otomatis'), findsOneWidget);
    expect(find.text('Hitung barang jadi'), findsOneWidget);
    expect(find.text('Total per work order'), findsOneWidget);
    expect(find.text('30 / 54 pcs'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Total per work order')).dy,
      lessThan(tester.getTopLeft(find.text('Riwayat isi box')).dy),
    );
    expect(find.text('Print label'), findsNothing);

    await tester.tap(find.widgetWithText(InputDecorator, '18 pcs'));
    await tester.pump();
    expect(find.widgetWithText(ListTile, '12 pcs'), findsOneWidget);
    expect(find.widgetWithText(ListTile, '20 pcs'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Box campuran'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Kustom'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, '12 pcs'));
    await tester.pump();
    await tester.runAsync(() async {
      await bloc.stream.firstWhere((state) {
        return state.view?.packaging?.maxCapacity == 12;
      });
    });
    await tester.pump();
    expect(find.text('Kustom'), findsNothing);
    expect(find.widgetWithText(InputDecorator, '12 pcs'), findsOneWidget);

    await tester.tap(find.widgetWithText(InputDecorator, '12 pcs'));
    await tester.pump();
    await tester.tap(find.text('Kustom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '24');
    await tester.tap(find.text('Pakai'));
    await tester.pump();
    await tester.runAsync(() async {
      await bloc.stream.firstWhere((state) {
        return state.view?.packaging?.maxCapacity == 24;
      });
    });
    await tester.pump();
    expect(find.widgetWithText(InputDecorator, '24 pcs'), findsOneWidget);

    await tester.tap(find.widgetWithText(InputDecorator, '24 pcs'));
    await tester.pump();
    await tester.tap(find.text('Box campuran'));
    await tester.pump();
    await tester.runAsync(() async {
      await bloc.stream.firstWhere((state) {
        return state.view?.packaging?.name == 'Campuran';
      });
    });
    await tester.pump();
    expect(find.widgetWithText(InputDecorator, 'Box campuran'), findsOneWidget);

    await tester.tap(find.widgetWithText(InputDecorator, 'Box campuran'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ListTile, '20 pcs'));
    await tester.pump();
    await tester.runAsync(() async {
      await bloc.stream.firstWhere((state) {
        return state.view?.packaging?.maxCapacity == 20 &&
            state.view?.packaging?.name != 'Campuran';
      });
    });
    await tester.pump();
    expect(find.widgetWithText(InputDecorator, '20 pcs'), findsOneWidget);
    expect(find.text('Box campuran'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await bloc.close();
      await Hive.close();
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
  });
}

class _SilentPrinter implements BoxLabelPrinter {
  @override
  bool get isConnected => false;

  @override
  String? get connectedName => null;

  @override
  Future<bool> ensureConnected({bool promptToEnable = false}) async => false;

  @override
  Future<NearbyPrinterScan> nearbyPrinters({bool promptToEnable = false}) {
    return Future.value(const NearbyPrinterScan(devices: []));
  }

  @override
  Future<bool> connectDevice(NearbyPrinter device) async => false;

  @override
  Future<void> disconnectDevice() async {}

  @override
  Future<NearbyPrinter?> authorizePrinter() async => null;

  @override
  Future<void> printLabel(ProductionLabel label) async {}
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
