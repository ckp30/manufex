/// Compile-time Supabase project settings.
///
/// Pass them with `--dart-define-from-file=supabase.env.json`.
/// The publishable key is the anon key from the Supabase dashboard.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured {
    return url.trim().isNotEmpty && publishableKey.trim().isNotEmpty;
  }
}

abstract final class SupabaseTables {
  static const workOrders = 'work_orders';
  static const packagingTypes = 'packaging_types';
  static const productionBoxes = 'production_boxes';
  static const catalogProducts = 'catalog_products';
  static const warehouseReceipts = 'warehouse_receipts';
  static const rejectScans = 'reject_scans';
  static const labelTemplates = 'label_templates';
  static const unitsOfMeasure = 'units_of_measure';
  static const inventoryItems = 'inventory_items';
  static const billsOfMaterials = 'bills_of_materials';
}
