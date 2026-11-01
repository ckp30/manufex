import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/bom/data/datasources/bom_local_services.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/sop/data/sop_trial_seed.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('sop_trial_seed_');
    Hive.init(tempDir.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<CatalogProductModel>(HiveBoxes.catalogProducts);
    await Hive.openBox<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure);
    await Hive.openBox<InventoryItemModel>(HiveBoxes.inventoryItems);
    await Hive.openBox<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('trial seed fills WO statuses, SO queue, and BOM for MRP trials', () async {
    final prefs = await SharedPreferences.getInstance();
    final seed = SopTrialSeed(
      preferences: prefs,
      store: SopJsonStore(prefs),
      workOrders: WorkOrderLocalService(),
      packagingTypes: PackagingTypeLocalService(),
      boxes: ProductionBoxLocalService(),
      products: CatalogProductLocalService(),
      bomDirectory: BomDirectory(
        units: UnitLocalService(),
        items: ItemLocalService(),
        boms: BomLocalService(),
      ),
    );

    await seed.applyIfEmpty();
    await seed.applyIfEmpty();

    final orders = WorkOrderLocalService().getAll();
    expect(orders, hasLength(4));
    expect(
      orders.map((o) => o.status).toSet(),
      containsAll({
        WorkOrderStatus.released,
        WorkOrderStatus.inProgress,
        WorkOrderStatus.pendingPlanning,
        WorkOrderStatus.closed,
      }),
    );

    final store = SopJsonStore(prefs);
    final sales = store
        .readAll(SopStoreKeys.salesOrders)
        .map(SalesOrder.fromJson)
        .toList();
    expect(sales, hasLength(3));
    expect(
      sales.map((s) => s.status).toSet(),
      containsAll({
        SalesOrderStatus.pendingPlanning,
        SalesOrderStatus.confirmed,
        SalesOrderStatus.delayed,
      }),
    );

    final bom = BomDirectory(
      units: UnitLocalService(),
      items: ItemLocalService(),
      boms: BomLocalService(),
    );
    expect(bom.items(), isNotEmpty);
    expect(bom.boms().where((b) => b.status == BomStatus.active), isNotEmpty);
    expect(prefs.getBool(SopTrialSeed.appliedKey), isTrue);
  });

  test('reload wipes progress and restores trial work orders', () async {
    final prefs = await SharedPreferences.getInstance();
    final seed = SopTrialSeed(
      preferences: prefs,
      store: SopJsonStore(prefs),
      workOrders: WorkOrderLocalService(),
      packagingTypes: PackagingTypeLocalService(),
      boxes: ProductionBoxLocalService(),
      products: CatalogProductLocalService(),
      bomDirectory: BomDirectory(
        units: UnitLocalService(),
        items: ItemLocalService(),
        boms: BomLocalService(),
      ),
    );

    await seed.applyIfEmpty();
    final running = WorkOrderLocalService().getAll().firstWhere(
      (order) => order.status == WorkOrderStatus.inProgress,
    );
    await WorkOrderLocalService().put(
      running.copyWith(status: WorkOrderStatus.closed),
    );

    await seed.reload();

    final orders = WorkOrderLocalService().getAll();
    expect(orders, hasLength(4));
    expect(
      orders.any((order) => order.status == WorkOrderStatus.inProgress),
      isTrue,
    );
    expect(prefs.getBool(SopTrialSeed.appliedKey), isTrue);
  });
}
