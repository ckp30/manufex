import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/local/local_packaging_type.dart';
import 'package:manufex/core/database/local/local_production_box.dart';
import 'package:manufex/core/database/local/local_sync_flag.dart';
import 'package:manufex/core/database/local/local_work_order.dart';

/// Opens the offline cache that mirrors the Supabase local-first tables.
///
/// Call [open] after `Hive.init` or `Hive.initFlutter`. Adapters are
/// registered by [registerLocalHiveAdapters], which is also invoked from the
/// app-wide registrar.
@Deprecated(
  'Legacy local cache used by disabled LocalFirstSync. '
  'Keep for rollback/data-compatibility only.',
)
class LocalHiveService {
  var _opened = false;

  bool get isOpened => _opened;

  Box<LocalWorkOrder> get workOrders =>
      Hive.box<LocalWorkOrder>(HiveBoxes.localWorkOrders);

  Box<LocalPackagingType> get packagingTypes =>
      Hive.box<LocalPackagingType>(HiveBoxes.localPackagingTypes);

  Box<LocalProductionBox> get productionBoxes =>
      Hive.box<LocalProductionBox>(HiveBoxes.localProductionBoxes);

  /// Master rows waiting to be compared with a newer remote `updated_at`.
  List<LocalWorkOrder> activeWorkOrders() {
    return workOrders.values.where((order) => order.isActive).toList();
  }

  /// Boxes the device still needs to push. [LocalSyncFlag.unsynced] is `0`.
  List<LocalProductionBox> unsyncedBoxes() {
    return productionBoxes.values
        .where((box) => box.syncStatus == LocalSyncFlag.unsynced)
        .toList();
  }

  Future<void> open() async {
    if (_opened) return;
    registerLocalHiveAdapters();
    await Future.wait([
      Hive.openBox<LocalWorkOrder>(HiveBoxes.localWorkOrders),
      Hive.openBox<LocalPackagingType>(HiveBoxes.localPackagingTypes),
      Hive.openBox<LocalProductionBox>(HiveBoxes.localProductionBoxes),
    ]);
    _opened = true;
  }

  Future<void> flush() {
    return Future.wait([
      workOrders.flush(),
      packagingTypes.flush(),
      productionBoxes.flush(),
    ]);
  }
}

void registerLocalHiveAdapters() {
  _register(LocalWorkOrderAdapter());
  _register(LocalPackagingTypeAdapter());
  _register(LocalProductionBoxAdapter());
}

void _register<T>(TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(adapter.typeId)) {
    Hive.registerAdapter<T>(adapter);
  }
}
