import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_enum_adapters.dart';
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

void registerHiveAdapters() {
  _register(SyncStatusAdapter());
  _register(WorkOrderStatusAdapter());
  _register(ProductionBoxStatusAdapter());
  _register(WorkOrderModelAdapter());
  _register(PackagingTypeModelAdapter());
  _register(ProductionBoxModelAdapter());
  _register(WarehouseInboundModelAdapter());
  _register(CatalogProductModelAdapter());
  _register(RejectScanModelAdapter());
  _register(WarehouseInvoiceModelAdapter());
  _register(WarehouseReturnModelAdapter());
  _register(UnitOfMeasureModelAdapter());
  _register(InventoryItemModelAdapter());
  _register(BomLineModelAdapter());
  _register(BillOfMaterialsModelAdapter());
  registerLocalHiveAdapters();
}

void _register<T>(TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(adapter.typeId)) {
    Hive.registerAdapter<T>(adapter);
  }
}
