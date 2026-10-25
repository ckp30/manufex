import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/presentation/widgets/label_preview.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('preview shows the sample label and its QR', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LabelPreview(template: LabelTemplate.standard)),
      ),
    );

    expect(find.text('MANUFEX'), findsOneWidget);
    expect(find.text('PRODUCTION BOX'), findsOneWidget);
    expect(find.text('WO'), findsOneWidget);
    expect(find.text('TEST'), findsOneWidget);
    expect(find.text('Box No'), findsOneWidget);
    expect(find.text('B-000'), findsOneWidget);
    expect(find.text('Qty'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('TEST · Sample · 1'), findsOneWidget);
    final colons = find.text(':');
    expect(colons, findsNWidgets(3));
    final colonX = tester.getTopLeft(colons.at(0)).dx;
    expect(tester.getTopLeft(colons.at(1)).dx, colonX);
    expect(tester.getTopLeft(colons.at(2)).dx, colonX);
    expect(tester.getTopLeft(find.text('WO')).dx, lessThan(colonX));
    expect(find.text('TEST-LABEL'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('hiding the QR removes it from the preview', (tester) async {
    const template = LabelTemplate(
      title: 'GUDANG A',
      subtitle: '',
      showWorkOrder: true,
      showBoxNumber: false,
      showQuantity: false,
      showDetail: false,
      showQr: false,
      showPayload: false,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LabelPreview(template: template)),
      ),
    );

    expect(find.text('GUDANG A'), findsOneWidget);
    expect(find.text('WO'), findsOneWidget);
    expect(find.text('TEST'), findsOneWidget);
    expect(find.text('Box No'), findsNothing);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('TEST-LABEL'), findsNothing);
  });
}
