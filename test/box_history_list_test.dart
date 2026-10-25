import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/box_history_list.dart';

void main() {
  test('the same product name keeps one color', () {
    expect(
      AppColors.forProduct('Dus Karton'),
      AppColors.forProduct(' dus karton '),
    );
    expect(AppColors.forProduct(''), AppColors.textMuted);
    expect(
      AppColors.forProduct('Dus Karton') == AppColors.forProduct('Botol Kaca'),
      isFalse,
    );
  });

  testWidgets('history lists scanned products ready to pack', (tester) async {
    final scanned = DateTime.utc(2026, 10, 14, 5, 30);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoxHistoryList(
            view: ProductionView(
              workOrders: const [],
              packagingTypes: const [],
              producedQuantity: 4,
              workOrder: _order(),
              history: [
                _box(
                  id: 'empty',
                  counter: 0,
                  status: ProductionBoxStatus.inProduction,
                  updatedAt: scanned,
                ),
                _box(
                  id: 'packed',
                  counter: 4,
                  status: ProductionBoxStatus.inTransit,
                  updatedAt: scanned,
                  inTransitAt: scanned,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Riwayat isi box'), findsOneWidget);
    expect(find.text('Dus Karton'), findsOneWidget);
    expect(find.text('4 pcs'), findsOneWidget);
    expect(find.text('Siap dikemas'), findsOneWidget);
    expect(find.textContaining('14 Okt 2026'), findsOneWidget);
    expect(find.text('B-001'), findsOneWidget);
    final number = tester.widget<Text>(find.text('B-001'));
    expect(number.style?.color, AppColors.forProduct('Dus Karton'));
    expect(find.text('0 pcs'), findsNothing);
  });

  testWidgets('history explains when nothing has been scanned', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoxHistoryList(
            view: ProductionView(
              workOrders: const [],
              packagingTypes: const [],
              producedQuantity: 0,
              workOrder: _order(),
              history: [
                _box(
                  id: 'empty',
                  counter: 0,
                  status: ProductionBoxStatus.inProduction,
                  updatedAt: DateTime.utc(2026, 10, 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Belum ada isi box.'), findsOneWidget);
  });
}

WorkOrder _order() {
  return WorkOrder(
    id: 'wo-1',
    woNumber: 'WO-1',
    productName: 'Dus Karton',
    barcode: '123',
    targetQuantity: 10,
    status: WorkOrderStatus.inProgress,
    createdAt: DateTime.utc(2026, 10, 14),
    updatedAt: DateTime.utc(2026, 10, 14),
  );
}

ProductionBox _box({
  required String id,
  required int counter,
  required ProductionBoxStatus status,
  required DateTime updatedAt,
  DateTime? inTransitAt,
}) {
  return ProductionBox(
    id: id,
    boxNumber: 'B-001',
    uniqueCode: id,
    qrData: id,
    workOrderId: 'wo-1',
    packagingTypeId: 'pkg-1',
    maxCapacity: 10,
    contentCounter: counter,
    currentStatus: status,
    createdAt: updatedAt,
    updatedAt: updatedAt,
    inTransitAt: inTransitAt,
  );
}
