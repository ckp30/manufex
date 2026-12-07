import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/catalog/data/services/qc_inspection_service.dart';
import 'package:manufex/features/ppic/data/ppic_service.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late SharedPreferences prefs;
  late SopJsonStore store;
  late AuditLogService audit;

  late WorkOrderLocalService workOrders;
  late PackagingTypeLocalService packagingTypes;
  late ProductionBoxLocalService boxes;
  late WarehouseInboundLocalService inbounds;

  late PpicService ppic;
  late ProductionFloorService floor;
  late QcInspectionService qc;
  late WarehouseReceiptService receipts;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_cross_flow');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = SopJsonStore(prefs);
    audit = AuditLogService(store, clock: () => DateTime.utc(2026, 11, 18));

    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds).clear();

    workOrders = WorkOrderLocalService();
    packagingTypes = PackagingTypeLocalService();
    boxes = ProductionBoxLocalService();
    inbounds = WarehouseInboundLocalService();

    // BomDirectory is not exercised in this flow; provide a real instance.
    ppic = PpicService(
      store: store,
      bomDirectory: BomDirectory(),
      workOrders: workOrders,
      salesOrders: SalesOrderService(store, audit),
      audit: audit,
      clock: () => DateTime.utc(2026, 11, 18, 8),
    );
    floor = ProductionFloorService(
      workOrders: workOrders,
      packagingTypes: packagingTypes,
      boxes: boxes,
      clock: () => DateTime.utc(2026, 11, 18, 9),
    );
    qc = QcInspectionService(
      store: store,
      boxes: boxes,
      audit: audit,
      clock: () => DateTime.utc(2026, 11, 18, 10),
    );
    receipts = WarehouseReceiptService(
      boxes: boxes,
      workOrders: workOrders,
      inbounds: inbounds,
      clock: () => DateTime.utc(2026, 11, 18, 11),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  test(
    'PPIC release -> production seal -> QC pass -> warehouse receipt stays consistent',
    () async {
      final planned = await ppic.createWorkOrder(
        woNumber: 'WO-FLOW-001',
        productName: 'Bracket',
        targetQuantity: 2,
        barcode: 'BRK-001',
      );
      expect(planned.status, WorkOrderStatus.pendingPlanning);

      final released = await ppic.releaseWorkOrder(planned.id);
      expect(released.status, WorkOrderStatus.released);

      await packagingTypes.put(
        PackagingTypeModel(
          id: 'pkg-2',
          code: 'PKG-2',
          name: '2 pcs',
          maxCapacity: 2,
          createdAt: DateTime.utc(2026, 11, 18),
          updatedAt: DateTime.utc(2026, 11, 18),
        ),
      );

      await floor.load(workOrderId: planned.id, packagingTypeId: 'pkg-2');
      await floor.incrementProduct(
        workOrderId: planned.id,
        packagingTypeId: 'pkg-2',
      );
      final sealed = await floor.incrementProduct(
        workOrderId: planned.id,
        packagingTypeId: 'pkg-2',
      );

      expect(sealed.sealedLabel, isNotNull);
      final boxId = sealed.sealedLabel!.boxId;
      expect(boxes.getById(boxId)!.currentStatus, ProductionBoxStatus.inTransit);
      expect(workOrders.getById(planned.id)!.status, WorkOrderStatus.closed);

      await qc.recordInspection(
        boxId: boxId,
        kind: QcInspectionKind.finalInspection,
        sampleSize: 2,
        passedQty: 2,
        reworkQty: 0,
        rejectedQty: 0,
      );
      expect(boxes.getById(boxId)!.currentStatus, ProductionBoxStatus.qcPassed);

      final manifest = await receipts.confirm(boxId: boxId);
      expect(manifest.alreadyReceived, isTrue);
      expect(boxes.getById(boxId)!.currentStatus, ProductionBoxStatus.completed);
      expect(inbounds.findByProductionBox(boxId), isNotNull);
      expect(receipts.stockOnHand(), 2);
    },
  );
}
