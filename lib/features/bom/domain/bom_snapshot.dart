import 'package:manufex/features/bom/domain/bom_models.dart';

class BomSnapshot {
  const BomSnapshot({
    required this.items,
    required this.units,
    required this.boms,
  });

  final Map<String, InventoryItem> items;
  final Map<String, UnitOfMeasure> units;
  final List<BillOfMaterials> boms;

  InventoryItem? item(String id) => items[id];

  UnitOfMeasure? unit(String id) => units[id];

  /// Released recipe used by material planning.
  ///
  /// A draft is never exploded. When more than one active recipe exists,
  /// the most recently updated one is used and the calculator reports it.
  BillOfMaterials? activeFor(String itemId) {
    BillOfMaterials? chosen;
    for (final bom in boms) {
      if (bom.parentItemId != itemId || bom.status != BomStatus.active) {
        continue;
      }
      if (chosen == null || bom.updatedAt.isAfter(chosen.updatedAt)) {
        chosen = bom;
      }
    }
    return chosen;
  }

  bool hasSeveralActive(String itemId) {
    var count = 0;
    for (final bom in boms) {
      if (bom.parentItemId == itemId && bom.status == BomStatus.active) {
        count++;
      }
    }
    return count > 1;
  }

  BillOfMaterials? draftFor(String itemId) {
    for (final bom in boms) {
      if (bom.parentItemId == itemId && bom.status == BomStatus.draft) {
        return bom;
      }
    }
    return null;
  }
}
