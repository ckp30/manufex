import 'package:manufex/features/billing/domain/billing_cycle.dart';

enum BillingLineKind { period, proratedPeriod, credit }

class BillingQuoteLine {
  const BillingQuoteLine({
    required this.kind,
    required this.amount,
    this.remainingDays,
    this.periodDays,
    this.creditPlanName,
  });

  final BillingLineKind kind;

  /// Whole rupiah. A credit line is negative.
  final int amount;
  final int? remainingDays;
  final int? periodDays;
  final String? creditPlanName;

  Map<String, Object?> toJson() {
    return {
      'kind': kind.name,
      'amount': amount,
      'remaining_days': remainingDays,
      'period_days': periodDays,
      'credit_plan_name': creditPlanName,
    };
  }
}

/// A quotation ready for a payment gateway or a printed offer.
/// This is not a tax invoice and it does not change the active plan.
class BillingQuote {
  const BillingQuote({
    required this.number,
    required this.accountId,
    required this.planId,
    required this.planName,
    required this.cycle,
    required this.currency,
    required this.amount,
    required this.lines,
    required this.issuedAt,
    required this.contactSales,
  });

  final String number;
  final String accountId;
  final String planId;
  final String planName;
  final BillingCycle cycle;
  final String currency;

  /// Null when [contactSales] is true.
  final int? amount;
  final List<BillingQuoteLine> lines;
  final DateTime issuedAt;
  final bool contactSales;

  Map<String, Object?> toJson() {
    return {
      'quote_number': number,
      'account_id': accountId,
      'plan_id': planId,
      'billing_cycle': cycle.wire,
      'currency': currency,
      'amount': amount,
      'lines': [for (final line in lines) line.toJson()],
      'contact_sales': contactSales,
      'issued_at': issuedAt.toUtc().toIso8601String(),
    };
  }
}
