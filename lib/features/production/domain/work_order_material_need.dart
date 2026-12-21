import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

class WorkOrderMaterialNeed {
  const WorkOrderMaterialNeed({
    required this.itemId,
    required this.itemName,
    required this.unit,
    required this.grossRequired,
    required this.issuedQty,
    required this.remainingRequired,
    required this.onHand,
    required this.shortage,
  });

  final String itemId;
  final String itemName;
  final String unit;

  /// Gross BOM need for the WO target (scrap included by BOM calculator).
  final ScaledQuantity grossRequired;

  /// Qty already issued/delivered to this WO (from material issue records).
  final ScaledQuantity issuedQty;

  /// Gross minus issued, clamped at zero.
  final ScaledQuantity remainingRequired;

  /// Current on-hand inventory stock.
  final ScaledQuantity onHand;

  /// Remaining need not covered by on-hand stock.
  final ScaledQuantity shortage;

  bool get isShort => shortage.isPositive;
}

/// Minimal issue record used for netting. Keeps domain free of data-layer types.
typedef IssuedMaterial = ({String? itemId, String itemName, double quantity});

/// Computes per-WO material needs net of issued/kitted quantities.
///
/// [issues] should be material issue events for the same WO. Only issues that
/// match the need's item id (or, for legacy rows without itemId, the item name)
/// are counted. Stock cutting happens at delivery confirmation; this function
/// reflects that by netting issued qty out of the gross requirement.
List<WorkOrderMaterialNeed> computeWorkOrderMaterialNeeds({
  required BillOfMaterials recipe,
  required int targetQuantity,
  required BomSnapshot snapshot,
  required Iterable<IssuedMaterial> issues,
}) {
  final orderQuantity = ScaledQuantity.tryParse('$targetQuantity');
  if (orderQuantity == null || !orderQuantity.isPositive) {
    return const [];
  }
  final orderUomId = recipe.orderUomId.isNotEmpty
      ? recipe.orderUomId
      : recipe.baseUomId;
  final result = BomCalculator.run(
    recipe: recipe,
    orderQuantity: orderQuantity,
    orderUomId: orderUomId,
    snapshot: snapshot,
  );
  if (!result.ok) return const [];

  final issuedByItemId = <String, double>{};
  final issuedByName = <String, double>{};
  for (final issue in issues) {
    if (issue.quantity <= 0) continue;
    final itemId = issue.itemId?.trim();
    if (itemId != null && itemId.isNotEmpty) {
      issuedByItemId[itemId] = (issuedByItemId[itemId] ?? 0) + issue.quantity;
      continue;
    }
    final name = issue.itemName.trim().toLowerCase();
    if (name.isNotEmpty) {
      issuedByName[name] = (issuedByName[name] ?? 0) + issue.quantity;
    }
  }

  final lines = <WorkOrderMaterialNeed>[];
  for (final need in result.needs) {
    final byId = issuedByItemId[need.itemId];
    final byName = issuedByName[need.name.trim().toLowerCase()];
    final issuedRaw = byId ?? byName ?? 0;
    final issued = _scaledFromDouble(issuedRaw);
    final remaining = need.quantity.compareTo(issued) > 0
        ? need.quantity - issued
        : ScaledQuantity.zero;
    final item = snapshot.item(need.itemId);
    final onHand = item?.stock ?? ScaledQuantity.zero;
    final shortage = remaining.compareTo(onHand) > 0
        ? remaining - onHand
        : ScaledQuantity.zero;
    lines.add(
      WorkOrderMaterialNeed(
        itemId: need.itemId,
        itemName: need.name,
        unit: need.uomCode,
        grossRequired: need.quantity,
        issuedQty: issued,
        remainingRequired: remaining,
        onHand: onHand,
        shortage: shortage,
      ),
    );
  }
  return lines;
}

ScaledQuantity _scaledFromDouble(double value) {
  if (value <= 0) return ScaledQuantity.zero;
  // MaterialIssueEvent stores double; convert via string to preserve user-entered
  // decimal shape without binary-float drift in the scaled representation.
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value
            .toStringAsFixed(9)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
  return ScaledQuantity.tryParse(text) ?? ScaledQuantity.zero;
}
