import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/packaging_search_dropdown.dart';

class ProductionSelectors extends StatelessWidget {
  const ProductionSelectors({required this.view, super.key});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetectedWorkOrder(view: view),
        const SizedBox(height: 12),
        PackagingCapacityDropdown(view: view),
      ],
    );
  }
}

/// Shows the work order chosen by the last barcode. The operator does not
/// pick it: mixed product on the line switches the order on the next scan.
class _DetectedWorkOrder extends StatelessWidget {
  const _DetectedWorkOrder({required this.view});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final order = view.workOrder;
    final label = order == null
        ? text.waitingForBarcode
        : '${order.woNumber} · ${order.productName}'
              '${order.barcode.isEmpty ? '' : ' · ${order.barcode}'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: InputDecoration(
            labelText: text.workOrder,
            prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          text.workOrderDetected,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
      ],
    );
  }
}
