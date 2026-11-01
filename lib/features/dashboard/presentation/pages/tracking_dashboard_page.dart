import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sop/sop_checklist.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Post-login landing: production KPIs, WO progress, and role workspace CTA.
class TrackingDashboardPage extends StatefulWidget {
  const TrackingDashboardPage({
    super.key,
    this.tracking,
    this.listenToLocalChanges = true,
  });

  /// Optional override for tests; defaults to the GetIt singleton.
  final ProductionTrackingService? tracking;

  /// When false, skips Hive watch subscriptions (used by widget tests).
  final bool listenToLocalChanges;

  @override
  State<TrackingDashboardPage> createState() => _TrackingDashboardPageState();
}

class _TrackingDashboardPageState extends State<TrackingDashboardPage> {
  late final ProductionTrackingService _tracking =
      widget.tracking ?? sl<ProductionTrackingService>();
  late final List<StreamSubscription<dynamic>> _changes;
  late ProductionTrackingSnapshot _snapshot = _tracking.load();

  @override
  void initState() {
    super.initState();
    if (!widget.listenToLocalChanges) {
      _changes = const [];
      return;
    }
    _changes = [
      sl<WorkOrderLocalService>().watch().listen((_) => _scheduleReload()),
      sl<ProductionBoxLocalService>().watch().listen((_) => _scheduleReload()),
      sl<RejectScanLocalService>().watch().listen((_) => _scheduleReload()),
      sl<WarehouseInboundLocalService>().watch().listen(
        (_) => _scheduleReload(),
      ),
    ];
    unawaited(_reload());
  }

  @override
  void dispose() {
    for (final subscription in _changes) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  void _scheduleReload() {
    scheduleMicrotask(_reload);
  }

  Future<void> _reload() async {
    final next = await _tracking.loadPreferRemote();
    if (!mounted) return;
    setState(() => _snapshot = next);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final auth = context.watch<AuthBloc>().state;
    final user = auth is AuthAuthenticated ? auth.user : null;

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(text.trackingDashboard),
          actions: const [ProfileAppBarAction()],
        ),
        body: RefreshIndicator(
          color: AppColors.mint,
          onRefresh: () async => _reload(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _WelcomeBanner(user: user, text: text),
              const SizedBox(height: 16),
              _DailyProgressCard(snapshot: _snapshot, text: text),
              const SizedBox(height: 12),
              _KpiGrid(snapshot: _snapshot, text: text, role: user?.role),
              if (user?.role != null) ...[
                const SizedBox(height: 16),
                SopChecklistCard(role: user!.role),
              ],
              const SizedBox(height: 16),
              if (user != null) ...[
                _WorkspaceCta(role: user.role, text: text),
                const SizedBox(height: 18),
              ],
              _SectionHeader(
                title: text.workOrderProgress,
                count: _snapshot.orders.length,
              ),
              const SizedBox(height: 10),
              if (_snapshot.orders.isEmpty)
                _EmptyNote(text.noWorkOrdersYet)
              else
                for (final order in _snapshot.orders) ...[
                  _WorkOrderTile(order: order, text: text),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 14),
              _SectionHeader(
                title: text.recentBoxes,
                count: _snapshot.recentBoxes.length,
              ),
              const SizedBox(height: 10),
              if (_snapshot.recentBoxes.isEmpty)
                _EmptyNote(text.noBoxContents)
              else
                for (final box in _snapshot.recentBoxes) ...[
                  _RecentBoxTile(box: box, text: text),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.user, required this.text});

  final User? user;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    final name = user?.name.trim();
    final greeting = (name == null || name.isEmpty)
        ? text.trackingWelcome
        : text.trackingWelcomeNamed(name);
    final role = user == null ? '' : text.roleName(user!.role);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.indigo.withValues(alpha: 0.22),
            AppColors.mint.withValues(alpha: 0.10),
            AppColors.surface.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: AppColors.mint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (role.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    role,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard({required this.snapshot, required this.text});

  final ProductionTrackingSnapshot snapshot;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    final percent = (snapshot.dailyProgress * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: AppColors.amber, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text.dailyBatch,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                text.percentReached(percent),
                style: const TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${snapshot.dailyProducedQuantity} / ${snapshot.dailyTargetQuantity} pcs',
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text.dailyBatchSubtitle(
              snapshot.dailyOrderCount,
              snapshot.dailyProducedQuantity,
            ),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: snapshot.dailyProgress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceHigh,
              color: AppColors.mint,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.snapshot,
    required this.text,
    required this.role,
  });

  final ProductionTrackingSnapshot snapshot;
  final AppStrings text;
  final UserRole? role;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _KpiSpec(
        label: text.activeOrders,
        value: '${snapshot.activeWorkOrders}',
        icon: Icons.play_circle_outline_rounded,
        accent: AppColors.mint,
        route: AppRoutes.production,
      ),
      _KpiSpec(
        label: text.closedOrders,
        value: '${snapshot.closedWorkOrders}',
        icon: Icons.check_circle_outline_rounded,
        accent: AppColors.textMuted,
        route: AppRoutes.production,
      ),
      _KpiSpec(
        label: text.openBoxes,
        value: '${snapshot.openBoxes}',
        icon: Icons.inventory_2_outlined,
        accent: AppColors.indigo,
        route: AppRoutes.production,
      ),
      _KpiSpec(
        label: text.inTransitBoxes,
        value: '${snapshot.inTransitBoxes}',
        icon: Icons.local_shipping_outlined,
        accent: AppColors.amber,
        route: AppRoutes.warehouse,
      ),
      _KpiSpec(
        label: text.completedBoxes,
        value: '${snapshot.completedBoxes}',
        icon: Icons.inventory_rounded,
        accent: AppColors.mint,
        route: AppRoutes.warehouse,
      ),
      _KpiSpec(
        label: text.warehouseReceived,
        value: '${snapshot.warehouseReceivedUnits}',
        icon: Icons.warehouse_outlined,
        accent: AppColors.mint,
        route: AppRoutes.warehouse,
      ),
      _KpiSpec(
        label: text.rejectUnits,
        value: '${snapshot.rejectUnits}',
        icon: Icons.report_gmailerrorred_outlined,
        accent: AppColors.rose,
        route: AppRoutes.quality,
      ),
      _KpiSpec(
        label: text.repairQueue,
        value:
            '${snapshot.repairWaiting + snapshot.repairing}/${snapshot.repairDone}',
        icon: Icons.build_circle_outlined,
        accent: AppColors.indigo,
        route: AppRoutes.quality,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final tile in tiles)
          _KpiTile(
            spec: tile,
            onTap: role != null && isPathAllowed(role!, tile.route)
                ? () => context.push(tile.route)
                : null,
          ),
      ],
    );
  }
}

