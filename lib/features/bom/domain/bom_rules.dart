import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

abstract final class BomRules {
  static final codePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9-]{1,31}$');
  static final versionPattern = RegExp(r'^\d{1,4}(\.\d{1,4}){0,2}$');

  static List<BomIssue> unit({
    required String? id,
    required String code,
    required String nameId,
    required String nameEn,
    required MeasureDimension? dimension,
    required ScaledQuantity? factor,
    required Iterable<UnitOfMeasure> existing,
    required bool inUse,
    required bool systemDefined,
  }) {
    if (systemDefined) return const [BomIssue('unit_system')];
    final issues = <BomIssue>[];
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      issues.add(const BomIssue('code_required'));
    } else if (!codePattern.hasMatch(trimmed)) {
      issues.add(const BomIssue('code_invalid'));
    } else if (_codeTaken(
      trimmed,
      id,
      existing.map((unit) => (unit.id, unit.code)),
    )) {
      issues.add(const BomIssue('code_taken'));
    }
    if (nameId.trim().isEmpty || nameEn.trim().isEmpty) {
      issues.add(const BomIssue('name_required'));
    } else if (nameId.trim().length > 80 || nameEn.trim().length > 80) {
      issues.add(const BomIssue('name_too_long'));
    }
    if (dimension == null) {
      issues.add(const BomIssue('unit_dimension_required'));
    }
    if (factor == null || !factor.isPositive) {
      issues.add(const BomIssue('unit_factor_invalid'));
    }
    if (id != null && inUse) {
      final current = existing.where((unit) => unit.id == id).firstOrNull;
      if (current != null &&
          dimension != null &&
          current.dimension != dimension) {
        issues.add(const BomIssue('unit_in_use'));
      }
    }
    return issues;
  }

  static List<BomIssue> item({
    required String? id,
    required String code,
    required String name,
    required ItemKind kind,
    required String? baseUomId,
    required String description,
    required bool active,
    required ScaledQuantity stock,
    required Map<String, UnitOfMeasure> units,
    required Iterable<InventoryItem> existing,
    required Iterable<BillOfMaterials> boms,
  }) {
    final issues = <BomIssue>[];
    final trimmedCode = code.trim();
    final trimmedName = name.trim();
    if (trimmedCode.isEmpty) {
      issues.add(const BomIssue('code_required'));
    } else if (!codePattern.hasMatch(trimmedCode)) {
      issues.add(const BomIssue('code_invalid'));
    } else if (_codeTaken(
      trimmedCode,
      id,
      existing.map((item) => (item.id, item.code)),
    )) {
      issues.add(const BomIssue('code_taken'));
    }
    if (trimmedName.isEmpty) {
      issues.add(const BomIssue('name_required'));
    } else if (trimmedName.length > 80) {
      issues.add(const BomIssue('name_too_long'));
    }
    if (stock.isNegative) issues.add(const BomIssue('stock_invalid'));
    if (description.trim().length > 200) {
      issues.add(const BomIssue('description_too_long'));
    }
    final unit = baseUomId == null ? null : units[baseUomId];
    if (baseUomId == null || baseUomId.isEmpty || unit == null) {
      issues.add(const BomIssue('item_uom_missing'));
    }
    if (id != null) {
      final referenced = boms.any(
        (bom) =>
            bom.parentItemId == id ||
            bom.lines.any((line) => line.itemId == id),
      );
      final current = existing.where((item) => item.id == id).firstOrNull;
      if (referenced && current != null) {
        if (!active) issues.add(const BomIssue('item_in_use'));
        final currentUnit = units[current.baseUomId];
        if (unit != null &&
            currentUnit != null &&
            unit.dimension != currentUnit.dimension) {
          issues.add(const BomIssue('unit_in_use'));
        }
        if (current.canBeParent && !kindCanParent(kind)) {
          final ownsBom = boms.any((bom) => bom.parentItemId == id);
          if (ownsBom) issues.add(const BomIssue('item_kind_blocked'));
        }
      }
    }
    return issues;
  }

  static bool kindCanParent(ItemKind kind) {
    return kind == ItemKind.finished || kind == ItemKind.semiFinished;
  }

  static List<BomIssue> bom({
    required BillOfMaterials recipe,
    required BomSnapshot snapshot,
  }) {
    final issues = <BomIssue>[];
    final code = recipe.code.trim();
    if (code.isEmpty) {
      issues.add(const BomIssue('code_required'));
    } else if (!codePattern.hasMatch(code)) {
      issues.add(const BomIssue('code_invalid'));
    } else if (_codeTaken(
      code,
      recipe.id,
      snapshot.boms.map((bom) => (bom.id, bom.code)),
    )) {
      issues.add(const BomIssue('code_taken'));
    }

    final parent = recipe.parentCatalogId.isNotEmpty
        ? null
        : snapshot.item(recipe.parentItemId);
    if (recipe.assemblyId.isEmpty) {
      issues.add(const BomIssue('parent_required'));
    } else if (recipe.parentCatalogId.isEmpty && parent == null) {
      issues.add(const BomIssue('parent_missing'));
    } else if (parent != null && !parent.active) {
      issues.add(BomIssue('parent_inactive', subject: parent.code));
    } else if (parent != null && !parent.canBeParent) {
      issues.add(BomIssue('parent_not_makeable', subject: parent.code));
    }

    final version = recipe.version.trim();
    if (version.isEmpty) {
      issues.add(const BomIssue('version_required'));
    } else if (!versionPattern.hasMatch(version)) {
      issues.add(const BomIssue('version_invalid'));
    } else if (_versionTaken(recipe, snapshot.boms)) {
      issues.add(const BomIssue('version_taken'));
    }

    if (!recipe.baseQuantity.isPositive) {
      issues.add(const BomIssue('base_quantity_invalid'));
    }
    final production = recipe.orderQuantity;
    if (production != null && !production.isPositive) {
      issues.add(const BomIssue('order_quantity_invalid'));
    }
    final baseUnit = snapshot.unit(recipe.baseUomId);
    final parentUnit = parent == null ? null : snapshot.unit(parent.baseUomId);
    if (recipe.baseUomId.isEmpty || baseUnit == null) {
      issues.add(const BomIssue('base_uom_missing'));
    } else if (parentUnit != null &&
        baseUnit.dimension != parentUnit.dimension) {
      issues.add(const BomIssue('base_uom_mismatch'));
    }
    if (recipe.orderUomId.isNotEmpty) {
      final orderUnit = snapshot.unit(recipe.orderUomId);
      if (orderUnit == null) {
        issues.add(const BomIssue('order_uom_missing'));
      } else if (baseUnit != null &&
          orderUnit.dimension != baseUnit.dimension) {
        issues.add(const BomIssue('order_uom_mismatch'));
      }
    }

    if (recipe.status == BomStatus.active && recipe.lines.isEmpty) {
      issues.add(const BomIssue('lines_required'));
    }

    for (final line in recipe.lines) {
      issues.addAll(_line(recipe, line, snapshot));
    }
    issues.addAll(_structure(recipe, snapshot));
    if (_hasCycle(recipe, snapshot)) {
      issues.add(BomIssue('cycle', subject: parent?.code ?? recipe.code));
    }
    return issues;
  }

  static List<BomIssue> _line(
    BillOfMaterials recipe,
    BomLine line,
    BomSnapshot snapshot,
  ) {
    final issues = <BomIssue>[];
    final item = snapshot.item(line.itemId);
    final subject = item?.code ?? line.itemId;
    if (item == null) {
      issues.add(BomIssue('line_item_missing', subject: subject));
      return issues;
    }
    if (!item.active) {
      issues.add(BomIssue('line_item_inactive', subject: subject));
    }
    if (item.id == recipe.parentItemId) {
      issues.add(BomIssue('line_item_is_parent', subject: subject));
    }
    if (!line.quantity.isPositive) {
      issues.add(BomIssue('line_quantity_invalid', subject: subject));
    }
    final unit = snapshot.unit(line.uomId);
    final stock = snapshot.unit(item.baseUomId);
    if (unit == null) {
      issues.add(BomIssue('line_uom_missing', subject: subject));
    } else if (stock != null && unit.dimension != stock.dimension) {
      issues.add(BomIssue('line_uom_mismatch', subject: subject));
    }
    if (line.level < 1 || line.level > 20) {
      issues.add(BomIssue('line_level_invalid', subject: subject));
    }
    if (line.scrapPercent.isNegative ||
        line.scrapPercent.compareTo(ScaledQuantity.hundred) > 0) {
      issues.add(BomIssue('line_scrap_invalid', subject: subject));
    }
    if (line.phase.trim().length > 40) {
      issues.add(BomIssue('line_phase_too_long', subject: subject));
    }
    return issues;
  }

  static List<BomIssue> _structure(
    BillOfMaterials recipe,
    BomSnapshot snapshot,
  ) {
    final issues = <BomIssue>[];
    for (final node in indentLines(recipe.lines)) {
      _walkStructure(node, snapshot, recipe.id, issues);
    }
    return issues;
  }

  static void _walkStructure(
    LineNode node,
    BomSnapshot snapshot,
    String recipeId,
    List<BomIssue> issues,
  ) {
    if (node.children.isNotEmpty &&
        _hasOwnRecipe(node.line.itemId, snapshot, recipeId)) {
      final item = snapshot.item(node.line.itemId);
      issues.add(BomIssue('inline_and_nested', subject: item?.code ?? ''));
    }
    for (final child in node.children) {
      _walkStructure(child, snapshot, recipeId, issues);
    }
  }

  static bool _hasOwnRecipe(
    String itemId,
    BomSnapshot snapshot,
    String recipeId,
  ) {
    for (final bom in snapshot.boms) {
      if (bom.id == recipeId) continue;
      if (bom.parentItemId != itemId) continue;
      if (bom.status == BomStatus.deprecated) continue;
      return true;
    }
    return false;
  }

  static bool _hasCycle(BillOfMaterials recipe, BomSnapshot snapshot) {
    final edges = <String, Set<String>>{};
    void link(String from, Iterable<String> targets) {
      edges.putIfAbsent(from, () => <String>{}).addAll(targets);
    }

    for (final bom in snapshot.boms) {
      if (bom.id == recipe.id || bom.status == BomStatus.deprecated) continue;
      link(bom.assemblyId, bom.lines.map((line) => line.itemId));
    }
    link(recipe.assemblyId, recipe.lines.map((line) => line.itemId));

    final mark = <String, _Mark>{};
    bool dfs(String node) {
      final state = mark[node];
      if (state == _Mark.visiting) return true;
      if (state == _Mark.done) return false;
      mark[node] = _Mark.visiting;
      for (final next in edges[node] ?? const <String>{}) {
        if (dfs(next)) return true;
      }
      mark[node] = _Mark.done;
      return false;
    }

    if (recipe.assemblyId.isEmpty) return false;
    return dfs(recipe.assemblyId);
  }

  static bool _versionTaken(
    BillOfMaterials recipe,
    List<BillOfMaterials> boms,
  ) {
    final version = recipe.version.trim().toLowerCase();
    for (final bom in boms) {
      if (bom.id == recipe.id) continue;
      if (bom.assemblyId != recipe.assemblyId) continue;
      if (bom.version.trim().toLowerCase() == version) return true;
    }
    return false;
  }

  static bool _codeTaken(
    String code,
    String? id,
    Iterable<(String, String)> existing,
  ) {
    final needle = code.trim().toLowerCase();
    for (final (existingId, existingCode) in existing) {
      if (existingId == id) continue;
      if (existingCode.trim().toLowerCase() == needle) return true;
    }
    return false;
  }
}

enum _Mark { visiting, done }

class LineNode {
  LineNode(this.line);

  final BomLine line;
  final List<LineNode> children = [];
}

/// Groups lines by the level written on the recipe.
///
/// A line belongs to the nearest earlier line with a lower level.
List<LineNode> indentLines(List<BomLine> lines) {
  final sorted = [...lines]..sort((a, b) => a.position.compareTo(b.position));
  final roots = <LineNode>[];
  final stack = <LineNode>[];
  for (final line in sorted) {
    final node = LineNode(line);
    while (stack.isNotEmpty && stack.last.line.level >= line.level) {
      stack.removeLast();
    }
    if (stack.isEmpty) {
      roots.add(node);
    } else {
      stack.last.children.add(node);
    }
    stack.add(node);
  }
  return roots;
}
