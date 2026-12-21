import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_rules.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/domain/standard_units.dart';

void main() {
  final units = {for (final unit in StandardUnits.all) unit.id: unit};
  final now = DateTime.utc(2026, 10, 25);

  ScaledQuantity q(String raw) {
    final parsed = ScaledQuantity.tryParse(raw);
    expect(parsed, isNotNull, reason: raw);
    return parsed!;
  }

  InventoryItem material({
    required String id,
    required String code,
    required ItemKind kind,
    required String uomId,
    ManufacturingSector sector = ManufacturingSector.general,
  }) {
    return InventoryItem(
      id: id,
      code: code,
      name: code,
      kind: kind,
      sector: sector,
      baseUomId: uomId,
      description: '',
      active: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  BillOfMaterials recipe({
    required String id,
    required String parentId,
    required String baseUomId,
    required List<BomLine> lines,
    String base = '1',
    BomStatus status = BomStatus.active,
    String version = '1.0',
  }) {
    return BillOfMaterials(
      id: id,
      code: id,
      parentItemId: parentId,
      version: version,
      baseQuantity: q(base),
      baseUomId: baseUomId,
      status: status,
      notes: '',
      lines: lines,
      createdAt: now,
      updatedAt: now,
    );
  }

  BomLine line({
    required String itemId,
    required String qty,
    required String uomId,
    int level = 1,
    String scrap = '0',
    int position = 0,
  }) {
    return BomLine(
      id: '$itemId-$position',
      itemId: itemId,
      quantity: q(qty),
      uomId: uomId,
      level: level,
      scrapPercent: q(scrap),
      phase: '',
      position: position,
    );
  }

  BomResult explode({
    required BillOfMaterials bom,
    required List<InventoryItem> items,
    List<BillOfMaterials> extras = const [],
    String order = '1',
    String? orderUomId,
  }) {
    return BomCalculator.run(
      recipe: bom,
      orderQuantity: q(order),
      orderUomId: orderUomId ?? bom.baseUomId,
      snapshot: BomSnapshot(
        items: {for (final item in items) item.id: item},
        units: units,
        boms: [bom, ...extras],
      ),
    );
  }

  String needOf(BomResult result, String itemId) {
    final need = result.needs.singleWhere((need) => need.itemId == itemId);
    return need.quantity.format();
  }

  test('parses decimals without treating a dot as thousands', () {
    expect(q('1,5'), q('1.5'));
    expect(q('1.000,5'), q('1000.5'));
    expect(q('1,000.5'), q('1000.5'));
    expect(q('1.000').format(), '1');
    expect(ScaledQuantity.tryParse('1.1234567891'), isNull);
    expect(q('2').withScrap(q('5')).format(), '2.1');
    expect(q('30').withScrap(q('5')).format(), '31.5');
  });

  test('raises textile scrap and keeps a food micro ingredient exact', () {
    final fabric = material(
      id: 'fabric',
      code: 'FAB',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final roll = material(
      id: 'roll',
      code: 'ROLL',
      kind: ItemKind.finished,
      uomId: 'm',
      sector: ManufacturingSector.textile,
    );
    final cloth = recipe(
      id: 'cloth',
      parentId: roll.id,
      baseUomId: 'm',
      lines: [line(itemId: fabric.id, qty: '1.5', uomId: 'm', scrap: '5')],
    );
    final woven = explode(bom: cloth, items: [roll, fabric], order: '20');
    expect(woven.ok, isTrue);
    expect(needOf(woven, fabric.id), '31.5');

    final dye = material(
      id: 'dye',
      code: 'DYE',
      kind: ItemKind.raw,
      uomId: 'g',
    );
    final dough = material(
      id: 'dough',
      code: 'DOUGH',
      kind: ItemKind.finished,
      uomId: 'kg',
      sector: ManufacturingSector.food,
    );
    final batch = recipe(
      id: 'batch',
      parentId: dough.id,
      baseUomId: 'kg',
      base: '100',
      lines: [line(itemId: dye.id, qty: '0.002', uomId: 'g')],
    );
    final baked = explode(bom: batch, items: [dough, dye], order: '1000');
    expect(baked.ok, isTrue);
    expect(needOf(baked, dye.id), '0.02');
  });

  test('explodes a sub-assembly and converts the order unit', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final sole = material(
      id: 'sole',
      code: 'SOLE',
      kind: ItemKind.raw,
      uomId: 'pcs',
    );
    final upper = material(
      id: 'upper',
      code: 'UPPER',
      kind: ItemKind.semiFinished,
      uomId: 'pcs',
    );
    final leather = material(
      id: 'leather',
      code: 'LEATHER',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final thread = material(
      id: 'thread',
      code: 'THREAD',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final upperBom = recipe(
      id: 'upper-bom',
      parentId: upper.id,
      baseUomId: 'pcs',
      lines: [
        line(itemId: leather.id, qty: '0.3', uomId: 'm'),
        line(itemId: thread.id, qty: '2', uomId: 'm', scrap: '10', position: 1),
      ],
    );
    final shoeBom = recipe(
      id: 'shoe-bom',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [
        line(itemId: sole.id, qty: '2', uomId: 'pcs'),
        line(itemId: upper.id, qty: '1', uomId: 'pcs', position: 1),
      ],
    );
    final made = explode(
      bom: shoeBom,
      items: [shoe, sole, upper, leather, thread],
      extras: [upperBom],
      order: '4',
    );
    expect(made.ok, isTrue);
    expect(needOf(made, sole.id), '8');
    expect(needOf(made, leather.id), '1.2');
    expect(needOf(made, thread.id), '8.8');
    expect(made.needs.where((need) => need.itemId == upper.id), isEmpty);
    expect(made.tree[1].level, 1);
    expect(made.tree[1].children.first.level, 2);

    final flour = material(
      id: 'flour',
      code: 'FLOUR',
      kind: ItemKind.raw,
      uomId: 'kg',
    );
    final bread = material(
      id: 'bread',
      code: 'BREAD',
      kind: ItemKind.finished,
      uomId: 'kg',
    );
    final loaf = recipe(
      id: 'loaf',
      parentId: bread.id,
      baseUomId: 'kg',
      lines: [line(itemId: flour.id, qty: '1', uomId: 'kg')],
    );
    final half = explode(
      bom: loaf,
      items: [bread, flour],
      order: '500',
      orderUomId: 'g',
    );
    expect(half.ok, isTrue);
    expect(needOf(half, flour.id), '0.5');
  });

  test('treats inline children as the purchase lines', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final upper = material(
      id: 'upper',
      code: 'UPPER',
      kind: ItemKind.semiFinished,
      uomId: 'pcs',
    );
    final leather = material(
      id: 'leather',
      code: 'LEATHER',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final bom = recipe(
      id: 'shoe-bom',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [
        line(itemId: upper.id, qty: '1', uomId: 'pcs'),
        line(itemId: leather.id, qty: '0.3', uomId: 'm', level: 2, position: 1),
      ],
    );
    final made = explode(bom: bom, items: [shoe, upper, leather], order: '2');
    expect(made.ok, isTrue);
    expect(made.needs.map((need) => need.itemId), [leather.id]);
    expect(needOf(made, leather.id), '0.6');
    expect(made.tree.single.role, 'phantom');
  });

  test('refuses a nested formula and inline children together', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final upper = material(
      id: 'upper',
      code: 'UPPER',
      kind: ItemKind.semiFinished,
      uomId: 'pcs',
    );
    final leather = material(
      id: 'leather',
      code: 'LEATHER',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final upperBom = recipe(
      id: 'upper-bom',
      parentId: upper.id,
      baseUomId: 'pcs',
      lines: [line(itemId: leather.id, qty: '0.2', uomId: 'm')],
    );
    final shoeBom = recipe(
      id: 'shoe-bom',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [
        line(itemId: upper.id, qty: '1', uomId: 'pcs'),
        line(itemId: leather.id, qty: '0.3', uomId: 'm', level: 2, position: 1),
      ],
    );
    final made = explode(
      bom: shoeBom,
      items: [shoe, upper, leather],
      extras: [upperBom],
    );
    expect(made.ok, isFalse);
    expect(made.needs, isEmpty);
    expect(made.issues.single.code, 'inline_and_nested');
  });

  test('refuses a cycle, a crossed unit, and a zero base', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final upper = material(
      id: 'upper',
      code: 'UPPER',
      kind: ItemKind.semiFinished,
      uomId: 'pcs',
    );
    final shoeBom = recipe(
      id: 'shoe-bom',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [line(itemId: upper.id, qty: '1', uomId: 'pcs')],
    );
    final upperBom = recipe(
      id: 'upper-bom',
      parentId: upper.id,
      baseUomId: 'pcs',
      lines: [line(itemId: shoe.id, qty: '1', uomId: 'pcs')],
    );
    final loop = explode(
      bom: shoeBom,
      items: [shoe, upper],
      extras: [upperBom],
    );
    expect(loop.issues.map((issue) => issue.code), contains('cycle'));
    expect(loop.needs, isEmpty);

    final mixed = explode(
      bom: recipe(
        id: 'bad',
        parentId: shoe.id,
        baseUomId: 'pcs',
        lines: [line(itemId: upper.id, qty: '1', uomId: 'kg')],
      ),
      items: [shoe, upper],
    );
    expect(
      mixed.issues.map((issue) => issue.code),
      contains('line_uom_mismatch'),
    );

    final empty = BomCalculator.run(
      recipe: recipe(
        id: 'zero',
        parentId: shoe.id,
        baseUomId: 'pcs',
        base: '0',
        lines: [line(itemId: upper.id, qty: '1', uomId: 'pcs')],
      ),
      orderQuantity: q('1'),
      orderUomId: 'pcs',
      snapshot: BomSnapshot(
        items: {shoe.id: shoe, upper.id: upper},
        units: units,
        boms: const [],
      ),
    );
    expect(empty.issues.single.code, 'base_quantity_invalid');
  });

  test('does not explode a draft sub-assembly', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final upper = material(
      id: 'upper',
      code: 'UPPER',
      kind: ItemKind.semiFinished,
      uomId: 'pcs',
    );
    final leather = material(
      id: 'leather',
      code: 'LEATHER',
      kind: ItemKind.raw,
      uomId: 'm',
    );
    final draft = recipe(
      id: 'upper-bom',
      parentId: upper.id,
      baseUomId: 'pcs',
      status: BomStatus.draft,
      lines: [line(itemId: leather.id, qty: '0.3', uomId: 'm')],
    );
    final shoeBom = recipe(
      id: 'shoe-bom',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [line(itemId: upper.id, qty: '1', uomId: 'pcs')],
    );
    final made = explode(
      bom: shoeBom,
      items: [shoe, upper, leather],
      extras: [draft],
    );
    expect(made.ok, isTrue);
    expect(made.needs.single.itemId, upper.id);
    expect(made.warnings.single.code, 'draft_not_exploded');
  });

  test('version and code rules reject duplicates', () {
    final shoe = material(
      id: 'shoe',
      code: 'SHOE',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final sole = material(
      id: 'sole',
      code: 'SOLE',
      kind: ItemKind.raw,
      uomId: 'pcs',
    );
    final first = recipe(
      id: 'one',
      parentId: shoe.id,
      baseUomId: 'pcs',
      lines: [line(itemId: sole.id, qty: '2', uomId: 'pcs')],
    );
    final copy = recipe(
      id: 'two',
      parentId: shoe.id,
      baseUomId: 'pcs',
      version: '1.0',
      lines: [line(itemId: sole.id, qty: '2', uomId: 'pcs')],
    );
    final issues = BomRules.bom(
      recipe: copy,
      snapshot: BomSnapshot(
        items: {shoe.id: shoe, sole.id: sole},
        units: units,
        boms: [first],
      ),
    );
    expect(issues.map((issue) => issue.code), contains('version_taken'));
  });

  test('a need above stock is a shortage and a catalog parent is allowed', () {
    final sole = material(
      id: 'sole',
      code: 'SOLE',
      kind: ItemKind.raw,
      uomId: 'pcs',
    );
    final made = BillOfMaterials(
      id: 'cat-bom',
      code: 'BOM-CAT-001',
      parentItemId: '',
      parentCatalogId: 'cat-shoe',
      version: '1.0',
      baseQuantity: q('1'),
      baseUomId: 'pcs',
      status: BomStatus.active,
      notes: '',
      lines: [line(itemId: sole.id, qty: '2', uomId: 'pcs')],
      createdAt: now,
      updatedAt: now,
    );
    final snapshot = BomSnapshot(
      items: {sole.id: sole},
      units: units,
      boms: [made],
    );
    expect(
      BomRules.bom(recipe: made, snapshot: snapshot).map((issue) => issue.code),
      isNot(contains('parent_missing')),
    );
    final result = BomCalculator.run(
      recipe: made,
      orderQuantity: q('10'),
      orderUomId: 'pcs',
      snapshot: snapshot,
    );
    expect(result.ok, isTrue);
    expect(result.shortages.single.code, 'SOLE');
    expect(result.shortages.single.short.format(), '20');
  });
}
