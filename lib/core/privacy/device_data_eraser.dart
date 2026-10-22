import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/database/hive_service.dart';
import 'package:manufex/core/storage/secure_token_store.dart';
import 'package:manufex/core/storage/session_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Removes personal and operational data held on this device.
///
/// Server copies and the account issued by the organization are outside
/// the app's control. Callers must say that before invoking [erase].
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
