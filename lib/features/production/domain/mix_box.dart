/// A shared pack for leftovers under [capacity].
///
/// "Dissa Brown - 37" and "Dissa Brown - 38" are one family with different
/// types, so their leftovers can share this box. A different family cannot.
abstract final class MixBox {
  static const name = 'Campuran';
  static const capacity = 12;

  static const leftoverTooLarge =
      'Leftover must be under 12 before it can join the mix box.';
  static const differentProduct =
      'Only a similar product can join this mix box.';
  static const empty = 'The mix box is empty.';

  static bool isName(String name) =>
      name.trim().toLowerCase() == MixBox.name.toLowerCase();

  static ProductFamily familyOf(String productName) {
    final name = productName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final dashed = RegExp(r'^(.*)\s+-\s+(\S+)$').firstMatch(name);
    if (dashed != null) {
      final family = dashed.group(1)!.trim();
      if (family.isNotEmpty) {
        return ProductFamily(
          key: family.toLowerCase(),
          label: family,
          type: dashed.group(2),
        );
      }
    }
    final numbered = RegExp(r'^(.*\D)\s+(\d+)$').firstMatch(name);
    if (numbered != null) {
      final family = numbered.group(1)!.trim();
      if (family.isNotEmpty) {
        return ProductFamily(
          key: family.toLowerCase(),
          label: family,
          type: numbered.group(2),
        );
      }
    }
    return ProductFamily(key: name.toLowerCase(), label: name);
  }
}

class ProductFamily {
  const ProductFamily({required this.key, required this.label, this.type});

  final String key;
  final String label;
  final String? type;
}

/// Counts stored on one physical box, encoded as `workOrderId:count`.
abstract final class MixLines {
  static Map<String, int> parse(String? raw) {
    final lines = <String, int>{};
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return lines;
    for (final part in text.split(',')) {
      final split = part.split(':');
      if (split.length != 2 || split[0].isEmpty) continue;
      final count = int.tryParse(split[1]) ?? 0;
      if (count <= 0) continue;
      lines[split[0]] = count;
    }
    return lines;
  }

  static String? encode(Map<String, int> lines) {
    final ids = lines.keys.toList()..sort();
    final parts = <String>[
      for (final id in ids)
        if ((lines[id] ?? 0) > 0) '$id:${lines[id]}',
    ];
    if (parts.isEmpty) return null;
    return parts.join(',');
  }

  /// Units of [workOrderId] inside a box.
  ///
  /// A normal box counts its whole counter for the owning work order.
  /// A mix box counts only that order's line.
  static int units({
    required String workOrderId,
    required String ownerId,
    required int contentCounter,
    required String? mixLines,
  }) {
    final lines = parse(mixLines);
    if (lines.isEmpty) {
      return ownerId == workOrderId ? contentCounter : 0;
    }
    return lines[workOrderId] ?? 0;
  }
}
