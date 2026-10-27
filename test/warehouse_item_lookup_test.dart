import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/warehouse/domain/warehouse_item_lookup.dart';
import 'package:manufex/features/warehouse/presentation/warehouse_item_explanation.dart';

void main() {
  test('search groups a product across boxes and ignores other names', () {
    final found = searchWarehouseItems(
      query: ' hous ',
      contents: const [
        WarehouseBoxContent(
          boxId: 'box-2',
          code: 'B-002',
          productName: 'Housing',
          quantity: 10,
        ),
        WarehouseBoxContent(
          boxId: 'box-1',
          code: 'B-001',
          productName: 'Housing',
          quantity: 18,
        ),
        WarehouseBoxContent(
          boxId: 'box-3',
          code: 'B-003',
          productName: 'Carton',
          quantity: 4,
        ),
        WarehouseBoxContent(
          boxId: 'box-1',
          code: 'B-001',
          productName: 'housing',
          quantity: 2,
        ),
      ],
    );

    expect(found, hasLength(1));
    expect(found.single.quantity, 30);
    expect(found.single.boxCount, 2);
    expect(found.single.boxes.map((box) => box.code), ['B-001', 'B-002']);
    expect(found.single.boxes.first.quantity, 20);
    expect(searchWarehouseItems(query: '   ', contents: const []), isEmpty);
  });

  testWidgets('the explanation states stock, box count, and each box', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WarehouseItemExplanation(
            items: [
              WarehouseItemStock(
                productName: 'Housing',
                boxes: [
                  WarehouseBoxHolding(
                    boxId: 'box-1',
                    code: 'B-001',
                    quantity: 18,
                  ),
                  WarehouseBoxHolding(
                    boxId: 'box-2',
                    code: 'B-002',
                    quantity: 10,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      find.text('Housing berjumlah 28 dalam stok gudang.'),
      findsOneWidget,
    );
    expect(find.text('Barang ini ada di 2 box.'), findsOneWidget);
    expect(find.text('B-001 · isi 18'), findsOneWidget);
    expect(find.text('B-002 · isi 10'), findsOneWidget);
  });
}
