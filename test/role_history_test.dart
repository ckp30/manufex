import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/catalog/presentation/widgets/box_content_history.dart';
import 'package:manufex/features/catalog/presentation/widgets/reject_history_list.dart';

void main() {
  testWidgets('box content history lists the products inside a box', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoxContentHistory(
            entries: [
              BoxContentEntry(
                boxNumber: 'B-001',
                productName: 'Dus Karton',
                quantity: 8,
                at: DateTime.utc(2026, 10, 14, 2),
                contents: const ['Dus Karton · 8'],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Riwayat isi box'), findsOneWidget);
    expect(find.text('Riwayat reject'), findsNothing);
    expect(find.text('Dus Karton'), findsOneWidget);
    expect(find.text('B-001'), findsOneWidget);
    expect(find.text('Dus Karton · 8'), findsOneWidget);
    expect(find.text('8 pcs'), findsOneWidget);
  });

  testWidgets('reject history lists scanned rejects', (tester) async {
    final scanned = DateTime.utc(2026, 10, 14, 3);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RejectHistoryList(
            scans: [
              RejectScanModel(
                id: 'scan-1',
                barcode: '123',
                workOrderId: 'wo-1',
                productName: 'Dus Karton',
                createdAt: scanned,
                updatedAt: scanned,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Riwayat reject'), findsOneWidget);
    expect(find.text('Riwayat isi box'), findsNothing);
    expect(find.text('Dus Karton'), findsOneWidget);
    expect(find.text('1 reject'), findsOneWidget);
  });
}
