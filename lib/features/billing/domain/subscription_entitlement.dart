import 'package:manufex/features/billing/domain/billing_cycle.dart';

/// Read-only view of the account's commercial subscription.
///
/// Phase A/B: informational only. A missing or unknown entitlement must not
/// block floor production; callers should fail open and keep the last known
/// value. Access during grace is allowed with warning, not a hard block.
class SubscriptionEntitlement {
  const SubscriptionEntitlement({
    required this.accountId,
    required this.status,
    this.planId,
    this.billingCycle,
    this.periodStart,
    this.periodEnd,
    this.dailyQuotaRemaining,
    this.graceUntil,
    this.cancelAtPeriodEnd = false,
    this.pendingPlanId,
    this.pendingCycle,
    DateTime? checkedAt,
  }) : checkedAt = checkedAt ?? periodEnd;

  /// No subscription row was found for the account.
  const SubscriptionEntitlement.none({
    required this.accountId,
    DateTime? checkedAt,
  }) : planId = null,
       status = SubscriptionEntitlementStatus.none,
       billingCycle = null,
       periodStart = null,
       periodEnd = null,
       dailyQuotaRemaining = null,
       graceUntil = null,
       cancelAtPeriodEnd = false,
       pendingPlanId = null,
       pendingCycle = null,
       checkedAt = checkedAt;

  final String accountId;
  final String? planId;
  final SubscriptionEntitlementStatus status;
  final BillingCycle? billingCycle;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  /// Null means the active plan has no daily cap.
  final int? dailyQuotaRemaining;
  final DateTime? graceUntil;
  final bool cancelAtPeriodEnd;
  final String? pendingPlanId;
  final BillingCycle? pendingCycle;
  final DateTime? checkedAt;

  bool get hasSubscription => status != SubscriptionEntitlementStatus.none;

  bool get isActive => status == SubscriptionEntitlementStatus.active;

  bool isExpired([DateTime? at]) {
    final end = periodEnd;
    if (end == null) return false;
    return !end.isAfter(at ?? DateTime.now());
  }

  bool isInGrace([DateTime? at]) {
    final grace = graceUntil;
    if (grace == null) return false;
    final now = at ?? DateTime.now();
    return now.isBefore(grace) || now.isAtSameMomentAs(grace);
  }

  /// True when the account currently has an active, non-expired subscription.
  bool get hasActiveSubscription => isActive && !isExpired();

  /// Access allowed for commercial entitlement: active, or past_due within grace.
  /// Floor callers should still fail-open if entitlement is unknown.
  bool get hasAccess {
    if (hasActiveSubscription) return true;
    if (status == SubscriptionEntitlementStatus.pastDue) {
      return isInGrace();
    }
    return false;
  }

  bool get shouldWarn =>
      status == SubscriptionEntitlementStatus.pastDue ||
      (cancelAtPeriodEnd && hasActiveSubscription);

  /// True when the account has an active, non-expired subscription for [planId].
  bool hasActivePlan(String planId) {
    if (!hasActiveSubscription) return false;
    return this.planId == planId;
  }

  /// True when active and on any of [planIds]. Empty [planIds] means any active plan.
  bool hasAnyActivePlan([Set<String>? planIds]) {
    if (!hasActiveSubscription) return false;
    if (planIds == null || planIds.isEmpty) return true;
    final current = planId;
    return current != null && planIds.contains(current);
  }

  /// Plan access check with grace-aware access. Use [strict] to require active.
  bool allowsPlan(String planId, {bool strict = false}) {
    if (strict) return hasActivePlan(planId);
    if (!hasAccess) return false;
    return this.planId == planId;
  }

  Map<String, Object?> toJson() {
    return {
      'account_id': accountId,
      'plan_id': planId,
      'status': status.wire,
      'billing_cycle': billingCycle?.wire,
      'period_start': periodStart?.toUtc().toIso8601String(),
      'period_end': periodEnd?.toUtc().toIso8601String(),
      'daily_quota_remaining': dailyQuotaRemaining,
      'grace_until': graceUntil?.toUtc().toIso8601String(),
      'cancel_at_period_end': cancelAtPeriodEnd,
      'pending_plan_id': pendingPlanId,
      'pending_billing_cycle': pendingCycle?.wire,
      'checked_at': checkedAt?.toUtc().toIso8601String(),
    };
  }

