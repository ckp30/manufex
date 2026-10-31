import 'package:flutter/material.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/subscription/onboarding_forms.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_messages.dart';
import 'package:manufex/subscription/product_home.dart';
import 'package:manufex/subscription/studio/studio_analytics_page.dart';
import 'package:manufex/subscription/studio/studio_company_page.dart';
import 'package:manufex/subscription/studio/studio_dashboard.dart';
import 'package:manufex/subscription/studio/studio_downloads_page.dart';
import 'package:manufex/subscription/studio/studio_employees_page.dart';
import 'package:manufex/subscription/studio/studio_nav.dart';
import 'package:manufex/subscription/studio/studio_payment_page.dart';
import 'package:manufex/subscription/studio/studio_plan_page.dart';

class StudioShell extends StatelessWidget {
  const StudioShell({
    required this.portal,
    this.blockedAppAccess = false,
    super.key,
  });

  final PortalController portal;
  final bool blockedAppAccess;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    _StudioSidebar(portal: portal, compact: false)
                  else
                    _StudioSidebar(portal: portal, compact: true),
                  Expanded(
                    child: Column(
                      children: [
                        _StudioTopBar(
                          portal: portal,
                          showMenu: !wide,
                          onOpenMenu: () => _openDrawer(context),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                            children: [
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1080,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (blockedAppAccess) ...[
                                        const WebAppBlockedBanner(),
                                        const SizedBox(height: 20),
                                      ],
                                      if (portal.error != null) ...[
                                        Text(
                                          portalErrorText(portal.error!),
                                          style: const TextStyle(
                                            color: AppColors.rose,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                      ],
                                      AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        switchInCurve: Curves.easeOutCubic,
                                        switchOutCurve: Curves.easeInCubic,
                                        transitionBuilder: (child, animation) {
                                          final offset = Tween<Offset>(
                                            begin: const Offset(0.03, 0),
                                            end: Offset.zero,
                                          ).animate(animation);
                                          return FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position: offset,
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: KeyedSubtree(
                                          key: ValueKey(portal.section),
                                          child: _sectionBody(portal),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openDrawer(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in studioNavItemsFor(portal))
                  ListTile(
                    leading: Icon(
                      item.icon,
                      color: portal.section == item.section
                          ? AppColors.mint
                          : AppColors.textMuted,
                    ),
                    title: Text(
                      item.label,
                      style: TextStyle(
                        color: portal.section == item.section
                            ? AppColors.mint
                            : AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () {
                      portal.openStudio(item.section);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _sectionBody(PortalController portal) {
  return switch (portal.section) {
    StudioSection.dashboard => StudioDashboardPage(portal: portal),
    StudioSection.analytics => StudioAnalyticsPage(portal: portal),
    StudioSection.employees => StudioEmployeesPage(portal: portal),
    StudioSection.plan => StudioPlanPage(portal: portal),
    StudioSection.company => StudioCompanyPage(portal: portal),
    StudioSection.payment => StudioPaymentPage(portal: portal),
    StudioSection.downloads => StudioDownloadsPage(portal: portal),
  };
}

class _StudioTopBar extends StatelessWidget {
  const _StudioTopBar({
    required this.portal,
    required this.showMenu,
    required this.onOpenMenu,
  });

  final PortalController portal;
  final bool showMenu;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
      child: Row(
        children: [
          if (showMenu)
            IconButton(
              onPressed: onOpenMenu,
              icon: const Icon(Icons.menu_rounded),
              color: AppColors.text,
              tooltip: 'Menu',
            ),
          Expanded(
            child: Text(
              studioSectionTitle(portal.section),
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (portal.signedIn) ...[
            ProfileIcon(account: portal.account),
            const SizedBox(width: 4),
          ],
          TextButton(
            onPressed: portal.busy ? null : portal.signOut,
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _StudioSidebar extends StatelessWidget {
  const _StudioSidebar({required this.portal, required this.compact});

  final PortalController portal;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = compact ? 76.0 : 248.0;
    final plan = portal.plan;
    final cap = plan?.maxEmployees;
    final quota = cap == null
        ? '${portal.employees.length}'
        : '${portal.employees.length}/$cap';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: width,
      margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 12 : 16,
              18,
              compact ? 12 : 16,
              12,
            ),
            child: compact
                ? const SizedBox(
                    width: 32,
                    height: 32,
                    child: BoxMark(margin: 0, atmosphere: false),
                  )
                : const Row(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: BoxMark(margin: 0, atmosphere: false),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Manufex Studio',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final item in studioNavItemsFor(portal))
                  _NavTile(
                    item: item,
                    selected: portal.section == item.section,
                    compact: compact,
                    onTap: () => portal.openStudio(item.section),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 8 : 14,
              8,
              compact ? 8 : 14,
              16,
            ),
            child: Material(
              color: AppColors.backgroundLift,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 12,
                  vertical: 12,
                ),
                child: compact
                    ? Column(
                        children: [
                          const Icon(
                            Icons.groups_outlined,
                            color: AppColors.mint,
                            size: 18,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            quota,
                            style: const TextStyle(
                              color: AppColors.mint,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan?.name ?? 'Paket',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kuota karyawan $quota',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final StudioNavItem item;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 0 : 12,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.mintDim : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: compact
                ? Center(
                    child: Icon(
                      item.icon,
                      color: selected ? AppColors.mint : AppColors.textMuted,
                    ),
                  )
                : Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 3,
                        height: 18,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.mint : Colors.transparent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        item.icon,
                        size: 20,
                        color: selected ? AppColors.mint : AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            color: selected
                                ? AppColors.mint
                                : AppColors.textMuted,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
