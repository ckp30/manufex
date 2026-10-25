import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';

class UnitLocalService extends HiveLocalService<UnitOfMeasureModel> {
  @override
  Box<UnitOfMeasureModel> get box =>
      Hive.box<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure);

  @override
  String idOf(UnitOfMeasureModel item) => item.id;
}

class ItemLocalService extends HiveLocalService<InventoryItemModel> {
  @override
  Box<InventoryItemModel> get box =>
      Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems);

  @override
  String idOf(InventoryItemModel item) => item.id;
}

class BomLocalService extends HiveLocalService<BillOfMaterialsModel> {
  @override
  Box<BillOfMaterialsModel> get box =>
      Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials);

  @override
  String idOf(BillOfMaterialsModel item) => item.id;
}
