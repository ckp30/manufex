import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Builds the production tracking snapshot from local cache, preferring the
/// tenant-wide remote snapshot when a cloud session is available.
class ProductionTrackingService {
  ProductionTrackingService({
    required WorkOrderLocalService workOrders,
    required ProductionBoxLocalService boxes,
    required RejectScanLocalService rejectScans,
    required WarehouseInboundLocalService inbounds,
    TenantContext? tenant,
    Future<ProductionTrackingSnapshot> Function(String accountId)? fetchRemote,
    Future<bool> Function()? isOnline,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _boxes = boxes,
       _rejectScans = rejectScans,
       _inbounds = inbounds,
       _tenant = tenant,
       _fetchRemote = fetchRemote,
       _isOnline = isOnline ?? (() async => false),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final ProductionBoxLocalService _boxes;
  final RejectScanLocalService _rejectScans;
  final WarehouseInboundLocalService _inbounds;
  final TenantContext? _tenant;
  final Future<ProductionTrackingSnapshot> Function(String accountId)?
  _fetchRemote;
  final Future<bool> Function() _isOnline;
  final DateTime Function() _clock;

  /// Synchronous local-only snapshot (tests + offline first paint).
  ProductionTrackingSnapshot load() {
    final orders = _workOrders.getAll();
    final boxes = _boxes.getAll();
    final rejects = _rejectScans.getAll();
    final inbounds = _inbounds.getAll();

    return buildProductionTrackingSnapshot(
      now: _clock(),
      orders: [
        for (final order in orders)
          TrackingOrderInput(
            id: order.id,
            orderKey: order.id,
            woNumber: order.woNumber,
            productName: order.productName,
            targetQuantity: order.targetQuantity,
            status: order.status,
            createdAt: order.createdAt,
          ),
      ],
      boxes: [
        for (final box in boxes)
          TrackingBoxInput(
            id: box.id,
            orderKey: box.workOrderId,
            woNumber: _workOrders.getById(box.workOrderId)?.woNumber ?? '—',
            productName:
                _workOrders.getById(box.workOrderId)?.productName ??
                MixBox.name,
            boxNumber: box.boxNumber,
            quantity: box.contentCounter,
            status: box.currentStatus,
            updatedAt: box.updatedAt,
            mixLines: box.mixLines,
          ),
      ],
      rejects: [
        for (final scan in rejects)
          TrackingRejectInput(
            boxNumber: scan.boxNumber,
            qrData: scan.qrData,
            stage: scan.stage,
          ),
      ],
      warehouseReceivedUnits: inbounds.fold<int>(
        0,
        (sum, row) => sum + row.receivedQuantity,
      ),
    );
  }

  /// Prefers the remote tenant snapshot when online; falls back to Hive.
  Future<ProductionTrackingSnapshot> loadPreferRemote() async {
    final local = load();
    final tenant = _tenant;
    final fetchRemote = _fetchRemote;
    if (tenant == null || fetchRemote == null) return local;
    if (!tenant.hasSession || !await _isOnline()) return local;
    try {
      final accountId = await tenant.accountId();
      if (accountId == null || accountId.isEmpty) return local;
      return await fetchRemote(accountId);
    } catch (error, stackTrace) {
      debugPrint('Remote tracking load failed: $error\n$stackTrace');
      return local;
    }
  }
}
