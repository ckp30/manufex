import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/product_box_chip.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

class BoxHistoryList extends StatelessWidget {
  const BoxHistoryList({required this.view, super.key});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final productName = view.workOrder?.productName.trim();
    final history = [
      for (final box in view.history)
        if (box.contentCounter > 0) box,
    ]..sort((a, b) => _when(b).compareTo(_when(a)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.boxContentHistory,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text.boxContentHistorySubtitle,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (history.isEmpty)
          Text(
            text.noBoxContents,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (var index = 0; index < history.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            _HistoryRow(
              box: history[index],
              productName: _historyTitle(text, history[index], productName),
              detail: _historyDetail(view, history[index]),
            ),
          ],
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.box,
    required this.productName,
    this.detail,
  });

  final ProductionBox box;
  final String productName;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final (statusLabel, statusColor) = switch (box.currentStatus) {
      ProductionBoxStatus.inProduction => (
        text.boxStatusPacking(),
        AppColors.amber,
      ),
      ProductionBoxStatus.inTransit => (text.boxStatusReady(), AppColors.mint),
      ProductionBoxStatus.completed => (text.boxStatusDone(), AppColors.indigo),
      ProductionBoxStatus.locked => (
        text.indonesian ? 'Terkunci QC' : 'QC locked',
        AppColors.rose,
      ),
      ProductionBoxStatus.qcPassed => (
        text.indonesian ? 'Lolos QC' : 'QC passed',
        AppColors.mint,
      ),
      ProductionBoxStatus.observation => (
        text.indonesian ? 'Observasi QC' : 'QC observation',
        AppColors.amber,
      ),
      ProductionBoxStatus.dispositioned => (
        text.indonesian ? 'Selesai disposisi' : 'Dispositioned',
        AppColors.textMuted,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                ProductBoxChip(
                  productName: productName,
                  boxNumber: box.boxNumber,
                ),
                const SizedBox(height: 2),
                Text(
                  text.stamp(_when(box)),
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 12,
                  ),
                ),
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${box.contentCounter} pcs',
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _historyTitle(AppStrings text, ProductionBox box, String? productName) {
  if (MixLines.parse(box.mixLines).isNotEmpty) return text.mixBox;
  if (productName == null || productName.isEmpty) return text.productFallback;
  return productName;
}

String? _historyDetail(ProductionView view, ProductionBox box) {
  final lines = MixLines.parse(box.mixLines);
  if (lines.isEmpty) return null;
  return [
    for (final entry in lines.entries)
      _historyLine(view, entry.key, entry.value),
  ].join(', ');
}

String _historyLine(ProductionView view, String workOrderId, int count) {
  for (final order in view.workOrders) {
    if (order.id == workOrderId) {
      final name = order.productName.trim();
      if (name.isEmpty) return '${order.woNumber} · $count';
      return '$name · $count';
    }
  }
  return '$count';
}

DateTime _when(ProductionBox box) {
  return switch (box.currentStatus) {
    ProductionBoxStatus.inTransit => box.inTransitAt ?? box.updatedAt,
    ProductionBoxStatus.completed => box.completedAt ?? box.updatedAt,
    ProductionBoxStatus.inProduction => box.updatedAt,
    ProductionBoxStatus.locked => box.updatedAt,
    ProductionBoxStatus.qcPassed => box.inTransitAt ?? box.updatedAt,
    ProductionBoxStatus.observation => box.updatedAt,
    ProductionBoxStatus.dispositioned => box.updatedAt,
  };
}
