import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tracking snapshot aggregates floor, QC, and warehouse KPIs', () async {
    final directory = await Directory.systemTemp.createTemp(
      'manufex_tracking',
    );
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<RejectScanModel>(HiveBoxes.rejectScans);
    await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);

    final workOrders = WorkOrderLocalService();
    final boxes = ProductionBoxLocalService();
    final scans = RejectScanLocalService();
    final inbounds = WarehouseInboundLocalService();
    final now = DateTime.utc(2026, 10, 29, 10);

    await workOrders.put(
      WorkOrderModel(
        id: 'wo-1',
        woNumber: 'WO-100',
        productName: 'Widget',
        targetQuantity: 100,
        status: WorkOrderStatus.open,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await boxes.put(
      ProductionBoxModel(
        id: 'box-1',
        boxNumber: 'B-001',
        uniqueCode: 'UC-1',
        qrData: 'QR-1',
        workOrderId: 'wo-1',
        packagingTypeId: 'pkg-1',
        maxCapacity: 12,
        contentCounter: 12,
        currentStatus: ProductionBoxStatus.inTransit,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await boxes.put(
      ProductionBoxModel(
        id: 'box-2',
        boxNumber: 'B-002',
        uniqueCode: 'UC-2',
        qrData: 'QR-2',
        workOrderId: 'wo-1',
        packagingTypeId: 'pkg-1',
        maxCapacity: 12,
        contentCounter: 5,
        currentStatus: ProductionBoxStatus.inProduction,
        createdAt: now,
        updatedAt: now.add(const Duration(minutes: 1)),
      ),
    );
    await scans.put(
      RejectScanModel(
        id: 'scan-1',
        barcode: 'BC-1',
        workOrderId: 'wo-1',
        productName: 'Widget',
        boxNumber: 'RB-001',
        qrData: 'RB|wo-1|RB-001',
        stage: RepairStage.waiting,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await inbounds.put(
      WarehouseInboundModel(
        id: 'in-1',
        productionBoxId: 'box-1',
        expectedQuantity: 12,
        receivedQuantity: 12,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final snapshot = ProductionTrackingService(
      workOrders: workOrders,
      boxes: boxes,
      rejectScans: scans,
      inbounds: inbounds,
      clock: () => now,
    ).load();

    expect(snapshot.activeWorkOrders, 1);
    expect(snapshot.closedWorkOrders, 0);
    expect(snapshot.dailyOrderCount, 1);
    expect(snapshot.dailyTargetQuantity, 100);
    expect(snapshot.dailyProducedQuantity, 17);
    expect(snapshot.openBoxes, 1);
    expect(snapshot.inTransitBoxes, 1);
    expect(snapshot.completedBoxes, 0);
    expect(snapshot.rejectUnits, 1);
    expect(snapshot.repairWaiting, 1);
    expect(snapshot.warehouseReceivedUnits, 12);
    expect(snapshot.orders.single.producedQuantity, 17);
    expect(snapshot.recentBoxes.first.boxNumber, 'B-002');

    await Hive.close();
    await directory.delete(recursive: true);
  });
}
