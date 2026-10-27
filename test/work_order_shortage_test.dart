import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/features/admin/presentation/widgets/admin_shortage_panel.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/work_order_shortage.dart';

void main() {
  test('only work orders under the scanned target are listed', () {
    final rows = matchWorkOrderShortages(
      [
        _order(id: 'a', number: 'WO-2', name: 'Botol', target: 10),
        _order(id: 'b', number: 'WO-1', name: 'Dus', target: 8),
        _order(id: 'c', number: 'WO-3', name: 'Tutup', target: 4),
      ],
      (id) => switch (id) {
        'a' => 3,
        'c' => 4,
        _ => 9,
      },
    );

    expect(rows, hasLength(1));
    expect(rows.single.name, 'Botol');
    expect(rows.single.target, 10);
    expect(rows.single.completed, 3);
    expect(rows.single.shortage, 7);
  });

  testWidgets('the shortage table shows name, target, finished, and gap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: AdminShortagePanel(
            rows: [
              WorkOrderShortage(
                name: 'Dus Karton',
                workOrderNumber: 'WO-9',
                target: 20,
                completed: 12,
                shortage: 8,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Nama'), findsOneWidget);
    expect(find.text('Target work order'), findsOneWidget);
    expect(find.text('Total selesai'), findsOneWidget);
    expect(find.text('Jumlah kekurangan'), findsOneWidget);
    expect(find.text('Dus Karton'), findsOneWidget);
    expect(find.text('WO-9'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
  });
}

WorkOrder _order({
  required String id,
  required String number,
  required String name,
  required int target,
}) {
  final now = DateTime(2026, 10, 20);
  return WorkOrder(
    id: id,
    woNumber: number,
    productName: name,
    barcode: id,
    targetQuantity: target,
    status: WorkOrderStatus.open,
    createdAt: now,
    updatedAt: now,
  );
}
