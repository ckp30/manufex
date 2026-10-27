/// One product counted inside a received box.
class WarehouseBoxContent {
  const WarehouseBoxContent({
    required this.boxId,
    required this.code,
    required this.productName,
    required this.quantity,
  });

  final String boxId;
  final String code;
  final String productName;
  final int quantity;
}

/// A box that still holds [quantity] of one product.
class WarehouseBoxHolding {
  const WarehouseBoxHolding({
    required this.boxId,
    required this.code,
    required this.quantity,
  });

  final String boxId;
  final String code;
  final int quantity;
}

/// Warehouse stock for one product, read from the boxes that hold it.
class WarehouseItemStock {
  const WarehouseItemStock({required this.productName, required this.boxes});

  final String productName;
  final List<WarehouseBoxHolding> boxes;

  int get quantity => boxes.fold<int>(0, (sum, box) => sum + box.quantity);

  int get boxCount => boxes.length;
}

String warehouseNameKey(String name) {
  return name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}

/// Groups [contents] by product when the name contains [query].
List<WarehouseItemStock> searchWarehouseItems({
  required String query,
  required List<WarehouseBoxContent> contents,
}) {
  final needle = warehouseNameKey(query);
  if (needle.isEmpty) return const [];
  final grouped = <String, List<WarehouseBoxHolding>>{};
  final labels = <String, String>{};
  for (final row in contents) {
    if (row.quantity <= 0) continue;
    final name = row.productName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final key = warehouseNameKey(name);
    if (name.isEmpty || !key.contains(needle)) continue;
    labels.putIfAbsent(key, () => name);
    final boxes = grouped.putIfAbsent(key, () => []);
    final index = boxes.indexWhere((box) => box.boxId == row.boxId);
    if (index >= 0) {
      final prior = boxes[index];
      boxes[index] = WarehouseBoxHolding(
        boxId: prior.boxId,
        code: prior.code,
        quantity: prior.quantity + row.quantity,
      );
    } else {
      boxes.add(
        WarehouseBoxHolding(
          boxId: row.boxId,
          code: row.code,
          quantity: row.quantity,
        ),
      );
    }
  }
  final items = [
    for (final entry in grouped.entries)
      WarehouseItemStock(
        productName: labels[entry.key]!,
        boxes: [...entry.value]..sort((a, b) => a.code.compareTo(b.code)),
      ),
  ];
  items.sort(
    (a, b) =>
        a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
  );
  return items;
}