  static SubscriptionEntitlement fromJson(Map<String, Object?> json) {
    final accountId = json['account_id'] as String? ?? '';
    final status = SubscriptionEntitlementStatus.parse(
      json['status'] as String?,
    );
    if (status == SubscriptionEntitlementStatus.none) {
      return SubscriptionEntitlement.none(
        accountId: accountId,
        checkedAt: _date(json['checked_at']),
      );
    }
    return SubscriptionEntitlement(
      accountId: accountId,
      planId: json['plan_id'] as String?,
      status: status,
      billingCycle: _cycle(json['billing_cycle'] as String?),
      periodStart: _date(json['period_start']),
      periodEnd: _date(json['period_end']),
      dailyQuotaRemaining: _int(json['daily_quota_remaining']),
      graceUntil: _date(json['grace_until']),
      cancelAtPeriodEnd: json['cancel_at_period_end'] == true,
      pendingPlanId: json['pending_plan_id'] as String?,
      pendingCycle: _cycle(json['pending_billing_cycle'] as String?),
      checkedAt: _date(json['checked_at']),
    );
  }

  /// Maps a `subscriptions` table row or RPC payload to an entitlement.
  static SubscriptionEntitlement fromRow(
    Map<String, dynamic> row, {
    required String accountId,
    DateTime? checkedAt,
  }) {
    final status = SubscriptionEntitlementStatus.parse(
      row['status'] as String?,
    );
    if (status == SubscriptionEntitlementStatus.none) {
      return SubscriptionEntitlement.none(
        accountId: accountId,
        checkedAt: checkedAt ?? DateTime.now(),
      );
    }
    return SubscriptionEntitlement(
      accountId: accountId,
      planId: row['plan_id'] as String?,
      status: status,
      billingCycle: _cycle(row['billing_cycle'] as String?),
      periodStart: _date(row['period_start']),
      periodEnd: _date(row['period_end']),
      dailyQuotaRemaining: _int(row['daily_quota_remaining']),
      graceUntil: _date(row['grace_until']),
      cancelAtPeriodEnd: row['cancel_at_period_end'] == true,
      pendingPlanId: row['pending_plan_id'] as String?,
      pendingCycle: _cycle(
        (row['pending_billing_cycle'] ?? row['pending_cycle']) as String?,
      ),
      checkedAt: checkedAt ?? DateTime.now(),
    );
  }

  static BillingCycle? _cycle(String? value) {
    if (value == null || value.isEmpty) return null;
    return BillingCycleWire.parse(value);
  }

  static DateTime? _date(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

enum SubscriptionEntitlementStatus {
  active,
  pastDue,
  canceled,
  expired,
  pendingPayment,
  suspended,
  none,
  unknown;

  static SubscriptionEntitlementStatus parse(String? value) {
    return switch (value) {
      'active' => SubscriptionEntitlementStatus.active,
      'past_due' => SubscriptionEntitlementStatus.pastDue,
      'canceled' => SubscriptionEntitlementStatus.canceled,
      'expired' => SubscriptionEntitlementStatus.expired,
      'pending_payment' => SubscriptionEntitlementStatus.pendingPayment,
      'suspended' => SubscriptionEntitlementStatus.suspended,
      'none' => SubscriptionEntitlementStatus.none,
      _ => SubscriptionEntitlementStatus.unknown,
    };
  }

  String get wire => switch (this) {
    SubscriptionEntitlementStatus.active => 'active',
    SubscriptionEntitlementStatus.pastDue => 'past_due',
    SubscriptionEntitlementStatus.canceled => 'canceled',
    SubscriptionEntitlementStatus.expired => 'expired',
    SubscriptionEntitlementStatus.pendingPayment => 'pending_payment',
    SubscriptionEntitlementStatus.suspended => 'suspended',
    SubscriptionEntitlementStatus.none => 'none',
    SubscriptionEntitlementStatus.unknown => 'unknown',
  };
}
