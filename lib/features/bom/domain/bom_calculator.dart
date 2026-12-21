import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_rules.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

class BomNode {
  const BomNode({
    required this.itemId,
    required this.code,
    required this.name,
    required this.level,
    required this.phase,
    required this.gross,
    required this.uomCode,
    required this.role,
    required this.children,
  });

  final String itemId;
  final String code;
  final String name;
  final int level;
  final String phase;
  final ScaledQuantity gross;
  final String uomCode;

  /// `purchased` is stocked. `exploded` follows another active recipe.
  /// `phantom` is only a heading for lines written under it.
  final String role;
  final List<BomNode> children;
}

class BomNeed {
  const BomNeed({
    required this.itemId,
    required this.code,
    required this.name,
    required this.quantity,
    required this.uomCode,
  });

  final String itemId;
  final String code;
  final String name;

  /// Quantity in the component's inventory unit, scrap included.
  final ScaledQuantity quantity;
  final String uomCode;
}

class BomShortage {
  const BomShortage({
    required this.itemId,
    required this.code,
    required this.name,
    required this.requiredQuantity,
    required this.onHand,
    required this.short,
    required this.uomCode,
  });

  final String itemId;
  final String code;
  final String name;
  final ScaledQuantity requiredQuantity;
  final ScaledQuantity onHand;
  final ScaledQuantity short;
  final String uomCode;
}

class BomResult {
  const BomResult({
    required this.tree,
    required this.needs,
    required this.issues,
    required this.warnings,
    this.shortages = const [],
  });

  final List<BomNode> tree;
  final List<BomNeed> needs;
  final List<BomIssue> issues;
  final List<BomWarning> warnings;
  final List<BomShortage> shortages;

  bool get ok => issues.isEmpty;

  factory BomResult.failed(BomIssue issue) {
    return BomResult(
      tree: const [],
      needs: const [],
      issues: [issue],
      warnings: const [],
    );
  }
}

/// Expands a recipe into the materials that must be issued.
///
/// Every line quantity is the amount required for the recipe base quantity,
/// including lines nested by level in the same document. Scrap on a line
/// increases that line before a sub-assembly recipe is expanded. A released
/// sub-assembly recipe is expanded instead of being purchased. The same
/// material is summed once, in its inventory unit.
abstract final class BomCalculator {
  static BomResult run({
    required BillOfMaterials recipe,
    required ScaledQuantity orderQuantity,
    required String orderUomId,
    required BomSnapshot snapshot,
  }) {
    if (orderQuantity.isNegative) {
      return BomResult.failed(const BomIssue('order_quantity_invalid'));
    }
    if (!recipe.baseQuantity.isPositive) {
      return BomResult.failed(const BomIssue('base_quantity_invalid'));
    }
    final orderUnit = snapshot.unit(orderUomId);
    final baseUnit = snapshot.unit(recipe.baseUomId);
    if (orderUnit == null || baseUnit == null) {
      return BomResult.failed(const BomIssue('order_uom_missing'));
    }
    if (orderUnit.dimension != baseUnit.dimension) {
      return BomResult.failed(const BomIssue('order_uom_mismatch'));
    }

    final structure = BomRules.bom(
      recipe: recipe,
      snapshot: snapshot,
    ).where((issue) => _blocksPlanning(issue.code)).toList(growable: false);
    if (structure.isNotEmpty) {
      return BomResult(
        tree: const [],
        needs: const [],
        issues: structure,
        warnings: const [],
      );
    }

    try {
      final orderInBase = orderQuantity.convert(
        fromFactor: orderUnit.factorToBase,
        toFactor: baseUnit.factorToBase,
      );
      final scale = orderInBase / recipe.baseQuantity;
      final warnings = <BomWarning>[];
      final totals = <String, ScaledQuantity>{};
      final stack = <String>{};
      final tree = _walk(
        recipe: recipe,
        scale: scale,
        parentLevel: 0,
        snapshot: snapshot,
        stack: stack,
        totals: totals,
        warnings: warnings,
      );
      final needs = <BomNeed>[];
      for (final entry in totals.entries) {
        final item = snapshot.item(entry.key);
        final unit = item == null ? null : snapshot.unit(item.baseUomId);
        if (item == null || unit == null) {
          return BomResult.failed(
            BomIssue('line_item_missing', subject: entry.key),
          );
        }
        needs.add(
          BomNeed(
            itemId: item.id,
            code: item.code,
            name: item.name,
            quantity: entry.value,
            uomCode: unit.code,
          ),
        );
      }
      needs.sort((a, b) => a.code.compareTo(b.code));
      final shortages = <BomShortage>[];
      for (final need in needs) {
        final item = snapshot.item(need.itemId);
        if (item == null) continue;
        if (need.quantity.compareTo(item.stock) <= 0) continue;
        shortages.add(
          BomShortage(
            itemId: item.id,
            code: item.code,
            name: item.name,
            requiredQuantity: need.quantity,
            onHand: item.stock,
            short: need.quantity - item.stock,
            uomCode: need.uomCode,
          ),
        );
      }
      return BomResult(
        tree: tree,
        needs: needs,
        issues: const [],
        warnings: _uniqueWarnings(warnings),
        shortages: shortages,
      );
    } on QuantityOverflow {
      return BomResult.failed(const BomIssue('quantity_overflow'));
    } on _DataBreak catch (error) {
      return BomResult.failed(BomIssue(error.code, subject: error.subject));
    } on _CycleBreak {
      return BomResult.failed(const BomIssue('cycle'));
    }
  }

