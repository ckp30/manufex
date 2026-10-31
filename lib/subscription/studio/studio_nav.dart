import 'package:flutter/material.dart';
import 'package:manufex/subscription/portal_controller.dart';

class StudioNavItem {
  const StudioNavItem({
    required this.section,
    required this.label,
    required this.icon,
  });

  final StudioSection section;
  final String label;
  final IconData icon;
}

const studioNavItems = <StudioNavItem>[
  StudioNavItem(
    section: StudioSection.dashboard,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
  ),
  StudioNavItem(
    section: StudioSection.analytics,
    label: 'Analisis',
    icon: Icons.insights_outlined,
  ),
  StudioNavItem(
    section: StudioSection.employees,
    label: 'Karyawan',
    icon: Icons.groups_outlined,
  ),
  StudioNavItem(
    section: StudioSection.plan,
    label: 'Paket',
    icon: Icons.workspace_premium_outlined,
  ),
  StudioNavItem(
    section: StudioSection.company,
    label: 'Perusahaan',
    icon: Icons.apartment_outlined,
  ),
  StudioNavItem(
    section: StudioSection.payment,
    label: 'Pembayaran',
    icon: Icons.account_balance_outlined,
  ),
  StudioNavItem(
    section: StudioSection.downloads,
    label: 'Unduhan',
    icon: Icons.download_outlined,
  ),
];

/// Nav items visible for the signed-in portal role.
List<StudioNavItem> studioNavItemsFor(PortalController portal) {
  return [
    for (final item in studioNavItems)
      if (_navAllowed(portal, item.section)) item,
  ];
}

bool _navAllowed(PortalController portal, StudioSection section) {
  return switch (section) {
    StudioSection.employees || StudioSection.company => portal.canManageCompany,
    StudioSection.payment || StudioSection.plan => portal.canManageBilling,
    _ => true,
  };
}

String studioSectionTitle(StudioSection section) {
  for (final item in studioNavItems) {
    if (item.section == section) return item.label;
  }
  return 'Studio';
}
