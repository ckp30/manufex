import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

void main() {
  test(
    'loadPreferRemote returns remote snapshot when online with tenant',
    () async {
      final remoteSnap = buildProductionTrackingSnapshot(
        now: DateTime.utc(2026, 3, 1),
        orders: [
          TrackingOrderInput(
            id: 'r1',
            orderKey: 'WO-R',
            woNumber: 'WO-R',
            productName: 'Remote product',
            targetQuantity: 5,
            status: WorkOrderStatus.open,
            createdAt: DateTime.utc(2026, 3, 1),
          ),
        ],
        boxes: const [],
        rejects: const [],
        warehouseReceivedUnits: 0,
      );

      final service = ProductionTrackingService(
        workOrders: _EmptyOrders(),
        boxes: _EmptyBoxes(),
        rejectScans: _EmptyRejects(),
        inbounds: _EmptyInbounds(),
        tenant: TenantContext(
          hasSession: () => true,
          resolveAccountId: () async => 'acct-1',
        ),
        fetchRemote: (_) async => remoteSnap,
        isOnline: () async => true,
        clock: () => DateTime.utc(2026, 3, 1),
      );

      final snap = await service.loadPreferRemote();
      expect(snap.orders, hasLength(1));
      expect(snap.orders.first.woNumber, 'WO-R');
    },
  );

  test('loadPreferRemote falls back to local when offline', () async {
    var remoteCalled = false;
    final service = ProductionTrackingService(
      workOrders: _EmptyOrders(),
      boxes: _EmptyBoxes(),
      rejectScans: _EmptyRejects(),
      inbounds: _EmptyInbounds(),
      tenant: TenantContext(
        hasSession: () => true,
        resolveAccountId: () async => 'acct-1',
      ),
      fetchRemote: (_) async {
        remoteCalled = true;
        return buildProductionTrackingSnapshot(
          now: DateTime.utc(2026, 3, 1),
          orders: const [],
          boxes: const [],
          rejects: const [],
          warehouseReceivedUnits: 0,
        );
      },
      isOnline: () async => false,
    );

    final snap = await service.loadPreferRemote();
    expect(remoteCalled, isFalse);
    expect(snap.orders, isEmpty);
  });

  test(
    'loadPreferRemote keeps fresher local produced counts over stale remote',
    () async {
      final remoteSnap = buildProductionTrackingSnapshot(
        now: DateTime.utc(2026, 3, 1, 10),
        orders: [
          TrackingOrderInput(
            id: 'wo-1',
            orderKey: 'WO-1',
            woNumber: 'WO-1',
            productName: 'Product A',
            targetQuantity: 10,
            status: WorkOrderStatus.inProgress,
            createdAt: DateTime.utc(2026, 3, 1, 8),
          ),
        ],
        boxes: const [],
        rejects: const [],
        warehouseReceivedUnits: 0,
      );
      final localSnap = buildProductionTrackingSnapshot(
        now: DateTime.utc(2026, 3, 1, 10, 5),
        orders: [
          TrackingOrderInput(
            id: 'wo-1',
            orderKey: 'WO-1',
            woNumber: 'WO-1',
            productName: 'Product A',
            targetQuantity: 10,
            status: WorkOrderStatus.inProgress,
            createdAt: DateTime.utc(2026, 3, 1, 8),
          ),
        ],
        boxes: [
          TrackingBoxInput(
            id: 'box-1',
            orderKey: 'WO-1',
            woNumber: 'WO-1',
            productName: 'Product A',
            boxNumber: '1',
            quantity: 7,
            status: ProductionBoxStatus.inProduction,
            updatedAt: DateTime.utc(2026, 3, 1, 10, 5),
          ),
        ],
        rejects: const [],
        warehouseReceivedUnits: 0,
      );

      final service = _LocalOverrideTrackingService(
        local: localSnap,
        workOrders: _EmptyOrders(),
        boxes: _EmptyBoxes(),
        rejectScans: _EmptyRejects(),
        inbounds: _EmptyInbounds(),
        tenant: TenantContext(
          hasSession: () => true,
          resolveAccountId: () async => 'acct-1',
        ),
        fetchRemote: (_) async => remoteSnap,
        isOnline: () async => true,
        clock: () => DateTime.utc(2026, 3, 1, 10, 6),
      );

      final snap = await service.loadPreferRemote();
      expect(snap.orders.single.producedQuantity, 7);
    },
  );
}

class _EmptyOrders extends Fake implements WorkOrderLocalService {
  @override
  List<WorkOrderModel> getAll() => const [];
}

class _EmptyBoxes extends Fake implements ProductionBoxLocalService {
  @override
  List<ProductionBoxModel> getAll() => const [];
}

class _EmptyRejects extends Fake implements RejectScanLocalService {
  @override
  List<RejectScanModel> getAll() => const [];
}

class _EmptyInbounds extends Fake implements WarehouseInboundLocalService {
  @override
  List<WarehouseInboundModel> getAll() => const [];
}

class _LocalOverrideTrackingService extends ProductionTrackingService {
  _LocalOverrideTrackingService({
    required ProductionTrackingSnapshot local,
    required super.workOrders,
    required super.boxes,
    required super.rejectScans,
    required super.inbounds,
    super.tenant,
    super.fetchRemote,
    super.isOnline,
    super.clock,
  }) : _local = local;

  final ProductionTrackingSnapshot _local;

  @override
  ProductionTrackingSnapshot load() => _local;
}