  static bool _blocksPlanning(String code) {
    return const {
      'base_quantity_invalid',
      'base_uom_missing',
      'base_uom_mismatch',
      'line_item_missing',
      'line_item_inactive',
      'line_item_is_parent',
      'line_quantity_invalid',
      'line_uom_missing',
      'line_uom_mismatch',
      'line_level_invalid',
      'line_scrap_invalid',
      'inline_and_nested',
      'cycle',
    }.contains(code);
  }

  static List<BomWarning> _uniqueWarnings(List<BomWarning> warnings) {
    final seen = <String>{};
    return warnings
        .where((warning) => seen.add('${warning.code}|${warning.subject}'))
        .toList(growable: false);
  }

  static List<BomNode> _walk({
    required BillOfMaterials recipe,
    required ScaledQuantity scale,
    required int parentLevel,
    required BomSnapshot snapshot,
    required Set<String> stack,
    required Map<String, ScaledQuantity> totals,
    required List<BomWarning> warnings,
  }) {
    if (!stack.add(recipe.assemblyId)) {
      throw const _CycleBreak();
    }
    final nodes = <BomNode>[];
    for (final node in indentLines(recipe.lines)) {
      final built = _visit(
        node: node,
        recipe: recipe,
        scale: scale,
        parentLevel: parentLevel,
        snapshot: snapshot,
        stack: stack,
        totals: totals,
        warnings: warnings,
      );
      if (built != null) nodes.add(built);
    }
    stack.remove(recipe.assemblyId);
    return nodes;
  }

  static BomNode? _visit({
    required LineNode node,
    required BillOfMaterials recipe,
    required ScaledQuantity scale,
    required int parentLevel,
    required BomSnapshot snapshot,
    required Set<String> stack,
    required Map<String, ScaledQuantity> totals,
    required List<BomWarning> warnings,
  }) {
    final line = node.line;
    final item = snapshot.item(line.itemId);
    final unit = item == null ? null : snapshot.unit(line.uomId);
    final stock = item == null ? null : snapshot.unit(item.baseUomId);
    if (item == null || unit == null || stock == null) {
      throw const _DataBreak('line_item_missing');
    }
    if (unit.dimension != stock.dimension) {
      throw _DataBreak('line_uom_mismatch', item.code);
    }

    final net = line.quantity * scale;
    final gross = net.withScrap(line.scrapPercent);
    final displayLevel = parentLevel + line.level;
    final nested = snapshot.activeFor(item.id);
    if (snapshot.hasSeveralActive(item.id)) {
      warnings.add(BomWarning('multiple_active', subject: item.code));
    }

    if (nested != null) {
      final nestedUnit = snapshot.unit(nested.baseUomId);
      if (nestedUnit == null || nestedUnit.dimension != unit.dimension) {
        throw _DataBreak('base_uom_mismatch', item.code);
      }
      if (!nested.baseQuantity.isPositive) {
        throw _DataBreak('base_quantity_invalid', item.code);
      }
      final need = gross.convert(
        fromFactor: unit.factorToBase,
        toFactor: nestedUnit.factorToBase,
      );
      final childScale = need / nested.baseQuantity;
      final children = _guardWalk(
        recipe: nested,
        scale: childScale,
        parentLevel: displayLevel,
        snapshot: snapshot,
        stack: stack,
        totals: totals,
        warnings: warnings,
        subject: item.code,
      );
      return BomNode(
        itemId: item.id,
        code: item.code,
        name: item.name,
        level: displayLevel,
        phase: line.phase.trim(),
        gross: gross,
        uomCode: unit.code,
        role: 'exploded',
        children: children,
      );
    }

    if (node.children.isNotEmpty) {
      final children = <BomNode>[];
      for (final child in node.children) {
        final built = _visit(
          node: child,
          recipe: recipe,
          scale: scale,
          parentLevel: parentLevel,
          snapshot: snapshot,
          stack: stack,
          totals: totals,
          warnings: warnings,
        );
        if (built != null) children.add(built);
      }
      return BomNode(
        itemId: item.id,
        code: item.code,
        name: item.name,
        level: displayLevel,
        phase: line.phase.trim(),
        gross: gross,
        uomCode: unit.code,
        role: 'phantom',
        children: children,
      );
    }

    if (snapshot.draftFor(item.id) != null) {
      warnings.add(BomWarning('draft_not_exploded', subject: item.code));
    }
    final stockQty = gross.convert(
      fromFactor: unit.factorToBase,
      toFactor: stock.factorToBase,
    );
    totals.update(
      item.id,
      (current) => current + stockQty,
      ifAbsent: () => stockQty,
    );
    return BomNode(
      itemId: item.id,
      code: item.code,
      name: item.name,
      level: displayLevel,
      phase: line.phase.trim(),
      gross: gross,
      uomCode: unit.code,
      role: 'purchased',
      children: const [],
    );
  }

  static List<BomNode> _guardWalk({
    required BillOfMaterials recipe,
    required ScaledQuantity scale,
    required int parentLevel,
    required BomSnapshot snapshot,
    required Set<String> stack,
    required Map<String, ScaledQuantity> totals,
    required List<BomWarning> warnings,
    required String subject,
  }) {
    try {
      return _walk(
        recipe: recipe,
        scale: scale,
        parentLevel: parentLevel,
        snapshot: snapshot,
        stack: stack,
        totals: totals,
        warnings: warnings,
      );
    } on _CycleBreak {
      throw _DataBreak('cycle', subject);
    }
  }
}

class _CycleBreak implements Exception {
  const _CycleBreak();
}

class _DataBreak implements Exception {
  const _DataBreak(this.code, [this.subject = '']);

  final String code;
  final String subject;
}
