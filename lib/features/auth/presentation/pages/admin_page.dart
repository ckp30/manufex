import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/bom/presentation/bom_admin_section.dart';
import 'package:manufex/features/auth/presentation/widgets/admin_label_template_panel.dart';
import 'package:manufex/features/auth/presentation/widgets/admin_shortage_panel.dart';
import 'package:manufex/features/auth/presentation/widgets/admin_work_order_panel.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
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

enum AdminSection { workOrders, shortages, catalog, formula, history, label }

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

  @override
  void initState() {
    super.initState();
    _changes = [
      _catalog.changes.listen((_) => _reload()),
      sl<ProductionBoxLocalService>().watch().listen((_) => _reload()),
      sl<WorkOrderLocalService>().watch().listen((_) => _reload()),
      sl<RejectScanLocalService>().watch().listen((_) => _reload()),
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
      builder: (context) => _ProductDialog(product: product, catalog: _catalog),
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
              _SectionBar(
                selected: _section,
                onSelected: (section) => setState(() => _section = section),
              ),
              const SizedBox(height: 16),
              switch (_section) {
                AdminSection.workOrders => AdminWorkOrderPanel(
                  reloadTick: _reloadTick,
                ),
                AdminSection.shortages => AdminShortagePanel(rows: _shortages),
                AdminSection.formula => const BomAdminSection(),
                AdminSection.catalog => _CatalogSection(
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
    };
  }
}

class _CatalogSection extends StatelessWidget {
  const _CatalogSection({
    required this.registered,
    required this.unregistered,
    required this.products,
    required this.onEdit,
    required this.onDelete,
  });

  final int registered;
  final int unregistered;
  final List<CatalogProduct> products;
  final ValueChanged<CatalogProduct> onEdit;
  final ValueChanged<CatalogProduct> onDelete;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _CountCard(
                label: text.registered,
                count: registered,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CountCard(
                label: text.notRegistered,
                count: unregistered,
                color: AppColors.rose,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          text.products,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              text.noProductsYet,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _ProductTile(
                product: product,
                onTap: () => onEdit(product),
                onLongPress: () => onDelete(product),
              );
            },
          ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.onTap,
    required this.onLongPress,
  });

  final CatalogProduct product;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final registered = product.isRegistered;
    final tone = registered ? AppColors.mint : AppColors.rose;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tone.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product.barcode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                registered ? text.registered : text.notRegistered,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tone,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductDialog extends StatefulWidget {
  const _ProductDialog({required this.catalog, this.product});

  final CatalogService catalog;
  final CatalogProduct? product;

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _barcode = TextEditingController(
    text: widget.product?.barcode ?? '',
  );
  late var _registered = widget.product?.isRegistered ?? true;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.catalog.save(
        id: widget.product?.id,
        name: _name.text,
        barcode: _barcode.text,
        isRegistered: _registered,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final editing = widget.product != null;
    return AlertDialog(
      title: Text(editing ? text.updateProduct : text.createProduct),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.name),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _barcode,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: text.barcode),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(text.registered),
            subtitle: Text(text.registeredScanHint(_registered)),
            value: _registered,
            onChanged: _saving
                ? null
                : (value) => setState(() => _registered = value),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              text.phrase(_error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(text.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(editing ? text.update : text.create),
        ),
      ],
    );
  }
}
