import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_return_model.dart';

class WarehouseReturnLocalService
    extends HiveLocalService<WarehouseReturnModel> {
  @override
  Box<WarehouseReturnModel> get box =>
      Hive.box<WarehouseReturnModel>(HiveBoxes.warehouseReturns);

  @override
  String idOf(WarehouseReturnModel item) => item.id;

  List<WarehouseReturnModel> newestFirst() {
    final rows = getAll().toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }
}
