import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:uuid/uuid.dart';

/// Records one rejected unit from a quality-control product scan.
class RejectScanService {
  RejectScanService({
    required WorkOrderLocalService workOrders,
    required RejectScanLocalService scans,
    Future<void> Function()? onChanged,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _scans = scans,
       _onChanged = onChanged,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final RejectScanLocalService _scans;
  final Future<void> Function()? _onChanged;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<RejectScanModel> record(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) {
      throw const CacheException('Barcode tidak sesuai work order');
    }
    final order = _workOrders.findByBarcode(code);
    if (order == null) {
      throw const CacheException('Barcode tidak sesuai work order');
    }
    final now = _clock();
    final scan = RejectScanModel(
      id: _uuid.v4(),
      barcode: code,
      workOrderId: order.id,
      productName: order.productName,
      createdAt: now,
      updatedAt: now,
    );
    await _scans.put(scan);
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
    return scan;
  }
}
