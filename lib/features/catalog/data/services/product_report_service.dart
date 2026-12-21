import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Builds the admin product history from scanned boxes.
///
/// Selesai is finished goods production counted into a pack. Reject is each
/// unit quality control scanned, plus older receipt claims.
class ProductReportService {
  ProductReportService({
    required this.workOrders,
    required this.boxes,
    required this.inbounds,
    required this.scans,
  });

  final WorkOrderLocalService workOrders;
  final ProductionBoxLocalService boxes;
  final WarehouseInboundLocalService inbounds;
  final RejectScanLocalService scans;

  ProductReport build() {
    final grouped = <String, _Bucket>{};
    for (final box in boxes.getAll()) {
      if (box.contentCounter <= 0) continue;
      final lines = MixLines.parse(box.mixLines);
      if (lines.isEmpty) {
        _addBox(
          grouped,
          box,
          box.workOrderId,
          box.contentCounter,
          _outcome(box),
        );
        continue;
      }
      final outcome = _outcome(box);
      var rejectLeft = outcome.rejected;
      for (final entry in lines.entries) {
        final rejected = rejectLeft > entry.value ? entry.value : rejectLeft;
        rejectLeft -= rejected;
        _addBox(grouped, box, entry.key, entry.value, (
          completed: entry.value,
          rejected: rejected,
        ));
      }
    }
    for (final scan in scans.getAll()) {
      final day = _day(scan.createdAt);
      final key = '${day.year}-${day.month}-${day.day}|${scan.productName}';
      final bucket = grouped.putIfAbsent(
        key,
        () => _Bucket(date: day, productName: scan.productName),
      );
      bucket.rejected += 1;
    }

    final lines = grouped.values.map((bucket) => bucket.toLine()).toList()
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        return a.productName.compareTo(b.productName);
      });
    return ProductReport(lines);
  }

  /// Filled boxes, newest first, with the products stored in each one.
  List<BoxContentEntry> boxContents() {
    final rows = <BoxContentEntry>[];
    for (final box in boxes.getAll()) {
      if (box.contentCounter <= 0) continue;
      final lines = MixLines.parse(box.mixLines);
      if (lines.isEmpty) {
        rows.add(
          BoxContentEntry(
            boxNumber: box.boxNumber,
            productName: _productName(box.workOrderId),
            quantity: box.contentCounter,
            at: _stamp(box),
          ),
        );
        continue;
      }
      rows.add(
        BoxContentEntry(
          boxNumber: box.boxNumber,
          productName: MixBox.name,
          quantity: box.contentCounter,
          at: _stamp(box),
          contents: [
            for (final entry in lines.entries)
              '${_productName(entry.key)} · ${entry.value}',
          ],
        ),
      );
    }
    rows.sort((a, b) {
      final byTime = b.at.compareTo(a.at);
      if (byTime != 0) return byTime;
      return a.boxNumber.compareTo(b.boxNumber);
    });
    return rows;
  }

  void _addBox(
    Map<String, _Bucket> grouped,
    ProductionBoxModel box,
    String workOrderId,
    int quantity,
    ({int completed, int rejected}) outcome,
  ) {
    final productName = _productName(workOrderId);
    final day = _day(_stamp(box));
    final key = '${day.year}-${day.month}-${day.day}|$productName';
    final bucket = grouped.putIfAbsent(
      key,
      () => _Bucket(date: day, productName: productName),
    );
    bucket.quantity += quantity;
    bucket.completed += outcome.completed;
    bucket.rejected += outcome.rejected;
    final number = box.boxNumber.trim();
    if (number.isNotEmpty) bucket.boxNumbers.add(number);
  }

  ({int completed, int rejected}) _outcome(ProductionBoxModel box) {
    final inbound = inbounds.findByProductionBox(box.id);
    if (inbound != null) {
      final claimed = inbound.rejectQuantity < 0 ? 0 : inbound.rejectQuantity;
      final legacyGap = inbound.expectedQuantity - inbound.receivedQuantity;
      final rejected = claimed > 0 ? claimed : (legacyGap < 0 ? 0 : legacyGap);
      return (
        completed: box.contentCounter,
        rejected: rejected > box.contentCounter ? box.contentCounter : rejected,
      );
    }
    return (completed: box.contentCounter, rejected: 0);
  }

  String _productName(String workOrderId) {
    final name = workOrders.getById(workOrderId)?.productName.trim();
    if (name == null || name.isEmpty) return 'Produk';
    return name;
  }

  DateTime _stamp(ProductionBoxModel box) {
    return switch (box.currentStatus) {
      ProductionBoxStatus.completed => box.completedAt ?? box.updatedAt,
      ProductionBoxStatus.inTransit => box.inTransitAt ?? box.updatedAt,
      ProductionBoxStatus.inProduction => box.updatedAt,
      ProductionBoxStatus.locked => box.updatedAt,
      ProductionBoxStatus.qcPassed => box.inTransitAt ?? box.updatedAt,
      ProductionBoxStatus.observation => box.updatedAt,
      ProductionBoxStatus.dispositioned => box.updatedAt,
    };
  }

  DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}

class _Bucket {
  _Bucket({required this.date, required this.productName});

  final DateTime date;
  final String productName;
  final boxNumbers = <String>{};
  var quantity = 0;
  var completed = 0;
  var rejected = 0;

  ProductReportLine toLine() {
    final numbers = boxNumbers.toList()..sort();
    return ProductReportLine(
      date: date,
      productName: productName,
      quantity: quantity,
      completed: completed,
      rejected: rejected,
      boxNumbers: numbers,
    );
  }
}
