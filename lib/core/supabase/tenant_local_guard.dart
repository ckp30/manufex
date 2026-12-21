import 'package:manufex/core/constants/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wipes on-device Hive when the signed-in tenant changes or the user logs out.
///
/// Cloud RLS already isolates tenants; this prevents leftover local cache from
/// a previous company from mixing into the next session on the same device.
class TenantLocalGuard {
  TenantLocalGuard({
    required Future<void> Function() wipeCache,
    required SharedPreferences preferences,
  }) : _wipeCache = wipeCache,
       _preferences = preferences;

  final Future<void> Function() _wipeCache;
  final SharedPreferences _preferences;

  String? get lastAccountId {
    final raw = _preferences.getString(
      AppConstants.lastSubscriptionAccountIdKey,
    );
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  /// Clears floor cache when [accountId] differs from the last synced tenant.
  ///
  /// Returns true when a wipe ran.
  Future<bool> bindAccount(String accountId) async {
    final next = accountId.trim();
    if (next.isEmpty) return false;
    final previous = lastAccountId;
    if (previous != null && previous != next) {
      await _wipeCache();
      await _preferences.setString(
        AppConstants.lastSubscriptionAccountIdKey,
        next,
      );
      return true;
    }
    if (previous != next) {
      await _preferences.setString(
        AppConstants.lastSubscriptionAccountIdKey,
        next,
      );
    }
    return false;
  }

  /// Clears floor cache and forgets the bound tenant (logout).
  Future<void> clearBoundAccount() async {
    await _wipeCache();
    await _preferences.remove(AppConstants.lastSubscriptionAccountIdKey);
  }
}
