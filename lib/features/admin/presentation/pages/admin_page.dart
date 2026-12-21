import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_catalog_panel.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_label_template_panel.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_shortage_panel.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_audit_panel.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_work_order_panel.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/presentation/bom_admin_section.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/data/services/product_report_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/catalog/presentation/widgets/box_content_history.dart';
import 'package:manufex/features/catalog/presentation/widgets/product_report_panel.dart';
import 'package:manufex/features/catalog/presentation/widgets/reject_history_list.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';
import 'package:manufex/features/production/domain/work_order_shortage.dart';

enum AdminSection {
  workOrders,
  shortages,
  catalog,
  formula,
  history,
  label,
  audit,
}

/// Admin home. Create work orders for production, and manage catalog products.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _catalog = sl<CatalogService>();
  final _reports = sl<ProductReportService>();
  final _scans = sl<RejectScanLocalService>();
  final _orders = sl<WorkOrderAdminService>();
  late List<CatalogProduct> _products = _catalog.list();
  late ProductReport _report = _reports.build();
  late List<BoxContentEntry> _contents = _reports.boxContents();
  late List<RejectScanModel> _rejects = _scans.newestFirst();
  late List<WorkOrderShortage> _shortages = _orders.shortages();
  var _section = AdminSection.workOrders;
  var _reloadTick = 0;
  late final List<StreamSubscription<dynamic>> _changes;
  final _sectionKey = GlobalKey();
  final _addKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _changes = [
      _catalog.changes.listen((_) => _reload()),
      sl<ProductionBoxLocalService>().watch().listen((_) => _reload()),
      sl<WorkOrderLocalService>().watch().listen((_) => _reload()),
      sl<RejectScanLocalService>().watch().listen((_) => _reload()),
      if (sl.isRegistered<BomDirectory>())
        sl<BomDirectory>().changes.listen((_) => _reload()),
    ];
    unawaited(_refresh());
  }

  @override
  void dispose() {
    for (final subscription in _changes) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  Future<void> _refresh() async {
    await sl<SupabaseCrudSync>().sync();
    if (!mounted) return;
    setState(() {
      _readLocal();
      _reloadTick++;
    });
  }

  void _reload() {
    if (!mounted) return;
    setState(_readLocal);
  }

  void _readLocal() {
    _products = _catalog.list();
    _report = _reports.build();
    _contents = _reports.boxContents();
    _rejects = _scans.newestFirst();
    _shortages = _orders.shortages();
  }

  Future<void> _confirmDelete(CatalogProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppStrings.of(context).deleteProduct),
          content: Text(AppStrings.of(context).deleteProductBody(product.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(AppStrings.of(context).cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                backgroundColor: AppColors.rose,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(AppStrings.of(context).delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    try {
      await _catalog.delete(product.id);
      _reload();
    } on CacheException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).phrase(error.message))),
      );
    }
  }

  Future<void> _edit({CatalogProduct? product}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AdminProductDialog(product: product, catalog: _catalog),
    );
    if (saved ?? false) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final registered = _products
        .where((product) => product.isRegistered)
        .length;
    final unregistered = _products.length - registered;
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(text.admin),
          actions: const [ProfileAppBarAction()],
        ),
        floatingActionButton: _section == AdminSection.catalog
            ? FloatingActionButton.extended(
                key: _addKey,
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(text.addProduct),
              )
            : null,
        body: RefreshIndicator(
          color: AppColors.indigo,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              RolePageGuide(
                role: UserRole.admin,
                route: AppRoutes.catalog,
                steps: [
                  CoachmarkStep(
                    title: 'Pilih section',
                    body: 'Pilih area kerja admin: produk, WO, stok, dll.',
                    key: _sectionKey,
                  ),
                  CoachmarkStep(
                    title: 'Kelola data',
                    body: 'Tambah/edit master produk/barcode dan data pendukung sesuai section.',
                    key: _addKey,
                    onActivate: () async {
                      if (_section != AdminSection.catalog) {
                        setState(() => _section = AdminSection.catalog);
                      }
                    },
                  ),
                ],
              ),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final user = state is AuthAuthenticated ? state.user : null;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.indigo.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.indigoDim,
                          child: Text(user?.initials ?? 'A'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? text.admin,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                text.createWorkOrdersHint,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              KeyedSubtree(
                key: _sectionKey,
                child: _SectionBar(
                  selected: _section,
                  onSelected: (section) => setState(() => _section = section),
                ),
              ),
              const SizedBox(height: 16),
              switch (_section) {
                AdminSection.workOrders => AdminWorkOrderPanel(
                  reloadTick: _reloadTick,
                ),
                AdminSection.shortages => AdminShortagePanel(rows: _shortages),
                AdminSection.formula => const BomAdminSection(),
                AdminSection.catalog => AdminCatalogPanel(
                  registered: registered,
                  unregistered: unregistered,
                  products: _products,
                  onEdit: (product) => _edit(product: product),
                  onDelete: _confirmDelete,
                ),
                AdminSection.history => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductReportPanel(report: _report),
                    const SizedBox(height: 20),
                    BoxContentHistory(entries: _contents),
                    const SizedBox(height: 20),
                    RejectHistoryList(scans: _rejects),
                  ],
                ),
                AdminSection.label => const AdminLabelTemplatePanel(),
                AdminSection.audit =>
                  sl.isRegistered<AuditLogService>()
                      ? const AdminAuditPanel()
                      : const SizedBox.shrink(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.selected, required this.onSelected});

  final AdminSection selected;
  final ValueChanged<AdminSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final section in AdminSection.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(_label(text, section)),
                selected: selected == section,
                showCheckmark: false,
                selectedColor: AppColors.mintDim,
                labelStyle: TextStyle(
                  color: selected == section ? AppColors.mint : AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => onSelected(section),
              ),
            ),
        ],
      ),
    );
  }

  String _label(AppStrings text, AdminSection section) {
    return switch (section) {
      AdminSection.workOrders => text.workOrders,
      AdminSection.shortages => text.shortages,
      AdminSection.catalog => text.catalog,
      AdminSection.formula => text.formula,
      AdminSection.history => text.history,
      AdminSection.label => text.labelTemplate,
      AdminSection.audit => 'Audit',
    };
  }
}
