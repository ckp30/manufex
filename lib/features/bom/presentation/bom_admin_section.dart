import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/data/services/company_field_store.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/genui/formula_genui_panel.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_widgets.dart';

class BomAdminSection extends StatefulWidget {
  const BomAdminSection({this.directory, this.field, super.key});

  final BomDirectory? directory;
  final CompanyFieldStore? field;

  @override
  State<BomAdminSection> createState() => _BomAdminSectionState();
}

class _BomAdminSectionState extends State<BomAdminSection> {
  late final BomDirectory _directory = widget.directory ?? sl<BomDirectory>();
  late final CompanyFieldStore _field =
      widget.field ??
      (sl.isRegistered<CompanyFieldStore>()
          ? sl<CompanyFieldStore>()
          : CompanyFieldStore());
  late var _sector = _field.read();
  BomStatus? _status;
  List<BillOfMaterials> _recipes = const [];
  List<InventoryItem> _items = const [];
  StreamSubscription<void>? _changes;

  @override
  void initState() {
    super.initState();
    _changes = _directory.changes.listen((_) => _read());
    unawaited(_open());
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  Future<void> _open() async {
    await _directory.ensureStandardUnits();
    if (!mounted) return;
    _read();
  }

  void _read() {
    if (!mounted) return;
    setState(() {
      _recipes = _directory.boms();
      _items = _directory.items();
    });
  }

  String _parentLabel(BillOfMaterials recipe) {
    if (recipe.parentCatalogId.isNotEmpty && sl.isRegistered<CatalogService>()) {
      for (final product in sl<CatalogService>().list()) {
        if (product.id == recipe.parentCatalogId) return product.name;
      }
    }
    final item = _item(recipe.parentItemId);
    if (item == null) return recipe.assemblyId;
    return '${item.code} · ${item.name}';
  }

  InventoryItem? _item(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _openEditor({String? id}) async {
    final location = id == null
        ? AppRoutes.bomEditor
        : '${AppRoutes.bomEditor}?id=${Uri.encodeQueryComponent(id)}';
    await context.push(location);
    _read();
  }

  Future<void> _deleteRecipe(BillOfMaterials recipe) async {
    final copy = BomCopy.of(context);
    final confirmed = await _confirm(copy.deleteFormula, recipe.code);
    if (!confirmed || !mounted) return;
    try {
      await _directory.deleteBom(recipe.id);
    } on CacheException catch (error) {
      _show(copy.issue(BomIssue(error.message)));
    }
  }

  Future<bool> _confirm(String title, String body) async {
    final copy = BomCopy.of(context);
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(copy.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(copy.delete),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _setSector(ManufacturingSector sector) async {
    await _field.save(sector);
    if (!mounted) return;
    setState(() => _sector = sector);
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.intro,
          style: const TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 16),
        ProductionFieldPicker(value: _sector, onChanged: _setSector),
        const SizedBox(height: 8),
        Text(
          copy.sectorHint(_sector),
          style: const TextStyle(color: AppColors.textMuted, height: 1.35),
        ),
        const SizedBox(height: 16),
        FormulaGenUiPanel(directory: _directory),
        const SizedBox(height: 16),
        _formulas(copy),
      ],
    );
  }

  Widget _formulas(BomCopy copy) {
    final shown = _recipes.where((recipe) {
      return _status == null || recipe.status == _status;
    }).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: Text(copy.addFormula),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(copy.all),
              selected: _status == null,
              showCheckmark: false,
              onSelected: (_) => setState(() => _status = null),
            ),
            for (final status in BomStatus.values)
              ChoiceChip(
                label: Text(copy.statusLabel(status)),
                selected: _status == status,
                showCheckmark: false,
                onSelected: (_) => setState(() => _status = status),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Text(copy.emptyFormulas, style: const TextStyle(color: AppColors.textMuted))
        else
          for (final recipe in shown) ...[
            _RecipeCard(
              recipe: recipe,
              parent: _parentLabel(recipe),
              onOpen: () => _openEditor(id: recipe.id),
              onDelete: recipe.isLocked ? null : () => _deleteRecipe(recipe),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({
    required this.recipe,
    required this.parent,
    required this.onOpen,
    required this.onDelete,
  });

  final BillOfMaterials recipe;
  final String parent;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final tone = switch (recipe.status) {
      BomStatus.draft => AppColors.amber,
      BomStatus.active => AppColors.mint,
      BomStatus.deprecated => AppColors.textFaint,
    };
    final product = parent;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: bomCard(tone: tone),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${recipe.code} · ${copy.version} ${recipe.version}',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${copy.statusLabel(recipe.status)} · ${recipe.lines.length}',
                      style: TextStyle(color: tone, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, color: AppColors.rose),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