class _KpiSpec {
  const _KpiSpec({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.route,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final String route;
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.spec, this.onTap});

  final _KpiSpec spec;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(spec.icon, color: spec.accent, size: 20),
          const Spacer(),
          Text(
            spec.value,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            spec.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
    );
  }
}

class _WorkspaceCta extends StatelessWidget {
  const _WorkspaceCta({required this.role, required this.text});

  final UserRole role;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => context.push(role.workspacePath),
      icon: Icon(_workspaceIcon(role)),
      label: Text(text.openWorkspace(role)),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.background,
      ),
    );
  }

  IconData _workspaceIcon(UserRole role) {
    return switch (role) {
      UserRole.operator => Icons.precision_manufacturing_rounded,
      UserRole.warehouseStaff => Icons.warehouse_rounded,
      UserRole.qualityControl => Icons.verified_rounded,
      UserRole.admin => Icons.admin_panel_settings_rounded,
      UserRole.inventory => Icons.inventory_rounded,
      UserRole.sales => Icons.point_of_sale_rounded,
      UserRole.ppic => Icons.calendar_month_rounded,
    };
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _WorkOrderTile extends StatelessWidget {
  const _WorkOrderTile({required this.order, required this.text});

  final WorkOrderProgress order;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    final closed = order.status == WorkOrderStatus.closed;
    final accent = closed ? AppColors.textMuted : AppColors.mint;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.woNumber} · ${order.productName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                closed ? text.closedOrder : text.openOrder,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: order.progress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceHigh,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text.orderFillLine(
              order.producedQuantity,
              order.targetQuantity,
              order.remaining,
            ),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RecentBoxTile extends StatelessWidget {
  const _RecentBoxTile({required this.box, required this.text});

  final RecentBoxProgress box;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.indigo.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.indigo,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${box.boxNumber} · ${box.woNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${box.productName} · ${box.quantity} pcs · ${text.boxStatusLabel(box.statusLabel)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text.stamp(box.updatedAt),
            style: const TextStyle(color: AppColors.textFaint, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textMuted),
      ),
    );
  }
}
