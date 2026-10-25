import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_widgets.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';

Catalog formulaCatalog({
  required BomDirectory directory,
  required List<CatalogProduct> Function() products,
}) {
  return BasicCatalogItems.asNoAssetCatalog().copyWith(
    newItems: [_formulaPreview(directory, products)],
  );
}

CatalogItem _formulaPreview(
  BomDirectory directory,
  List<CatalogProduct> Function() products,
) {
  return CatalogItem(
    name: 'FormulaPreview',
    dataSchema: S.object(
      description:
          'A production target. The app calculates material needs and shortages. Do not calculate them.',
      properties: {
        'parentName': S.string(
          description: 'Catalog product name, copied from the user message.',
        ),
        'targetQuantity': S.string(
          description: 'Work order or buyer purchase order quantity, such as 10.',
        ),
        'targetUnit': S.string(
          description: 'Unit code of the target, such as PCS or PASANG.',
        ),
        'demand': S.string(
          description: 'Either "work order" or "purchase order".',
        ),
      },
      required: ['parentName', 'targetQuantity', 'targetUnit', 'demand'],
    ),
    widgetBuilder: (itemContext) {
      final data = itemContext.data;
      if (data is! Map) return const SizedBox.shrink();
      return _FormulaPreviewCard(
        directory: directory,
        products: products(),
        parentName: _text(data['parentName']),
        targetQuantity: _text(data['targetQuantity']),
        targetUnit: _text(data['targetUnit']),
        demand: _text(data['demand']),
      );
    },
  );
}

class _FormulaPreviewCard extends StatefulWidget {
  const _FormulaPreviewCard({
    required this.directory,
    required this.products,
    required this.parentName,
    required this.targetQuantity,
    required this.targetUnit,
    required this.demand,
  });

  final BomDirectory directory;
  final List<CatalogProduct> products;
  final String parentName;
  final String targetQuantity;
  final String targetUnit;
  final String demand;

  @override
  State<_FormulaPreviewCard> createState() => _FormulaPreviewCardState();
}

class _FormulaPreviewCardState extends State<_FormulaPreviewCard> {
  var _saving = false;
  String? _saved;

  CatalogProduct? get _product {
    final needle = widget.parentName.trim().toLowerCase();
    for (final product in widget.products) {
      if (product.name.trim().toLowerCase() == needle) return product;
    }
    return null;
  }

  UnitOfMeasure? get _unit {
    final needle = widget.targetUnit.trim().toUpperCase();
    for (final unit in widget.directory.units()) {
      if (unit.code.toUpperCase() == needle || unit.id.toUpperCase() == needle) {
        return unit;
      }
    }
    return null;
  }

  BillOfMaterials? get _recipe {
    final product = _product;
    if (product == null) return null;
    BillOfMaterials? active;
    BillOfMaterials? draft;
    for (final recipe in widget.directory.boms()) {
      if (recipe.assemblyId != product.id) continue;
      if (recipe.status == BomStatus.active) {
        if (active == null || recipe.updatedAt.isAfter(active.updatedAt)) {
          active = recipe;
        }
      } else if (recipe.status == BomStatus.draft) {
        if (draft == null || recipe.updatedAt.isAfter(draft.updatedAt)) {
          draft = recipe;
        }
      }
    }
    return active ?? draft;
  }

  BomResult? _result(BillOfMaterials recipe) {
    final unit = _unit;
    final quantity = ScaledQuantity.tryParse(widget.targetQuantity);
    if (unit == null || quantity == null) return null;
    return widget.directory.preview(
      input: BomInput(
        id: recipe.id,
        code: recipe.code,
        parentItemId: recipe.parentItemId,
        parentCatalogId: recipe.parentCatalogId,
        version: recipe.version,
        baseQuantity: recipe.baseQuantity,
        baseUomId: recipe.baseUomId,
        status: recipe.status,
        notes: recipe.notes,
        lines: recipe.lines,
      ),
      orderQuantity: quantity,
      orderUomId: unit.id,
    );
  }

  String _note(BomCopy copy, CatalogProduct product, BomResult result) {
    return copy.demandNote(
      product: product.name,
      quantity: widget.targetQuantity,
      unit: widget.targetUnit,
      demand: widget.demand,
      shortages: [
        for (final gap in result.shortages)
          copy.shortageLine(
            gap.code,
            gap.short.format(decimalComma: copy.indonesian),
            gap.uomCode,
          ),
      ],
    );
  }

  Future<void> _save(String id, String note) async {
    setState(() => _saving = true);
    try {
      await widget.directory.recordDemandNote(id, note);
      if (!mounted) return;
      setState(() => _saved = note);
    } on CacheException catch (error) {
      if (!mounted) return;
      final copy = BomCopy.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copy.issue(BomIssue(error.message)))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final product = _product;
    final recipe = _recipe;
    final result = recipe == null ? null : _result(recipe);
    if (product == null || result == null || recipe == null) {
      return Text(
        product != null && recipe == null
            ? copy.formulaAssistNoRecipe
            : copy.formulaAssistInvalid,
        style: const TextStyle(color: AppColors.rose),
      );
    }
    final note = _note(copy, product, result);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: bomCard(tone: AppColors.mint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${product.name} · ${widget.targetQuantity} ${widget.targetUnit}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(widget.demand, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 8),
          if (!result.ok)
            for (final issue in result.issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  copy.issue(issue),
                  style: const TextStyle(color: AppColors.rose),
                ),
              )
          else if (result.shortages.isEmpty)
            Text(copy.formulaAssistCovered)
          else
            for (final gap in result.shortages)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  copy.shortageLine(
                    gap.code,
                    gap.short.format(decimalComma: copy.indonesian),
                    gap.uomCode,
                  ),
                  style: const TextStyle(
                    color: AppColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          if (_saved != null) ...[
            const SizedBox(height: 8),
            Text(_saved!, style: const TextStyle(color: AppColors.textMuted)),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: !result.ok || _saving || _saved != null
                ? null
                : () => _save(recipe.id, note),
            child: Text(copy.saveShortageNote),
          ),
        ],
      ),
    );
  }
}

String _text(Object? value) {
  if (value is String) return value;
  if (value is num) return value.toString();
  return '';
}
