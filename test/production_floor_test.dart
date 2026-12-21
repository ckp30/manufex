import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';
import 'package:manufex/features/production/domain/production_messages.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late WorkOrderLocalService workOrders;
  late PackagingTypeLocalService packagingTypes;
  late ProductionBoxLocalService boxes;
  late ProductionFloorService floor;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_floor');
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
    workOrders = WorkOrderLocalService();
    packagingTypes = PackagingTypeLocalService();
    boxes = ProductionBoxLocalService();
    floor = ProductionFloorService(
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      boxes: boxes,
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  test('daily batch totals work orders still on the line', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final now = DateTime.utc(2026, 10, 10);
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-old',
        woNumber: 'WO-OLD',
        productName: 'Closed',
        barcode: '111',
        targetQuantity: 9,
        status: WorkOrderStatus.closed,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final snapshot = await floor.load(workOrderId: 'wo-1');
    expect(snapshot.dailyOrderCount, 1);
    expect(snapshot.dailyTargetQuantity, 4);
    expect(snapshot.dailyProducedQuantity, 0);
  });

  test('seals a full box and opens the next one', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final opened = await floor.load();
    expect(opened.activeBox?.contentCounter, 0);
    expect(opened.activeBox?.maxCapacity, 2);
    expect(opened.activeBox?.boxNumber, 'B-001');

    final partial = await floor.incrementProduct(
      workOrderId: 'wo-1',
      packagingTypeId: 'pkg-1',
    );
    expect(partial.sealedLabel, isNull);
    expect(partial.snapshot.activeBox?.contentCounter, 1);

    final sealed = await floor.incrementProduct(
      workOrderId: 'wo-1',
      packagingTypeId: 'pkg-1',
    );
    expect(sealed.sealedLabel?.quantity, 2);
    expect(sealed.sealedLabel?.boxNumber, 'B-001');
    expect(sealed.sealedLabel?.qrData, startsWith('wo-1-B-001-'));
    final stored = boxes.getById(sealed.sealedLabel!.boxId);
    expect(stored?.currentStatus, ProductionBoxStatus.inTransit);
    expect(stored?.qrData, sealed.sealedLabel?.qrData);
    expect(sealed.snapshot.activeBox?.boxNumber, 'B-002');
    expect(sealed.snapshot.activeBox?.contentCounter, 0);
    expect(sealed.snapshot.producedQuantity, 2);
    expect(sealed.snapshot.workOrder?.status, WorkOrderStatus.inProgress);
  });

  test('stops opening boxes once the work order target is met', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    await floor.load();
    await floor.incrementProduct(workOrderId: 'wo-1', packagingTypeId: 'pkg-1');
    await floor.incrementProduct(workOrderId: 'wo-1', packagingTypeId: 'pkg-1');
    await floor.incrementProduct(workOrderId: 'wo-1', packagingTypeId: 'pkg-1');
    final done = await floor.incrementProduct(
      workOrderId: 'wo-1',
      packagingTypeId: 'pkg-1',
    );

    expect(done.sealedLabel?.boxNumber, 'B-002');
    expect(done.snapshot.producedQuantity, 4);
    expect(done.snapshot.workOrder?.status, WorkOrderStatus.closed);
    expect(done.snapshot.activeBox, isNull);
    expect(done.snapshot.history, hasLength(2));
  });

  test('refuses completeWorkOrder before the target is met', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    await floor.load();
    await floor.startWorkOrder('wo-1');
    await floor.incrementProduct(workOrderId: 'wo-1', packagingTypeId: 'pkg-1');

    await expectLater(
      floor.completeWorkOrder('wo-1'),
      throwsA(
        isA<CacheException>().having(
          (error) => error.message,
          'message',
          contains('belum memenuhi target'),
        ),
      ),
    );
    expect(workOrders.getById('wo-1')?.status, WorkOrderStatus.inProgress);
  });

  test('bloc emits a full-box state for automatic printing', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final printer = _FakePrinter();
    final bloc = ProductionBloc(floor: floor, printer: printer);
    final states = <ProductionState>[];
    final subscription = bloc.stream.listen(states.add);

    bloc.add(const ProductionStarted());
    await bloc.stream.firstWhere((state) => state is ProductionReady);
    bloc.add(const ProductionPrinterSyncRequested());
    await bloc.stream.firstWhere(
      (state) => state is ProductionReady && state.view.printerConnected,
    );
    bloc.add(const IncrementProduct());
    final counting = await bloc.stream.firstWhere(
      (state) =>
          state is ProductionReady &&
          state.view.progressLabel.contains('1 / 2'),
    );
    expect(
      (counting as ProductionReady).view.progressLabel,
      'Box #1: 1 / 2 Pcs',
    );
    await Future<void>.delayed(const Duration(milliseconds: 1900));
    bloc.add(const IncrementProduct());
    final full = await bloc.stream.firstWhere(
      (state) => state is ProductionBoxFull,
    );

    expect((full as ProductionBoxFull).label.quantity, 2);
    expect(full.label.qrData, startsWith('wo-1-B-001-'));
    expect(full.view.activeBox?.boxNumber, 'B-002');
    expect(full.view.progressLabel, 'Box #2: 0 / 2 Pcs');
    expect(printer.printed, isEmpty);

    await subscription.cancel();
    await bloc.close();
  });

  test('scan counts only when the barcode matches the work order', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final bloc = ProductionBloc(floor: floor, printer: _FakePrinter());
    addTearDown(bloc.close);

    bloc.add(const ProductionStarted());
    await bloc.stream.firstWhere((state) => state is ProductionReady);
    bloc.add(const ProductionBarcodeScanned('000'));
    final rejected = await bloc.stream.firstWhere(
      (state) => state.view?.banner == ProductionMessages.barcodeMismatch,
    );
    expect(rejected.view?.activeBox?.contentCounter, 0);

    await Future<void>.delayed(const Duration(milliseconds: 1900));
    bloc.add(const ProductionBarcodeScanned('8901234567890'));
    final counted = await bloc.stream.firstWhere(
      (state) =>
          state is ProductionReady &&
          state.view.progressLabel.contains('1 / 2'),
    );
    expect(
      (counted as ProductionReady).view.progressLabel,
      'Box #1: 1 / 2 Pcs',
    );
  });

  test('scan follows the work order that owns the barcode', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final now = DateTime.utc(2026, 10, 11);
    await workOrders.put(
      WorkOrderModel(
        id: 'wo-2',
        woNumber: 'WO-2',
        productName: 'Bracket',
        barcode: '222',
        targetQuantity: 4,
        packagingTypeId: 'pkg-1',
        status: WorkOrderStatus.open,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final bloc = ProductionBloc(floor: floor, printer: _FakePrinter());
    addTearDown(bloc.close);

    bloc.add(const ProductionStarted());
    final ready = await bloc.stream.firstWhere(
      (state) => state is ProductionReady,
    );
    expect(ready.view?.workOrder?.id, 'wo-1');

    bloc.add(const ProductionBarcodeScanned('222'));
    final switched = await bloc.stream.firstWhere(
      (state) =>
          state is ProductionReady &&
          state.view.workOrder?.id == 'wo-2' &&
          state.view.progressLabel.contains('1 / 2'),
    );
    expect(
      (switched as ProductionReady).view.workOrder?.productName,
      'Bracket',
    );
    expect(boxes.findByWorkOrder('wo-1').single.contentCounter, 0);
    expect(boxes.findByWorkOrder('wo-2').single.contentCounter, 1);

    await Future<void>.delayed(const Duration(milliseconds: 1900));
    bloc.add(const ProductionBarcodeScanned('8901234567890'));
    final returned = await bloc.stream.firstWhere(
      (state) =>
          state is ProductionReady &&
          state.view.workOrder?.id == 'wo-1' &&
          state.view.progressLabel.contains('1 / 2'),
    );
    expect((returned as ProductionReady).view.producedQuantity, 1);
    expect(boxes.findByWorkOrder('wo-1').single.contentCounter, 1);
    expect(boxes.findByWorkOrder('wo-2').single.contentCounter, 1);
  });

  test('admin work orders show up for the operator list', () async {
    final admin = WorkOrderAdminService(workOrders);
    await admin.create(
      woNumber: 'WO-9',
      productName: 'Bracket',
      barcode: '111',
      targetQuantity: 10,
    );
    final snapshot = await floor.load();
    expect(snapshot.workOrders.single.woNumber, 'WO-9');
    expect(snapshot.workOrders.single.barcode, '111');
  });

  test(
    'pack size selection reuses a capacity and creates a missing one',
    () async {
      await _insertOrder(workOrders, packagingTypes, capacity: 18, target: 54);
      final reused = await floor.useCapacity(
        maxCapacity: 18,
        workOrderId: 'wo-1',
      );
      expect(reused.packaging?.id, 'pkg-1');
      expect(reused.activeBox?.maxCapacity, 18);

      final created = await floor.useCapacity(
        maxCapacity: 12,
        workOrderId: 'wo-1',
      );
      expect(created.packaging?.name, '12 pcs');
      expect(created.packaging?.maxCapacity, 12);
      expect(created.activeBox?.maxCapacity, 12);
    },
  );

  test('packaging names can be saved and unused ones deleted', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 2, target: 4);
    final added = await floor.addPackaging(
      name: ' Crate ',
      maxCapacity: 12,
      workOrderId: 'wo-1',
    );
    expect(added.packaging?.name, 'Crate');
    expect(added.packagingTypes.map((type) => type.name), contains('Crate'));

    final removed = await floor.deletePackaging(
      packagingTypeId: 'pkg-1',
      workOrderId: 'wo-1',
    );
    expect(removed.packagingTypes.map((type) => type.name), ['Crate']);

    final usedId = removed.packaging!.id;
    await expectLater(
      () => floor.deletePackaging(packagingTypeId: usedId, workOrderId: 'wo-1'),
      throwsA(isA<CacheException>()),
    );
  });

  test('label bytes include the QR payload and readable box fields', () async {
    final printer = BluetoothLabelPrinter();
    final bytes = await printer.buildLabelBytes(
      const ProductionLabel(
        boxId: 'box-1',
        qrData: 'MFX|WO-1042|B-001|MFX-WO-1042-B-001',
        woNumber: 'WO-1042',
        boxNumber: 'B-001',
        quantity: 18,
      ),
    );
    final payload = String.fromCharCodes(bytes);
    expect(payload, contains('WO-1042'));
    expect(payload, contains('B-001'));
    expect(payload, contains('Qty: 18'));
    expect(payload, contains('MFX|WO-1042|B-001|MFX-WO-1042-B-001'));
  });

  test('mix box combines leftovers of similar products under 12', () async {
    final now = DateTime.utc(2026, 10, 11);
    await workOrders.put(
      _order(
        id: 'wo-brown-37',
        number: 'DB37-001',
        name: 'Dissa Brown - 37',
        barcode: '111',
        target: 5,
        at: now,
      ),
    );
    await workOrders.put(
      _order(
        id: 'wo-brown-38',
        number: 'DB38-001',
        name: 'Dissa Brown - 38',
        barcode: '222',
        target: 4,
        at: now,
      ),
    );
    await workOrders.put(
      _order(
        id: 'wo-white',
        number: 'DW37-001',
        name: 'Dissa White Mix - 37',
        barcode: '333',
        target: 3,
        at: now,
      ),
    );

    final opened = await floor.useMixBox(workOrderId: 'wo-brown-37');
    final packagingId = opened.packaging!.id;
    expect(opened.packaging?.name, 'Campuran');
    expect(opened.packaging?.maxCapacity, 12);
    expect(opened.activeBox?.contentCounter, 0);

    for (var count = 0; count < 5; count++) {
      await floor.incrementProduct(
        workOrderId: 'wo-brown-37',
        packagingTypeId: packagingId,
      );
    }
    for (var count = 0; count < 4; count++) {
      await floor.incrementProduct(
        workOrderId: 'wo-brown-38',
        packagingTypeId: packagingId,
      );
    }

    final mixed = boxes.getAll().single;
    expect(mixed.contentCounter, 9);
    expect(mixed.currentStatus, ProductionBoxStatus.inProduction);
    final brown37 = await floor.load(
      workOrderId: 'wo-brown-37',
      packagingTypeId: packagingId,
    );
    expect(brown37.producedQuantity, 5);
    final brown38 = await floor.load(
      workOrderId: 'wo-brown-38',
      packagingTypeId: packagingId,
    );
    expect(brown38.producedQuantity, 4);
    expect(brown38.activeBox?.id, mixed.id);

    await expectLater(
      floor.incrementProduct(
        workOrderId: 'wo-white',
        packagingTypeId: packagingId,
      ),
      throwsA(
        isA<CapacityException>().having(
          (error) => error.message,
          'message',
          MixBox.differentProduct,
        ),
      ),
    );

    final closed = await floor.closeMixBox(workOrderId: 'wo-brown-38');
    expect(closed.sealedLabel?.woNumber, 'Campuran');
    expect(closed.sealedLabel?.quantity, 9);
    expect(
      closed.sealedLabel?.detail,
      contains('DB37-001 · Dissa Brown - 37 · 5'),
    );
    expect(
      closed.sealedLabel?.detail,
      contains('DB38-001 · Dissa Brown - 38 · 4'),
    );
    expect(
      boxes.getById(closed.sealedLabel!.boxId)?.currentStatus,
      ProductionBoxStatus.inTransit,
    );
  });

  test('an empty mix box can be replaced by another pack size', () async {
    await _insertOrder(workOrders, packagingTypes, capacity: 18, target: 8);
    final mixed = await floor.useMixBox(workOrderId: 'wo-1');
    expect(mixed.packaging?.name, 'Campuran');
    expect(mixed.activeBox?.contentCounter, 0);

    final carton = await floor.useCapacity(
      maxCapacity: 18,
      workOrderId: 'wo-1',
    );
    expect(carton.packaging?.name, 'Carton');
    expect(carton.activeBox?.maxCapacity, 18);
    expect(
      boxes.getAll().where((box) {
        return box.packagingTypeId == mixed.packaging!.id &&
            box.currentStatus == ProductionBoxStatus.inProduction;
      }),
      isEmpty,
    );
  });

  test('a full order of 12 or more cannot start in the mix box', () async {
    final now = DateTime.utc(2026, 10, 11);
    await workOrders.put(
      _order(
        id: 'wo-bulk',
        number: 'DB37-002',
        name: 'Dissa Brown - 37',
        barcode: '444',
        target: 20,
        at: now,
      ),
    );
    final opened = await floor.useMixBox(workOrderId: 'wo-bulk');
    expect(opened.activeBox, isNull);
    await expectLater(
      floor.incrementProduct(
        workOrderId: 'wo-bulk',
        packagingTypeId: opened.packaging!.id,
      ),
      throwsA(
        isA<CapacityException>().having(
          (error) => error.message,
          'message',
          MixBox.leftoverTooLarge,
        ),
      ),
    );
  });
}

