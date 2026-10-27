abstract final class ProductionCodes {
  static String boxNumber(int sequence) {
    return 'B-${sequence.toString().padLeft(3, '0')}';
  }

  /// Placeholder stored while the box is still being filled.
  /// The printable code is created only when the box reaches capacity.
  static String provisionalCode({required String boxId}) {
    return 'OPEN-$boxId';
  }

  /// Unique QR payload: `WO_ID-BOX_NO-TIMESTAMP`.
  static String sealedPayload({
    required String workOrderId,
    required String boxNumber,
    required DateTime at,
  }) {
    return '$workOrderId-$boxNumber-${at.toUtc().millisecondsSinceEpoch}';
  }

  static int? sequenceOf(String boxNumber) {
    final match = RegExp(r'^B-(\d+)$').firstMatch(boxNumber);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  static String rejectBoxNumber(int sequence) {
    return 'RB-${sequence.toString().padLeft(3, '0')}';
  }

  /// QR payload for a reject box entering repair stock.
  static String rejectQrPayload({
    required String workOrderId,
    required String boxNumber,
    required DateTime at,
  }) {
    return 'REJECT-$workOrderId-$boxNumber-${at.toUtc().millisecondsSinceEpoch}';
  }
}
