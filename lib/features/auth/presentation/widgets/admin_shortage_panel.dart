import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/work_order_shortage.dart';

/// Work orders whose scanned quantity is still under the target.
class AdminShortagePanel extends StatelessWidget {
  const AdminShortagePanel({required this.rows, super.key});

  final List<WorkOrderShortage> rows;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text.shortages,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          text.shortageHint,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              text.noShortages,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Column(
                children: [
                  _Head(text: text),
                  const SizedBox(height: 4),
                  for (final row in rows) _ShortageRow(row: row),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.text});

  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 5, child: _Label(text.name)),
        Expanded(flex: 3, child: _Label(text.workOrderTarget, alignEnd: true)),
        Expanded(flex: 3, child: _Label(text.totalFinished, alignEnd: true)),
        Expanded(flex: 3, child: _Label(text.shortageQuantity, alignEnd: true)),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.value, {this.alignEnd = false});

  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      textAlign: alignEnd ? TextAlign.end : TextAlign.start,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppColors.textFaint,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    );
  }
}

class _ShortageRow extends StatelessWidget {
  const _ShortageRow({required this.row});

  final WorkOrderShortage row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  row.workOrderNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 3, child: _Value('${row.target}')),
          Expanded(flex: 3, child: _Value('${row.completed}')),
          Expanded(
            flex: 3,
            child: _Value('${row.shortage}', color: AppColors.amber),
          ),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.value, {this.color = AppColors.text});

  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      textAlign: TextAlign.end,
      style: TextStyle(color: color, fontWeight: FontWeight.w800),
    );
  }
}