Future<void> _insertOrder(
  WorkOrderLocalService workOrders,
  PackagingTypeLocalService packagingTypes, {
  required int capacity,
  required int target,
}) async {
  final now = DateTime.utc(2026, 10, 11);
  await packagingTypes.put(
    PackagingTypeModel(
      id: 'pkg-1',
      code: 'CTN',
      name: 'Carton',
      maxCapacity: capacity,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await workOrders.put(
    WorkOrderModel(
      id: 'wo-1',
      woNumber: 'WO-1',
      productName: 'Housing',
      barcode: '8901234567890',
      targetQuantity: target,
      packagingTypeId: 'pkg-1',
      status: WorkOrderStatus.open,
      createdAt: now,
      updatedAt: now,
    ),
  );
}

WorkOrderModel _order({
  required String id,
  required String number,
  required String name,
  required String barcode,
  required int target,
  required DateTime at,
}) {
  return WorkOrderModel(
    id: id,
    woNumber: number,
    productName: name,
    barcode: barcode,
    targetQuantity: target,
    status: WorkOrderStatus.open,
    createdAt: at,
    updatedAt: at,
  );
}

class _FakePrinter implements BoxLabelPrinter {
  _FakePrinter({this.isConnected = true, this.connectedName = 'Fake Printer'});
  final printed = <ProductionLabel>[];

  @override
  final bool isConnected;

  @override
  final String? connectedName;

  @override
  Future<bool> ensureConnected({bool promptToEnable = false}) async =>
      isConnected;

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
  Future<void> printLabel(ProductionLabel label) async {
    printed.add(label);
  }
}
