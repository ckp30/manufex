import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/database/hive_service.dart';
import 'package:manufex/core/storage/secure_token_store.dart';
import 'package:manufex/core/storage/session_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clears on-device operational cache without ending the signed-in session.
class DeviceDataEraser {
  const DeviceDataEraser({
    required this.hive,
    required this.tokenStore,
    required this.sessionCache,
    required this.preferences,
  });

  final HiveService hive;
  final SecureTokenStore tokenStore;
  final SessionCache sessionCache;
  final SharedPreferences preferences;

  static const _syncCursorPrefix = 'manufex_sync_cursor_';

  /// Removes local production, quality, warehouse, and inventory cache.
  ///
  /// Keeps the signed-in session, language, and privacy acknowledgement.
  /// Server copies are unchanged. The next sync can refill local rows.
  Future<void> clearCache() async {
    await hive.eraseAll();
    final cursorKeys = preferences
        .getKeys()
        .where((key) => key.startsWith(_syncCursorPrefix))
        .toList();
    for (final key in cursorKeys) {
      await preferences.remove(key);
    }
  }

  /// Removes personal and operational data held on this device, including
  /// the local session. Prefer [clearCache] from Settings → Storage.
  Future<void> erase() async {
    await hive.eraseAll();
    await tokenStore.clear();
    await sessionCache.clear();
    final staleKeys = preferences.getKeys().where((key) {
      if (key == AppConstants.privacyNoticeVersionKey) {
        return false;
      }
      return key.startsWith('manufex_') || key == 'database_bloat_checked_at';
    }).toList();
    for (final key in staleKeys) {
      await preferences.remove(key);
    }
    await preferences.setBool(AppConstants.suppressDemoSeedKey, true);
  }
}
