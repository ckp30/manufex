import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/packaging_search_dropdown.dart';

class ProductionSelectors extends StatelessWidget {
  const ProductionSelectors({required this.view, super.key});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final role = authState is AuthAuthenticated ? authState.user.role : null;
    final isWaterSpider = role == UserRole.waterSpider;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWaterSpider)
          _ManualWorkOrder(view: view)
        else
          _DetectedWorkOrder(view: view),
        if (!isWaterSpider) ...[
          const SizedBox(height: 12),
          PackagingCapacityDropdown(view: view),
        ],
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

/// Manual work order picker for water spider (no barcode scan / no packaging).
class _ManualWorkOrder extends StatelessWidget {
  const _ManualWorkOrder({required this.view});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final selectedId = view.workOrder?.id;
    final items = view.workOrders
        .map(
          (order) => DropdownMenuItem<String>(
            value: order.id,
            child: Text(
              '${order.woNumber} · ${order.productName}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList();

    return DropdownButtonFormField<String>(
      key: ValueKey(selectedId),
      initialValue: selectedId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: text.workOrder,
        prefixIcon: const Icon(Icons.assignment_outlined),
      ),
      hint: Text(text.chooseWorkOrderManual),
      items: items,
      onChanged: (value) {
        if (value == null || value == selectedId) return;
        context.read<ProductionBloc>().add(ProductionWorkOrderSelected(value));
      },
    );
  }
}
