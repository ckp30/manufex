import 'dart:convert';

import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local fail-open cache for Phase A entitlement checks.
///
/// Floor production must not be blocked when the remote check is unavailable.
/// Callers can use the last known entitlement, or allow by default when absent.
class SubscriptionEntitlementCache {
  SubscriptionEntitlementCache(this._preferences);

  final SharedPreferences _preferences;

  static const _keyPrefix = 'manufex_entitlement_';

  String _key(String accountId) => '$_keyPrefix$accountId';

  SubscriptionEntitlement? read(String accountId) {
    final raw = _preferences.getString(_key(accountId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return SubscriptionEntitlement.fromJson(
        decoded.map((key, value) => MapEntry('$key', value)),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(SubscriptionEntitlement entitlement) async {
    await _preferences.setString(
      _key(entitlement.accountId),
      jsonEncode(entitlement.toJson()),
    );
  }

  Future<void> clear(String accountId) async {
    await _preferences.remove(_key(accountId));
  }
}
