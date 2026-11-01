import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/sop/sop_checklist.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('work order status SOP lifecycle helpers', () {
    expect(WorkOrderStatus.pendingPlanning.canStart, isFalse);
    expect(WorkOrderStatus.released.canStart, isTrue);
    expect(WorkOrderStatus.open.canStart, isTrue);
    expect(WorkOrderStatus.inProgress.isFloorReady, isTrue);
    expect(WorkOrderStatus.pendingPlanning.isFloorReady, isFalse);
    expect(
      WorkOrderStatus.fromStorage('released'),
      WorkOrderStatus.released,
    );
  });

  test('production box warehouse receivable rules', () {
    expect(ProductionBoxStatus.inTransit.isReceivableByWarehouse, isTrue);
    expect(ProductionBoxStatus.qcPassed.isReceivableByWarehouse, isTrue);
    expect(ProductionBoxStatus.locked.isReceivableByWarehouse, isFalse);
  });

  test('every floor role has SOP checklist steps', () {
    for (final role in UserRole.values) {
      expect(sopStepsFor(role), isNotEmpty, reason: role.name);
    }
  });

  test('sales order pricing and credit validation', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SopJsonStore(prefs);
    final audit = AuditLogService(store);
    final sales = SalesOrderService(store, audit);

    await sales.upsertBuyer(
      const BuyerProfile(
        id: 'b1',
        name: 'Acme',
        creditLimit: 10000,
        minPrice: 1000,
      ),
    );

    final ok = await sales.create(
      buyerName: 'Acme',
      productName: 'Widget',
      quantity: 2,
      unitPrice: 1000,
      targetDate: DateTime(2030, 1, 1),
      shipTo: 'Plant A',
    );
    expect(ok.status, SalesOrderStatus.pendingPlanning);

    expect(
      () => sales.create(
        buyerName: 'Acme',
        productName: 'Widget',
        quantity: 1,
        unitPrice: 100,
        targetDate: DateTime(2030, 1, 1),
        shipTo: 'Plant A',
      ),
      throwsA(isA<Exception>()),
    );
  });
}
