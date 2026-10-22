import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';

class PricingCard extends StatelessWidget {
  const PricingCard({
    required this.plan,
    required this.cycle,
    required this.copy,
    required this.billing,
    required this.onPressed,
    super.key,
  });

  final PricingPlan plan;
  final BillingCycle cycle;
  final BillingCopy copy;
  final BillingService billing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final highlighted = plan.highlighted;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlighted ? AppColors.surfaceHigh : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? AppColors.mint : AppColors.border,
          width: highlighted ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (highlighted)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.mintDim,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        copy.recommended,
                        style: const TextStyle(
                          color: AppColors.mint,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              plan.description,
              style: const TextStyle(color: AppColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 18),
            _Price(plan: plan, cycle: cycle, copy: copy, billing: billing),
            const SizedBox(height: 8),
            Text(
              plan.maxTransactionsPerDay == null
                  ? copy.unlimited
                  : copy.dailyCap(plan.maxTransactionsPerDay!),
              style: const TextStyle(
                color: AppColors.textFaint,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (final feature in plan.features) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_rounded,
                      color: AppColors.mint,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: highlighted
                  ? FilledButton(onPressed: onPressed, child: Text(_label))
                  : OutlinedButton(onPressed: onPressed, child: Text(_label)),
            ),
          ],
        ),
      ),
    );
  }

  String get _label => plan.contactSales ? copy.contactSales : copy.choose;
}

class _Price extends StatelessWidget {
  const _Price({
    required this.plan,
    required this.cycle,
    required this.copy,
    required this.billing,
  });

  final PricingPlan plan;
  final BillingCycle cycle;
  final BillingCopy copy;
  final BillingService billing;

  @override
  Widget build(BuildContext context) {
    if (plan.customPrice) {
      return Text(
        copy.custom,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      );
    }
    final price = billing.periodPrice(plan, cycle)!;
    if (price == 0) {
      return Text(
        copy.free,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      );
    }
    final yearly = cycle == BillingCycle.yearly;
    final list = plan.priceYearly ?? plan.priceMonthly! * 12;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (yearly)
          Text(
            formatRupiah(list),
            style: const TextStyle(
              color: AppColors.textFaint,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textFaint,
            ),
          ),
        Text.rich(
          TextSpan(
            text: formatRupiah(price),
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
            children: [
              TextSpan(
                text: ' ${yearly ? copy.perYear : copy.perMonth}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
