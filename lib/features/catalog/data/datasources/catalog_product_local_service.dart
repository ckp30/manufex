import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';

class CatalogProductLocalService extends HiveLocalService<CatalogProductModel> {
  @override
  Box<CatalogProductModel> get box =>
      Hive.box<CatalogProductModel>(HiveBoxes.catalogProducts);

  @override
  String idOf(CatalogProductModel item) => item.id;

  CatalogProductModel? findByBarcode(String barcode) {
    final needle = barcode.trim();
    for (final item in getAll()) {
      if (item.barcode == needle) return item;
    }
    return null;
  }
}
