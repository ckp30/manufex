/// Runs floor, warehouse, and cache sync one at a time.
///
/// The three sync loops share the same Supabase tables. Overlapping a pull
/// with a local confirm used to replace a newer Hive row with a stale read.
class SyncGate {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final previous = _tail;
    final done = previous.then((_) => action());
    _tail = done.then((_) {}, onError: (_, _) {});
    return done;
  }
}
