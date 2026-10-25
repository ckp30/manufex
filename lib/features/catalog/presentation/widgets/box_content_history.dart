import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/product_box_chip.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/production/domain/mix_box.dart';

/// Filled boxes and the products stored in each one.
class BoxContentHistory extends StatelessWidget {
  const BoxContentHistory({required this.entries, super.key});

  final List<BoxContentEntry> entries;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.boxContentHistory,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text.boxContentHistorySubtitle,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Text(
            text.noBoxContents,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (var index = 0; index < entries.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            _BoxContentRow(entry: entries[index], dateFormat: dateFormat),
          ],
      ],
    );
  }
}

class _BoxContentRow extends StatelessWidget {
  const _BoxContentRow({required this.entry, required this.dateFormat});

  final BoxContentEntry entry;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final title = entry.productName == MixBox.name
        ? text.mixBox
        : entry.productName;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                ProductBoxChip(productName: title, boxNumber: entry.boxNumber),
                if (entry.contents.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  for (final line in entry.contents)
                    Text(
                      line,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                ],
                const SizedBox(height: 2),
                Text(
                  dateFormat.format(entry.at.toLocal()),
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${entry.quantity} pcs',
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
