import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_quote.dart';
import 'package:manufex/features/billing/domain/plan_subscription.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';

/// Builds a quotation. It does not charge a card and it does not change a plan.
class BillingService {
  BillingService({
    this.yearlyDiscountRate = 0.20,
    this.currency = 'IDR',
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final double yearlyDiscountRate;
  final String currency;
  final DateTime Function() _now;

  /// Full period price in whole rupiah. Null when the plan is custom.
  int? periodPrice(PricingPlan plan, BillingCycle cycle) {
    final monthly = plan.priceMonthly;
    if (monthly == null) return null;
    if (cycle == BillingCycle.monthly) return monthly;
    final yearlyList = plan.priceYearly ?? monthly * 12;
    return _applyYearlyDiscount(yearlyList);
  }

  int _applyYearlyDiscount(int yearlyList) {
    return (yearlyList * (1 - yearlyDiscountRate)).round();
  }

  /// Price for [plan] on [cycle], reduced when [current] still has unused days.
  BillingQuote createQuote({
    required String accountId,
    required PricingPlan plan,
    required BillingCycle cycle,
    PlanSubscription? current,
    PricingPlan? currentPlan,
    DateTime? asOf,
  }) {
    final issuedAt = asOf ?? _now();
    final number = _number(issuedAt);
    if (plan.contactSales || plan.customPrice) {
      return BillingQuote(
        number: number,
        accountId: accountId,
        planId: plan.id,
        planName: plan.name,
        cycle: cycle,
        currency: currency,
        amount: null,
        lines: const [],
        issuedAt: issuedAt,
        contactSales: true,
      );
    }

    final full = periodPrice(plan, cycle)!;
    final credit = _unusedCredit(
      current: current,
      currentPlan: currentPlan,
      asOf: issuedAt,
    );
    final sameCycle = current != null && current.cycle == cycle;
    final due = sameCycle && credit.periodDays > 0
        ? _prorate(full, credit) - credit.amount
        : full - credit.amount;
    final charged = due < 0 ? 0 : due;
    final lines = <BillingQuoteLine>[
      if (sameCycle && credit.periodDays > 0)
        BillingQuoteLine(
          kind: BillingLineKind.proratedPeriod,
          amount: _prorate(full, credit),
          remainingDays: credit.remainingDays,
          periodDays: credit.periodDays,
        )
      else
        BillingQuoteLine(kind: BillingLineKind.period, amount: full),
      if (credit.amount > 0)
        BillingQuoteLine(
          kind: BillingLineKind.credit,
          amount: -credit.amount,
          creditPlanName: currentPlan?.name ?? current!.planId,
        ),
    ];
    return BillingQuote(
      number: number,
      accountId: accountId,
      planId: plan.id,
      planName: plan.name,
      cycle: cycle,
      currency: currency,
      amount: charged,
      lines: lines,
      issuedAt: issuedAt,
      contactSales: false,
    );
  }

  _UnusedCredit _unusedCredit({
    required PlanSubscription? current,
    required PricingPlan? currentPlan,
    required DateTime asOf,
  }) {
    if (current == null || currentPlan == null || currentPlan.customPrice) {
      return const _UnusedCredit.none();
    }
    final periodDays = current.periodEnd.difference(current.periodStart).inDays;
    if (periodDays <= 0 || !asOf.isBefore(current.periodEnd)) {
      return const _UnusedCredit.none();
    }
    if (asOf.isBefore(current.periodStart)) {
      return const _UnusedCredit.none();
    }
    final remaining = current.periodEnd.difference(asOf).inDays;
    if (remaining <= 0) return const _UnusedCredit.none();
    final oldPrice = periodPrice(currentPlan, current.cycle) ?? 0;
    final credit = _share(oldPrice, remaining, periodDays);
    return _UnusedCredit(
      amount: credit,
      remainingDays: remaining,
      periodDays: periodDays,
    );
  }

  int _prorate(int fullPrice, _UnusedCredit credit) {
    return _share(fullPrice, credit.remainingDays, credit.periodDays);
  }

  int _share(int amount, int remainingDays, int periodDays) {
    if (periodDays <= 0 || remainingDays <= 0) return 0;
    return ((amount * remainingDays) + periodDays ~/ 2) ~/ periodDays;
  }

  String _number(DateTime issuedAt) {
    final local = issuedAt.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Q-${local.year}${two(local.month)}${two(local.day)}-'
        '${two(local.hour)}${two(local.minute)}${two(local.second)}';
  }
}

class _UnusedCredit {
  const _UnusedCredit({
    required this.amount,
    required this.remainingDays,
    required this.periodDays,
  });

  const _UnusedCredit.none() : amount = 0, remainingDays = 0, periodDays = 0;

  final int amount;
  final int remainingDays;
  final int periodDays;
}
