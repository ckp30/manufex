import 'package:manufex/features/billing/domain/billing_cycle.dart';

/// The commercial subscription stored for one issued account.
class PlanSubscription {
  const PlanSubscription({
    required this.accountId,
    required this.planId,
    required this.cycle,
    required this.periodStart,
    required this.periodEnd,
    this.dailyQuotaRemaining,
  });

  final String accountId;
  final String planId;
  final BillingCycle cycle;
  final DateTime periodStart;
  final DateTime periodEnd;

  /// Null means the active plan has no daily cap.
  final int? dailyQuotaRemaining;
}
