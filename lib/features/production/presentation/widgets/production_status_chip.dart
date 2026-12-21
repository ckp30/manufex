import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

class ProductionStatusChip extends StatelessWidget {
  const ProductionStatusChip({required this.status, super.key});

  final ProductionBoxStatus status;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final (label, color) = switch (status) {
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
    return _ToneChip(label: label, color: color);
  }
}

class WorkOrderStatusChip extends StatelessWidget {
  const WorkOrderStatusChip({required this.status, super.key});

  final WorkOrderStatus status;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final (label, color) = switch (status) {
      WorkOrderStatus.open => (
        text.indonesian ? 'Terbuka' : 'Open',
        AppColors.textMuted,
      ),
      WorkOrderStatus.pendingPlanning => (
        text.indonesian ? 'Menunggu PPIC' : 'Pending planning',
        AppColors.amber,
      ),
      WorkOrderStatus.released => (
        text.indonesian ? 'Dirilis' : 'Released',
        AppColors.indigo,
      ),
      WorkOrderStatus.inProgress => (
        text.indonesian ? 'Berjalan' : 'In progress',
        AppColors.mint,
      ),
      WorkOrderStatus.closed => (
        text.indonesian ? 'Ditutup' : 'Closed',
        AppColors.indigo,
      ),
    };
    return _ToneChip(label: label, color: color);
  }
}

class _ToneChip extends StatelessWidget {
  const _ToneChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
