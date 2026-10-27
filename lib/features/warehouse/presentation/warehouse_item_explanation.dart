import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/warehouse/domain/warehouse_item_lookup.dart';

/// States the stock, the box count, and each box code with its quantity.
class WarehouseItemExplanation extends StatelessWidget {
  const WarehouseItemExplanation({required this.items, super.key});

  final List<WarehouseItemStock> items;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    if (items.isEmpty) {
      return Text(
        text.warehouseItemMissing,
        style: const TextStyle(color: AppColors.textMuted, height: 1.4),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const SizedBox(height: 12),
          Text(
            text.warehouseItemStock(
              items[index].productName,
              items[index].quantity,
            ),
            style: const TextStyle(fontWeight: FontWeight.w800, height: 1.35),
          ),
          const SizedBox(height: 4),
          Text(
            text.warehouseBoxCount(items[index].boxCount),
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          for (final box in items[index].boxes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.backgroundLift,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Text(text.warehouseBoxContent(box.code, box.quantity)),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
