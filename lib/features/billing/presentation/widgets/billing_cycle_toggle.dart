import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';

class BillingCycleToggle extends StatelessWidget {
  const BillingCycleToggle({
    required this.cycle,
    required this.copy,
    required this.onChanged,
    super.key,
  });

  final BillingCycle cycle;
  final BillingCopy copy;
  final ValueChanged<BillingCycle> onChanged;

  @override
  Widget build(BuildContext context) {
    final yearly = cycle == BillingCycle.yearly;
    return Column(
      children: [
        Container(
          width: 280,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: yearly
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.mintDim,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _half(
                    label: copy.monthly,
                    selected: !yearly,
                    onTap: () => onChanged(BillingCycle.monthly),
                  ),
                  _half(
                    label: copy.yearly,
                    selected: yearly,
                    onTap: () => onChanged(BillingCycle.yearly),
                  ),
                ],
              ),
            ],
          ),
        ),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: yearly ? 1 : 0,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              copy.saveYearly,
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _half({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.mint : AppColors.textMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
