abstract final class HiveBoxes {
  static const workOrders = 'work_orders';
  static const packagingTypes = 'packaging_types';
  static const productionBoxes = 'production_boxes';
  static const warehouseInbounds = 'warehouse_inbounds';
  static const catalogProducts = 'catalog_products';
  static const rejectScans = 'reject_scans';
  static const warehouseInvoices = 'warehouse_invoices';
  static const warehouseReturns = 'warehouse_returns';
  static const unitsOfMeasure = 'units_of_measure';
  static const inventoryItems = 'inventory_items';
  static const billsOfMaterials = 'bills_of_materials';

  /// Offline cache of the Supabase local-first tables.
  /// Kept separate from the floor boxes above, which use a different layout.
  static const localWorkOrders = 'local_work_orders';
  static const localPackagingTypes = 'local_packaging_types';
  static const localProductionBoxes = 'local_production_boxes';
}

abstract final class HiveTypeIds {
  static const workOrder = 0;
  static const packagingType = 1;
  static const productionBoxStatus = 2;
  static const productionBox = 3;
  static const syncStatus = 4;
  static const warehouseInbound = 5;
  static const workOrderStatus = 6;
  static const catalogProduct = 7;
  static const localWorkOrder = 8;
  static const localPackagingType = 9;
  static const localProductionBox = 10;
  static const rejectScan = 11;
  static const warehouseInvoice = 12;
  static const warehouseReturn = 13;
  static const unitOfMeasure = 14;
  static const inventoryItem = 15;
  static const bomLine = 16;
  static const billOfMaterials = 17;
}
