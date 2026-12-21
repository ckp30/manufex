import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/domain/standard_units.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/production/domain/work_order_material_need.dart';

void main() {
  final units = {for (final unit in StandardUnits.all) unit.id: unit};
  final now = DateTime.utc(2026, 10, 25);

  ScaledQuantity q(String raw) => ScaledQuantity.tryParse(raw)!;

  InventoryItem item({
    required String id,
    required String name,
    required String stock,
    ItemKind kind = ItemKind.semiFinished,
  }) {
    return InventoryItem(
      id: id,
      code: id.toUpperCase(),
      name: name,
      kind: kind,
      sector: ManufacturingSector.general,
      baseUomId: 'pcs',
      description: '',
      active: true,
      stock: q(stock),
      createdAt: now,
      updatedAt: now,
    );
  }

  BillOfMaterials recipe({required List<BomLine> lines, String base = '1'}) {
    return BillOfMaterials(
      id: 'bom-1',
      code: 'BOM-1',
      parentItemId: 'fg-1',
      version: '1.0',
      baseQuantity: q(base),
      baseUomId: 'pcs',
      status: BomStatus.active,
      notes: '',
      lines: lines,
      createdAt: now,
      updatedAt: now,
    );
  }

  BomLine line({
    required String itemId,
    required String qty,
    int position = 0,
  }) {
    return BomLine(
      id: 'line-$position',
      itemId: itemId,
      quantity: q(qty),
      uomId: 'pcs',
      level: 1,
      scrapPercent: q('0'),
      phase: '',
      position: position,
    );
  }

  test(
    'nets issued qty from gross requirement (water spider delivery case)',
    () {
      final component = item(id: 'rm-a', name: 'Komponen A', stock: '50');
      final fg = item(
        id: 'fg-1',
        name: 'Produk FG',
        stock: '0',
        kind: ItemKind.finished,
      );
      final snapshot = BomSnapshot(
        items: {
          for (final i in [component, fg]) i.id: i,
        },
        units: units,
        boms: [
          recipe(
            lines: [line(itemId: 'rm-a', qty: '1')],
          ),
        ],
      );

      // Before delivery: need 100, on-hand 50, shortage 50.
      final before = computeWorkOrderMaterialNeeds(
        recipe: snapshot.boms.single,
        targetQuantity: 100,
        snapshot: snapshot,
        issues: const [],
      );
      expect(before, hasLength(1));
      expect(before.single.grossRequired.format(), '100');
      expect(before.single.issuedQty.format(), '0');
      expect(before.single.remainingRequired.format(), '100');
      expect(before.single.onHand.format(), '50');
      expect(before.single.shortage.format(), '50');
      expect(before.single.isShort, isTrue);

      // After confirming delivery of 50 (stock cut to 0, issue recorded): remaining 50, shortage 50.
      final afterStockCut = BomSnapshot(
        items: {
          component.copyWith(stock: q('0')).id: component.copyWith(
            stock: q('0'),
          ),
          fg.id: fg,
        },
        units: units,
        boms: snapshot.boms,
      );
      final after = computeWorkOrderMaterialNeeds(
        recipe: afterStockCut.boms.single,
        targetQuantity: 100,
        snapshot: afterStockCut,
        issues: const [(itemId: 'rm-a', itemName: 'Komponen A', quantity: 50)],
      );
      expect(after.single.grossRequired.format(), '100');
      expect(after.single.issuedQty.format(), '50');
      expect(after.single.remainingRequired.format(), '50');
      expect(after.single.onHand.format(), '0');
      expect(after.single.shortage.format(), '50');

      // Fully fulfilled.
      final fulfilled = computeWorkOrderMaterialNeeds(
        recipe: afterStockCut.boms.single,
        targetQuantity: 100,
        snapshot: afterStockCut,
        issues: const [
          (itemId: 'rm-a', itemName: 'Komponen A', quantity: 50),
          (itemId: 'rm-a', itemName: 'Komponen A', quantity: 50),
        ],
      );
      expect(fulfilled.single.remainingRequired.format(), '0');
      expect(fulfilled.single.shortage.format(), '0');
      expect(fulfilled.single.isShort, isFalse);
    },
  );

  test(
    'matches legacy issue without itemId by item name (case-insensitive)',
    () {
      final component = item(id: 'rm-a', name: 'Komponen A', stock: '0');
      final fg = item(
        id: 'fg-1',
        name: 'Produk FG',
        stock: '0',
        kind: ItemKind.finished,
      );
      final snapshot = BomSnapshot(
        items: {
          for (final i in [component, fg]) i.id: i,
        },
        units: units,
        boms: [
          recipe(
            lines: [line(itemId: 'rm-a', qty: '1')],
          ),
        ],
      );

      final needs = computeWorkOrderMaterialNeeds(
        recipe: snapshot.boms.single,
        targetQuantity: 100,
        snapshot: snapshot,
        issues: const [(itemId: null, itemName: 'komponen a', quantity: 30)],
      );

      expect(needs.single.issuedQty.format(), '30');
      expect(needs.single.remainingRequired.format(), '70');
    },
  );

  test('clamps remaining to zero when issued exceeds gross', () {
    final component = item(id: 'rm-a', name: 'Komponen A', stock: '10');
    final fg = item(
      id: 'fg-1',
      name: 'Produk FG',
      stock: '0',
      kind: ItemKind.finished,
    );
    final snapshot = BomSnapshot(
      items: {
        for (final i in [component, fg]) i.id: i,
      },
      units: units,
      boms: [
        recipe(
          lines: [line(itemId: 'rm-a', qty: '1')],
        ),
      ],
    );

    final needs = computeWorkOrderMaterialNeeds(
      recipe: snapshot.boms.single,
      targetQuantity: 10,
      snapshot: snapshot,
      issues: const [(itemId: 'rm-a', itemName: 'Komponen A', quantity: 15)],
    );

    expect(needs.single.remainingRequired.format(), '0');
    expect(needs.single.shortage.format(), '0');
  });

  test('ignores zero/negative issue quantities', () {
    final component = item(id: 'rm-a', name: 'Komponen A', stock: '0');
    final fg = item(
      id: 'fg-1',
      name: 'Produk FG',
      stock: '0',
      kind: ItemKind.finished,
    );
    final snapshot = BomSnapshot(
      items: {
        for (final i in [component, fg]) i.id: i,
      },
      units: units,
      boms: [
        recipe(
          lines: [line(itemId: 'rm-a', qty: '2')],
        ),
      ],
    );

    final needs = computeWorkOrderMaterialNeeds(
      recipe: snapshot.boms.single,
      targetQuantity: 10,
      snapshot: snapshot,
      issues: const [
        (itemId: 'rm-a', itemName: 'Komponen A', quantity: 0),
        (itemId: 'rm-a', itemName: 'Komponen A', quantity: -5),
      ],
    );

    expect(needs.single.grossRequired.format(), '20');
    expect(needs.single.issuedQty.format(), '0');
    expect(needs.single.remainingRequired.format(), '20');
  });

  test('MaterialIssueEvent JSON keeps backward compat for missing itemId', () {
    final legacy = MaterialIssueEvent.fromJson({
      'id': 'i1',
      'work_order_id': 'wo-1',
      'item_name': 'Komponen A',
      'quantity': 5,
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    expect(legacy.itemId, isNull);
    expect(legacy.itemName, 'Komponen A');
    expect(legacy.quantity, 5);

    final withId = MaterialIssueEvent.fromJson({
      'id': 'i2',
      'work_order_id': 'wo-1',
      'item_id': 'rm-a',
      'item_name': 'Komponen A',
      'quantity': 3,
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    expect(withId.itemId, 'rm-a');
    expect(withId.toJson()['item_id'], 'rm-a');
  });
}
