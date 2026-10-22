import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';

class CatalogSeed {
  CatalogSeed(this._products);

  final CatalogProductLocalService _products;

  Future<void> applyIfEmpty() async {
    if (_products.getAll().isNotEmpty) return;
    final now = DateTime.utc(2026, 10, 11, 8);
    await _products.putAll([
      CatalogProductModel(
        id: 'prd-housing',
        name: 'Aluminum Housing',
        barcode: '8901234567890',
        isRegistered: true,
        createdAt: now,
        updatedAt: now,
      ),
      CatalogProductModel(
        id: 'prd-board',
        name: 'Control Board',
        barcode: '8901234567891',
        isRegistered: true,
        createdAt: now,
        updatedAt: now,
      ),
      CatalogProductModel(
        id: 'prd-gasket',
        name: 'Spare Gasket',
        barcode: '8901234567892',
        isRegistered: false,
        createdAt: now,
        updatedAt: now,
      ),
    ]);
  }
}
