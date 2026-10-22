import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';

class PackagingTypeLocalService extends HiveLocalService<PackagingTypeModel> {
  @override
  Box<PackagingTypeModel> get box =>
      Hive.box<PackagingTypeModel>(HiveBoxes.packagingTypes);

  @override
  String idOf(PackagingTypeModel item) => item.id;

  PackagingTypeModel? findByCode(String code) {
    for (final item in getAll()) {
      if (item.code == code) {
        return item;
      }
    }
    return null;
  }
}
