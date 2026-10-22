import 'package:shared_preferences/shared_preferences.dart';

abstract class SyncCursorStore {
  DateTime? read(String table);

  Future<void> write(String table, DateTime value);
}

class PreferencesSyncCursorStore implements SyncCursorStore {
  PreferencesSyncCursorStore(this._prefs);

  final SharedPreferences _prefs;
  static const _prefix = 'manufex_sync_cursor_';

  @override
  DateTime? read(String table) {
    final raw = _prefs.getString('$_prefix$table');
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  @override
  Future<void> write(String table, DateTime value) {
    return _prefs.setString('$_prefix$table', value.toUtc().toIso8601String());
  }
}
