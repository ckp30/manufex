import 'package:flutter/foundation.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_cache.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_remote.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';

/// Phase A read-only entitlement service.
///
/// It exposes the last known subscription entitlement for the current account.
/// It never blocks production: when the entitlement is unknown, [allowsPlan]
/// and [allowsActiveSubscription] fail open unless [failOpen] is false.
class SubscriptionEntitlementService extends ChangeNotifier {
  SubscriptionEntitlementService({
    required SubscriptionEntitlementRemote remote,
    required SubscriptionEntitlementCache cache,
  }) : _remote = remote,
       _cache = cache;

  final SubscriptionEntitlementRemote _remote;
  final SubscriptionEntitlementCache _cache;

  SubscriptionEntitlement? _entitlement;
  String? _accountId;

  SubscriptionEntitlement? get entitlement => _entitlement;
  String? get accountId => _accountId;

  /// Last known entitlement from memory/cache, or null when unknown.
  SubscriptionEntitlement? entitlementFor(String accountId) {
    if (_accountId == accountId && _entitlement != null) return _entitlement;
    return _cache.read(accountId);
  }

  /// Refreshes entitlement from the backend. Fail-open: on unavailable remote,
  /// keeps the cached value.
  Future<SubscriptionEntitlement?> refresh(String accountId) async {
    _accountId = accountId;
    final cached = _cache.read(accountId);
    if (_entitlement == null && cached != null) {
      _entitlement = cached;
      notifyListeners();
    }
    final fetched = await _remote.fetchCurrent(accountId: accountId);
    if (fetched != null) {
      _entitlement = fetched;
      await _cache.write(fetched);
      notifyListeners();
      return fetched;
    }
    _entitlement = cached ?? _entitlement;
    return _entitlement;
  }

  Future<void> clear({String? accountId}) async {
    final id = accountId ?? _accountId;
    _accountId = null;
    _entitlement = null;
    if (id != null) await _cache.clear(id);
    notifyListeners();
  }

  /// Strict active check. Unknown entitlement fails open by default.
  bool allowsActiveSubscription({bool failOpen = true}) {
    final current = _entitlement;
    if (current == null) return failOpen;
    return current.hasActiveSubscription;
  }

  /// Grace-aware access check. Unknown entitlement fails open by default.
  bool allowsAccess({bool failOpen = true}) {
    final current = _entitlement;
    if (current == null) return failOpen;
    return current.hasAccess;
  }

  /// Read-only check for a specific plan. Unknown entitlement fails open.
  /// [strict] requires active non-expired; default allows grace access.
  bool allowsPlan(String planId, {bool failOpen = true, bool strict = false}) {
    final current = _entitlement;
    if (current == null) return failOpen;
    return current.allowsPlan(planId, strict: strict);
  }

  /// Exact Phase A question, preferring remote RPC when available.
  ///
  /// Returns null when the check cannot be completed.
  Future<bool?> hasActiveSubscription({String? planId}) {
    return _remote.hasActiveSubscription(planId: planId);
  }

  /// Grace-aware access RPC. Returns null when unavailable.
  Future<bool?> hasSubscriptionAccess({String? planId}) {
    return _remote.hasSubscriptionAccess(planId: planId);
  }
}
