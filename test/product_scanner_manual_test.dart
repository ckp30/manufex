import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/pages/product_scanner_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late ProductionBloc bloc;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_scanner');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
  });

  setUp(() async {
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    final now = DateTime.utc(2026, 10, 12, 3);
    final packaging = PackagingTypeLocalService();
    final workOrders = WorkOrderLocalService();
    await packaging.put(
      PackagingTypeModel(
        id: 'pkg-1',
        code: 'CTN',
        name: 'Carton',
        maxCapacity: 18,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-1',
        woNumber: 'WO-1042',
        productName: 'Housing',
        barcode: '8901234567890',
        targetQuantity: 54,
        packagingTypeId: 'pkg-1',
        status: WorkOrderStatus.open,
        createdAt: now,
        updatedAt: now,
      ),
    );
    bloc = ProductionBloc(
      floor: ProductionFloorService(
        workOrders: workOrders,
        packagingTypes: packaging,
        boxes: ProductionBoxLocalService(),
      ),
      printer: _SilentPrinter(),
    );
    bloc.add(const ProductionStarted());
    await bloc.stream.firstWhere((state) => state is ProductionReady);
  });

  tearDown(() async {
    await bloc.close();
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  testWidgets('manual entry counts one unit for the work order barcode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const ProductScannerPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);

    await tester.tap(find.text('Cari'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Cari barcode'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hous');
    await tester.pump();
    await tester.tap(find.text('Housing'));
    await tester.runAsync(() async {
      await bloc.stream.firstWhere(
        (state) => (state.view?.producedQuantity ?? 0) >= 1,
      );
    });
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 2600));

    expect(bloc.state.view?.producedQuantity, 1);
    expect(bloc.state.view?.activeBox?.contentCounter, 1);
  });

  testWidgets('cancel leaves the open box unchanged', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const ProductScannerPage(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Cari'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Batal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2200));

    expect(bloc.state.view?.producedQuantity, 0);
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
