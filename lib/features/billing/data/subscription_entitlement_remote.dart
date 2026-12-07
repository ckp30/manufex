import 'package:flutter/foundation.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Read-only entitlement fetcher. Phase A: never throw for normal "unavailable"
/// states; return an unknown/none-safe result so callers can fail open.
class SubscriptionEntitlementRemote {
  SubscriptionEntitlementRemote(this._client);

  final SupabaseClient Function() _client;

  /// Fetches the current account entitlement via RPC.
  ///
  /// Returns [SubscriptionEntitlement.none] when the account has no row.
  /// Returns `null` when the check cannot be completed (offline, no session,
  /// RPC missing, network error) so callers can keep a cached/fail-open value.
  Future<SubscriptionEntitlement?> fetchCurrent({
    required String accountId,
  }) async {
    try {
      final raw = await _client().rpc('current_subscription_entitlement');
      final row = _firstRow(raw);
      if (row == null) {
        return SubscriptionEntitlement.none(
          accountId: accountId,
          checkedAt: DateTime.now(),
        );
      }
      return SubscriptionEntitlement.fromRow(
        row,
        accountId: accountId,
        checkedAt: DateTime.now(),
      );
    } catch (error, stackTrace) {
      debugPrint('Subscription entitlement fetch skipped: $error\n$stackTrace');
      return null;
    }
  }

  /// Direct read-only question: active subscription, optionally for [planId].
  ///
  /// Returns `null` when the check cannot be completed.
  Future<bool?> hasActiveSubscription({String? planId}) async {
    try {
      final raw = await _client().rpc(
        'has_active_subscription',
        params: {'p_plan_id': planId},
      );
      return _bool(raw);
    } catch (error, stackTrace) {
      debugPrint('has_active_subscription check skipped: $error\n$stackTrace');
      return null;
    }
  }

  /// Grace-aware read-only access check. Active, or past_due within grace.
  ///
  /// Returns `null` when the check cannot be completed.
  Future<bool?> hasSubscriptionAccess({String? planId}) async {
    try {
      final raw = await _client().rpc(
        'has_subscription_access',
        params: {'p_plan_id': planId},
      );
      return _bool(raw);
    } catch (error, stackTrace) {
      debugPrint('has_subscription_access check skipped: $error\n$stackTrace');
      return null;
    }
  }

  static bool? _bool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is String) {
      if (raw.toLowerCase() == 'true') return true;
      if (raw.toLowerCase() == 'false') return false;
    }
    return null;
  }

  static Map<String, dynamic>? _firstRow(Object? raw) {
    if (raw is List) {
      if (raw.isEmpty) return null;
      final first = raw.first;
      if (first is Map) return Map<String, dynamic>.from(first);
      return null;
    }
    if (raw is Map) {
      if (raw.isEmpty) return null;
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }
}
