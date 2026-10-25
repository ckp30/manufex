import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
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
import 'package:manufex/features/production/data/services/production_floor_seed.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/pages/production_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opening work-order totals ignore a later scan snapshot', () {
    const opening = WorkOrderScanTotal(
      workOrderId: 'wo-1042',
      woNumber: 'WO-1042',
      productName: 'Aluminum Housing',
      scannedQuantity: 30,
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
          ),
        ],
      ),
    );

    expect(next.producedQuantity, 31);
    expect(next.orderTotals.single.scannedQuantity, 30);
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
      await ProductionFloorSeed(
        workOrders: workOrders,
        packagingTypes: packagingTypes,
        boxes: boxes,
        remote: _FloorRemote(),
        isReady: () => true,
      ).applyIfEmpty();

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
    expect(find.text('30 pcs'), findsOneWidget);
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

class _FloorRemote implements RemoteTableApi {
  @override
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  }) async {
    const updatedAt = '2026-10-11T08:00:00.000Z';
    return switch (table) {
      SupabaseTables.packagingTypes => [
        {
          'id': 'pkg-carton',
          'name': 'Carton 18',
          'max_capacity': 18,
          'updated_at': updatedAt,
        },
      ],
      SupabaseTables.workOrders => [
        {
          'id': 'wo-1042',
          'wo_code': 'WO-1042',
          'product_name': 'Aluminum Housing',
          'is_active': true,
          'target_quantity': 54,
          'barcode': '8901234567890',
          'updated_at': updatedAt,
        },
      ],
      SupabaseTables.productionBoxes => [
        {
          'id': 'box-1042-001',
          'unique_code': 'wo-1042-B-001',
          'work_order_code': 'WO-1042',
          'packaging_name': 'Carton 18',
          'max_capacity': 18,
          'current_counter': 18,
          'box_number': 1,
          'status': 'In-Transit',
          'updated_at': updatedAt,
        },
        {
          'id': 'box-1042-002',
          'unique_code': 'OPEN-box-1042-002',
          'work_order_code': 'WO-1042',
          'packaging_name': 'Carton 18',
          'max_capacity': 18,
          'current_counter': 12,
          'box_number': 2,
          'status': 'In-Transit',
          'updated_at': '2026-10-11T08:41:00.000Z',
        },
      ],
      _ => const <Map<String, dynamic>>[],
    };
  }

  @override
  Future<void> upsert(String table, Map<String, dynamic> row) async {}

  @override
  Future<void> deleteById(String table, String id) async {}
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
