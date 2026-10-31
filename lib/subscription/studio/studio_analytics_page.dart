import 'package:flutter/material.dart';
import 'package:manufex/app/branding/manufex_loading.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/studio/studio_insights_agent_panel.dart';

class StudioAnalyticsPage extends StatefulWidget {
  const StudioAnalyticsPage({required this.portal, super.key});

  final PortalController portal;

  @override
  State<StudioAnalyticsPage> createState() => _StudioAnalyticsPageState();
}

class _StudioAnalyticsPageState extends State<StudioAnalyticsPage> {
  @override
  void initState() {
    super.initState();
    widget.portal.loadProductionTracking();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    final snapshot = portal.productionTracking;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ANALISIS PRODUKSI',
                    style: TextStyle(
                      color: AppColors.mint,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tracking lantai',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'KPI work order, box, reject, dan gudang dari data yang tersinkron ke cloud.',
                    style: TextStyle(color: AppColors.textMuted, height: 1.4),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: portal.productionTrackingBusy
                  ? null
                  : () => portal.loadProductionTracking(force: true),
              icon: portal.productionTrackingBusy
                  ? const ManufexLoading(size: ManufexLoadingSize.compact)
                  : const Icon(Icons.refresh_rounded),
              color: AppColors.mint,
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (portal.productionTrackingError != null) ...[
          Text(
            portal.productionTrackingError!,
            style: const TextStyle(color: AppColors.rose),
          ),
          const SizedBox(height: 16),
        ],
        if (portal.productionTrackingBusy && snapshot == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: ManufexLoading(
                size: ManufexLoadingSize.medium,
                label: 'Memuat analisis…',
              ),
            ),
          )
        else if (snapshot == null)
          const _EmptyAnalytics()
        else ...[
          _KpiGrid(snapshot: snapshot),
          const SizedBox(height: 20),
          StudioInsightsAgentPanel(snapshot: snapshot),
          const SizedBox(height: 24),
          _OrdersPanel(snapshot: snapshot),
          const SizedBox(height: 20),
          _RecentBoxesPanel(snapshot: snapshot),
        ],
      ],
    );
  }
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Belum ada snapshot produksi. Setelah operator sync di aplikasi lantai, muat ulang halaman ini.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.snapshot});

  final ProductionTrackingSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final pct = (snapshot.dailyProgress * 100).round();
    final cards = [
      _KpiCard(
        label: 'WO aktif / tutup',
        value: '${snapshot.activeWorkOrders} / ${snapshot.closedWorkOrders}',
        detail: '${snapshot.dailyOrderCount} WO dihitung hari ini',
        icon: Icons.assignment_outlined,
      ),
      _KpiCard(
        label: 'Progress harian',
        value: '$pct%',
        detail:
            '${snapshot.dailyProducedQuantity} / ${snapshot.dailyTargetQuantity} unit',
        icon: Icons.speed_outlined,
      ),
      _KpiCard(
        label: 'Pipeline box',
        value:
            '${snapshot.openBoxes + snapshot.inTransitBoxes + snapshot.completedBoxes}',
        detail:
            'Buka ${snapshot.openBoxes} · Transit ${snapshot.inTransitBoxes} · Selesai ${snapshot.completedBoxes}',
        icon: Icons.inventory_2_outlined,
      ),
      _KpiCard(
        label: 'Reject & gudang',
        value: '${snapshot.rejectUnits}',
        detail:
            'Repair ${snapshot.repairWaiting}/${snapshot.repairing}/${snapshot.repairDone} · Gudang ${snapshot.warehouseReceivedUnits}',
        icon: Icons.report_gmailerrorred_outlined,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (wide) {
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final card in cards)
                SizedBox(width: (constraints.maxWidth - 14) / 2, child: card),
            ],
          );
        }
        return Column(
          children: [
            for (final card in cards) ...[card, const SizedBox(height: 12)],
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.mintDim,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.mint),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: AppColors.textFaint,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersPanel extends StatelessWidget {
  const _OrdersPanel({required this.snapshot});

  final ProductionTrackingSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Progress work order',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            if (snapshot.orders.isEmpty)
              const Text(
                'Belum ada work order tersinkron.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else
              for (final order in snapshot.orders.take(12)) ...[
                _OrderRow(order: order),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final WorkOrderProgress order;

  @override
  Widget build(BuildContext context) {
    final closed = order.status == WorkOrderStatus.closed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${order.woNumber} · ${order.productName}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              closed ? 'Selesai' : '${(order.progress * 100).round()}%',
              style: TextStyle(
                color: closed ? AppColors.textFaint : AppColors.mint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: order.progress.clamp(0, 1),
            minHeight: 6,
            backgroundColor: AppColors.border,
            color: AppColors.mint,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${order.producedQuantity} / ${order.targetQuantity} unit',
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
      ],
    );
  }
}

class _RecentBoxesPanel extends StatelessWidget {
  const _RecentBoxesPanel({required this.snapshot});

  final ProductionTrackingSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Box terbaru',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            if (snapshot.recentBoxes.isEmpty)
              const Text(
                'Belum ada box tersinkron.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else
              for (final box in snapshot.recentBoxes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${box.boxNumber} · ${box.woNumber}',
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${box.quantity} · ${box.statusLabel}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
