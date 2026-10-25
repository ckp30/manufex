import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';

/// Box number tinted by the product it belongs to.
class ProductBoxChip extends StatelessWidget {
  const ProductBoxChip({
    required this.productName,
    required this.boxNumber,
    super.key,
  });

  final String productName;
  final String boxNumber;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forProduct(productName);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          boxNumber,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
