import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

void main() {
  test('loadPreferRemote returns remote snapshot when online with tenant', () async {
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
  });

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
