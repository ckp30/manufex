import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_cache.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_remote.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_service.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SubscriptionEntitlement', () {
    test('active non-expired subscription matches plan', () {
      final entitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.active,
        billingCycle: BillingCycle.monthly,
        periodStart: DateTime.utc(2026, 1, 1),
        periodEnd: DateTime.utc(2026, 12, 31),
        checkedAt: DateTime.utc(2026, 6, 1),
      );

      expect(entitlement.hasActiveSubscription, isTrue);
      expect(entitlement.hasActivePlan('pro'), isTrue);
      expect(entitlement.hasActivePlan('starter'), isFalse);
      expect(entitlement.hasAnyActivePlan(), isTrue);
      expect(entitlement.hasAnyActivePlan({'pro', 'enterprise'}), isTrue);
    });

    test('expired active subscription is not entitled', () {
      final entitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.active,
        billingCycle: BillingCycle.monthly,
        periodEnd: DateTime.utc(2026, 1, 1),
        checkedAt: DateTime.utc(2026, 6, 1),
      );

      expect(entitlement.isExpired(DateTime.utc(2026, 6, 1)), isTrue);
      expect(entitlement.hasActiveSubscription, isFalse);
      expect(entitlement.hasActivePlan('pro'), isFalse);
    });

    test('fromRow maps active subscription', () {
      final entitlement = SubscriptionEntitlement.fromRow(
        {
          'plan_id': 'starter',
          'status': 'active',
          'billing_cycle': 'yearly',
          'period_start': '2026-01-01T00:00:00.000Z',
          'period_end': '2027-01-01T00:00:00.000Z',
          'daily_quota_remaining': 80,
        },
        accountId: 'acc-1',
        checkedAt: DateTime.utc(2026, 6, 1),
      );

      expect(entitlement.planId, 'starter');
      expect(entitlement.status, SubscriptionEntitlementStatus.active);
      expect(entitlement.billingCycle, BillingCycle.yearly);
      expect(entitlement.dailyQuotaRemaining, 80);
      expect(entitlement.hasActivePlan('starter'), isTrue);
    });

    test('none entitlement fails closed for hasActivePlan but is explicit', () {
      final entitlement = SubscriptionEntitlement.none(
        accountId: 'acc-1',
        checkedAt: DateTime.utc(2026, 6, 1),
      );

      expect(entitlement.hasSubscription, isFalse);
      expect(entitlement.hasActiveSubscription, isFalse);
      expect(entitlement.hasActivePlan('pro'), isFalse);
    });

    test('json round trip preserves fields', () {
      final entitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.pastDue,
        billingCycle: BillingCycle.monthly,
        periodStart: DateTime.utc(2026, 1, 1),
        periodEnd: DateTime.utc(2026, 2, 1),
        dailyQuotaRemaining: 12,
        graceUntil: DateTime.utc(2026, 2, 8),
        cancelAtPeriodEnd: true,
        pendingPlanId: 'starter',
        pendingCycle: BillingCycle.monthly,
        checkedAt: DateTime.utc(2026, 1, 15),
      );

      final decoded = SubscriptionEntitlement.fromJson(entitlement.toJson());
      expect(decoded.accountId, 'acc-1');
      expect(decoded.planId, 'pro');
      expect(decoded.status, SubscriptionEntitlementStatus.pastDue);
      expect(decoded.billingCycle, BillingCycle.monthly);
      expect(decoded.dailyQuotaRemaining, 12);
      expect(decoded.graceUntil, DateTime.utc(2026, 2, 8));
      expect(decoded.cancelAtPeriodEnd, isTrue);
      expect(decoded.pendingPlanId, 'starter');
    });

    test('past_due within grace has access but is not strictly active', () {
      final entitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.pastDue,
        billingCycle: BillingCycle.monthly,
        periodEnd: DateTime.utc(2099, 1, 31),
        graceUntil: DateTime.utc(2099, 2, 7),
        checkedAt: DateTime.utc(2099, 2, 1),
      );

      expect(entitlement.hasActiveSubscription, isFalse);
      expect(entitlement.hasAccess, isTrue);
      expect(entitlement.shouldWarn, isTrue);
      expect(entitlement.allowsPlan('pro'), isTrue);
      expect(entitlement.allowsPlan('pro', strict: true), isFalse);
    });

    test('past_due after grace has no access', () {
      final entitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.pastDue,
        billingCycle: BillingCycle.monthly,
        periodEnd: DateTime.utc(2026, 1, 31),
        graceUntil: DateTime.utc(2026, 2, 7),
        checkedAt: DateTime.utc(2026, 2, 8),
      );

      expect(entitlement.hasAccess, isFalse);
      expect(entitlement.allowsPlan('pro'), isFalse);
    });
  });

  group('SubscriptionEntitlementService', () {
    test('refresh keeps cached entitlement when remote unavailable', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = SubscriptionEntitlementCache(prefs);
      final cached = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'pro',
        status: SubscriptionEntitlementStatus.active,
        billingCycle: BillingCycle.monthly,
        periodEnd: DateTime.utc(2027, 1, 1),
        checkedAt: DateTime.utc(2026, 1, 1),
      );
      await cache.write(cached);

      final service = SubscriptionEntitlementService(
        remote: _FakeRemote(null),
        cache: cache,
      );

      final result = await service.refresh('acc-1');

      expect(result?.planId, 'pro');
      expect(service.allowsActiveSubscription(), isTrue);
      expect(service.allowsPlan('pro'), isTrue);
    });

    test('unknown entitlement fails open by default', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = SubscriptionEntitlementService(
        remote: _FakeRemote(null),
        cache: SubscriptionEntitlementCache(prefs),
      );

      expect(service.entitlement, isNull);
      expect(service.allowsActiveSubscription(), isTrue);
      expect(service.allowsPlan('pro'), isTrue);
      expect(service.allowsActiveSubscription(failOpen: false), isFalse);
    });

    test('refresh stores remote entitlement', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final remoteEntitlement = SubscriptionEntitlement(
        accountId: 'acc-1',
        planId: 'starter',
        status: SubscriptionEntitlementStatus.active,
        billingCycle: BillingCycle.monthly,
        periodEnd: DateTime.utc(2027, 1, 1),
        checkedAt: DateTime.utc(2026, 1, 1),
      );
      final service = SubscriptionEntitlementService(
        remote: _FakeRemote(remoteEntitlement),
        cache: SubscriptionEntitlementCache(prefs),
      );

      final result = await service.refresh('acc-1');

      expect(result?.planId, 'starter');
      expect(service.allowsPlan('starter'), isTrue);
      expect(service.allowsPlan('pro'), isFalse);
    });
  });
}

class _FakeRemote extends SubscriptionEntitlementRemote {
  _FakeRemote(this._result) : super(_unusedClient);

  final SubscriptionEntitlement? _result;

  static SupabaseClient _unusedClient() =>
      throw UnimplementedError('No client in fake');

  @override
  Future<SubscriptionEntitlement?> fetchCurrent({
    required String accountId,
  }) async {
    return _result;
  }

  @override
  Future<bool?> hasActiveSubscription({String? planId}) async {
    final result = _result;
    if (result == null) return null;
    return planId == null
        ? result.hasActiveSubscription
        : result.hasActivePlan(planId);
  }

  @override
  Future<bool?> hasSubscriptionAccess({String? planId}) async {
    final result = _result;
    if (result == null) return null;
    if (planId == null) return result.hasAccess;
    return result.allowsPlan(planId);
  }
}
