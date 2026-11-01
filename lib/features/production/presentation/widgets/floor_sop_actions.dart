import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class FloorSopActions extends StatefulWidget {
  const FloorSopActions({required this.view, super.key});

  final ProductionView view;

  @override
  State<FloorSopActions> createState() => _FloorSopActionsState();
}

class _FloorSopActionsState extends State<FloorSopActions> {
  final _item = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _downtimeReason = TextEditingController(text: 'Breakdown');
  final _downtimeMinutes = TextEditingController(text: '15');
  final _scrapQty = TextEditingController(text: '1');
  final _scrapReason = TextEditingController(text: 'Defect');
  String? _message;

  @override
  void dispose() {
    _item.dispose();
    _qty.dispose();
    _downtimeReason.dispose();
    _downtimeMinutes.dispose();
    _scrapQty.dispose();
    _scrapReason.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    context.read<ProductionBloc>().add(const ProductionStarted());
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _message = null);
    try {
      await action();
      await _refresh();
      setState(() => _message = 'Saved');
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    } on CapacityException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _confirmComplete(
    ProductionFloorService floor,
    String workOrderId,
  ) async {
    final order = widget.view.workOrder;
    if (order == null || !widget.view.targetMet) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutup work order?'),
        content: Text(
          'WO ${order.woNumber} sudah mencapai target '
          '${widget.view.producedQuantity}/${order.targetQuantity}.\n\n'
          'Tindakan ini menutup WO secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, tutup WO'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => floor.completeWorkOrder(workOrderId));
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.view.workOrder;
    final events = sl<FloorEventsService>();
    final floor = sl<ProductionFloorService>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SopChecklistCard(role: UserRole.operator),
        const SizedBox(height: 12),
        if (order != null) ...[
          Text(
            'WO ${order.woNumber} · ${order.status.storageValue}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: order.status.canStart
                  ? () => _run(() async {
                      await floor.startWorkOrder(order.id);
                    })
                  : null,
              child: const Text('Start WO'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.view.targetMet
                ? 'Target tercapai (${widget.view.producedQuantity}/'
                    '${order.targetQuantity}). WO bisa ditutup.'
                : 'Progress ${widget.view.producedQuantity}/'
                    '${order.targetQuantity}. Complete terkunci sampai target '
                    'terpenuhi (juga tertutup otomatis saat scan terakhir).',
            style: TextStyle(
              fontSize: 12,
              color: widget.view.targetMet
                  ? AppColors.mint
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: order.status != WorkOrderStatus.closed &&
                      widget.view.targetMet
                  ? () => _confirmComplete(floor, order.id)
                  : null,
              child: const Text('Complete WO'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _item,
            decoration: const InputDecoration(labelText: 'Material issue item'),
          ),
          TextField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Issue qty'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _run(() async {
                await events.issueMaterial(
                  workOrderId: order.id,
                  itemName: _item.text,
                  quantity: double.tryParse(_qty.text.trim()) ?? 0,
                );
              }),
              child: const Text('Issue material'),
            ),
          ),
          TextField(
            controller: _downtimeReason,
            decoration: const InputDecoration(labelText: 'Downtime reason'),
          ),
          TextField(
            controller: _downtimeMinutes,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Minutes'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _run(() async {
                await events.logDowntime(
                  workOrderId: order.id,
                  reason: _downtimeReason.text,
                  minutes: int.tryParse(_downtimeMinutes.text.trim()) ?? 0,
                );
              }),
              child: const Text('Log downtime'),
            ),
          ),
          TextField(
            controller: _scrapQty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Scrap qty'),
          ),
          TextField(
            controller: _scrapReason,
            decoration: const InputDecoration(labelText: 'Scrap reason'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _run(() async {
                await events.logScrap(
                  workOrderId: order.id,
                  quantity: int.tryParse(_scrapQty.text.trim()) ?? 0,
                  reason: _scrapReason.text,
                );
              }),
              child: const Text('Log scrap'),
            ),
          ),
          Text(
            'Scrap total: ${events.totalScrap(workOrderId: order.id)} · '
            'Downtime: ${events.totalDowntimeMinutes(workOrderId: order.id)} min · '
            'OEE avail proxy: ${(events.availabilityProxy(plannedMinutes: 480) * 100).toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: const TextStyle(color: AppColors.mint)),
        ],
      ],
    );
  }
}
