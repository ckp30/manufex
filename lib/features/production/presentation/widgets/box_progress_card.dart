import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/production_status_chip.dart';

class BoxProgressCard extends StatelessWidget {
  const BoxProgressCard({required this.view, super.key});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final box = view.activeBox;
    final order = view.workOrder;
    if (box == null || order == null) {
      return _EmptyOngoing(view: view);
    }

    final progress = box.maxCapacity == 0
        ? 0.0
        : (box.contentCounter / box.maxCapacity).clamp(0.0, 1.0);
    final full = box.contentCounter >= box.maxCapacity;
    final mixed = view.packaging != null && MixBox.isName(view.packaging!.name);
    final text = AppStrings.of(context);
    final lines = MixLines.parse(box.mixLines);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text.productOngoing,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  mixed ? text.mixBox : order.productName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.indigo.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  box.boxNumber,
                  style: const TextStyle(
                    color: AppColors.indigo,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            mixed
                ? '${order.woNumber} · ${order.productName}'
                : '${order.woNumber} · ${view.packaging?.maxCapacity ?? box.maxCapacity} pcs',
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final entry in lines.entries)
              Text(
                _mixLine(view, entry.key, entry.value),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white10,
              color: full ? AppColors.amber : AppColors.mint,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${box.contentCounter}/${box.maxCapacity}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: full ? AppColors.amber : AppColors.mint,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ProductionStatusChip(status: box.currentStatus),
          if (mixed && box.contentCounter > 0) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 48),
                foregroundColor: AppColors.mint,
                side: const BorderSide(color: AppColors.mint),
              ),
              onPressed: () {
                context.read<ProductionBloc>().add(
                  const ProductionMixBoxClosed(),
                );
              },
              child: Text(text.closeMixBox),
            ),
          ],
        ],
      ),
    );
  }
}

String _mixLine(ProductionView view, String workOrderId, int count) {
  for (final order in view.workOrders) {
    if (order.id == workOrderId) {
      return '${order.woNumber} · ${order.productName} · $count';
    }
  }
  return '$count';
}

class _EmptyOngoing extends StatelessWidget {
  const _EmptyOngoing({required this.view});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final title = view.targetMet ? text.batchComplete : text.noOpenBox;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(
            view.targetMet
                ? Icons.verified_outlined
                : Icons.inventory_2_outlined,
            color: AppColors.mint,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
