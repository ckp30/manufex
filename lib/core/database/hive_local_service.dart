import 'package:hive/hive.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';

abstract class HiveLocalService<T> {
  Box<T> get box;

  String idOf(T item);

  SyncStatus? syncStatusOf(T item) => null;

  List<T> getAll() => box.values.toList(growable: false);

  T? getById(String id) => box.get(id);

  T getByIdOrThrow(String id) {
    final item = getById(id);
    if (item == null) {
      throw NotFoundException('Record not found: $id');
    }
    return item;
  }

  Future<void> put(T item) async {
    await box.put(idOf(item), item);
    await box.flush();
  }

  Future<void> putAll(Iterable<T> items) async {
    await box.putAll({for (final item in items) idOf(item): item});
    await box.flush();
  }

  Future<void> deleteById(String id) async {
    await box.delete(id);
    await box.flush();
  }

  Future<int> clear() async {
    final removed = await box.clear();
    await box.flush();
    return removed;
  }

  bool exists(String id) => box.containsKey(id);

  List<T> pendingSync() {
    return getAll()
        .where((item) => syncStatusOf(item)?.needsPush ?? false)
        .toList(growable: false);
  }

  Stream<BoxEvent> watch({dynamic key}) => box.watch(key: key);
}
