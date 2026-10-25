import 'package:hive_flutter/hive_flutter.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/database/local/local_hive_service.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_invoice_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_return_model.dart';

class HiveService {
  HiveService({LocalHiveService? local}) : local = local ?? LocalHiveService();

  final LocalHiveService local;

  var _initialized = false;

  bool get isInitialized => _initialized;

  Box<WorkOrderModel> get workOrders =>
      Hive.box<WorkOrderModel>(HiveBoxes.workOrders);

  Box<PackagingTypeModel> get packagingTypes =>
      Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes);

  Box<ProductionBoxModel> get productionBoxes =>
      Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes);

  Box<WarehouseInboundModel> get warehouseInbounds =>
      Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);

  Box<CatalogProductModel> get catalogProducts =>
      Hive.box<CatalogProductModel>(HiveBoxes.catalogProducts);

  Box<RejectScanModel> get rejectScans =>
      Hive.box<RejectScanModel>(HiveBoxes.rejectScans);

  Future<void> init() async {
    if (_initialized) {
      return;
    }
    await Hive.initFlutter(AppConstants.hiveSubDir);
    registerHiveAdapters();
    await Future.wait([
      Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders),
      Hive.openBox<PackagingTypeModel>(HiveBoxes.packagingTypes),
      Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes),
      Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds),
      Hive.openBox<CatalogProductModel>(HiveBoxes.catalogProducts),
      Hive.openBox<RejectScanModel>(HiveBoxes.rejectScans),
      Hive.openBox<WarehouseInvoiceModel>(HiveBoxes.warehouseInvoices),
      Hive.openBox<WarehouseReturnModel>(HiveBoxes.warehouseReturns),
      Hive.openBox<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure),
      Hive.openBox<InventoryItemModel>(HiveBoxes.inventoryItems),
      Hive.openBox<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials),
    ]);
    await local.open();
    _initialized = true;
  }

  /// Deletes every operational record stored on this device.
  Future<void> eraseAll() async {
    await Future.wait([
      workOrders.clear(),
      packagingTypes.clear(),
      productionBoxes.clear(),
      warehouseInbounds.clear(),
      catalogProducts.clear(),
      rejectScans.clear(),
      Hive.box<WarehouseInvoiceModel>(HiveBoxes.warehouseInvoices).clear(),
      Hive.box<WarehouseReturnModel>(HiveBoxes.warehouseReturns).clear(),
      Hive.box<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure).clear(),
      Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems).clear(),
      Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials).clear(),
      local.workOrders.clear(),
      local.packagingTypes.clear(),
      local.productionBoxes.clear(),
    ]);
  }
}
