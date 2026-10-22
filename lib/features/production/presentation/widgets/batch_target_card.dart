import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

class BatchTargetCard extends StatelessWidget {
  const BatchTargetCard({required this.view, super.key});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final order = view.workOrder;
    if (order == null) {
      return _InfoCard(
        title: text.target,
        value: '—',
        subtitle: text.noWorkOrder,
        icon: Icons.flag_rounded,
        accent: AppColors.amber,
      );
    }

    final target = order.targetQuantity;
    final produced = view.producedQuantity;
    final ratio = target <= 0 ? 0.0 : (produced / target).clamp(0.0, 1.0);
    final box = view.activeBox;
    final boxValue = box == null
        ? '—'
        : '${box.contentCounter}/${box.maxCapacity}';
    final boxSubtitle = box == null
        ? text.noOpenBox
        : text.boxCapacityLine(box.boxNumber, box.maxCapacity);

    return Column(
      children: [
        _InfoCard(
          title: text.dailyBatch,
          value: '${view.dailyTargetQuantity} pcs',
          subtitle: text.dailyBatchSubtitle(
            view.dailyOrderCount,
            view.dailyProducedQuantity,
          ),
          icon: Icons.inventory_rounded,
          accent: AppColors.indigo,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _InfoCard(
                title: text.target,
                value: '$produced / $target',
                subtitle: text.percentReached((ratio * 100).round()),
                icon: Icons.flag_rounded,
                accent: AppColors.amber,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoCard(
                title: text.scanCounting,
                value: boxValue,
                subtitle: boxSubtitle,
                icon: Icons.qr_code_scanner_rounded,
                accent: AppColors.mint,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              Icon(icon, color: accent, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
