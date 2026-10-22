import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_invoice_model.dart';

class WarehouseInvoiceLocalService
    extends HiveLocalService<WarehouseInvoiceModel> {
  @override
  Box<WarehouseInvoiceModel> get box =>
      Hive.box<WarehouseInvoiceModel>(HiveBoxes.warehouseInvoices);

  @override
  String idOf(WarehouseInvoiceModel item) => item.id;

  List<WarehouseInvoiceModel> newestFirst() {
    final rows = getAll().toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }
}
