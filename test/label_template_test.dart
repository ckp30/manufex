import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/data/services/label_template_store.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const label = ProductionLabel(
    boxId: 'box-1',
    qrData: 'WO-1042-B-001-1',
    woNumber: 'WO-1042',
    boxNumber: 'B-001',
    quantity: 18,
    detail: ['WO-1042 · Housing · 18'],
  );

  test('the standard template prints the heading and box fields', () async {
    final printer = BluetoothLabelPrinter();
    final payload = String.fromCharCodes(await printer.buildLabelBytes(label));

    expect(payload, contains('MANUFEX'));
    expect(payload, contains('PRODUCTION BOX'));
    expect(payload, contains('WO-1042'));
    expect(payload, contains('B-001'));
    expect(payload, contains('Qty: 18'));
    expect(payload, contains('WO-1042-B-001-1'));
  });

  test('a custom template keeps only the selected lines', () async {
    final printer = BluetoothLabelPrinter();
    const template = LabelTemplate(
      title: 'GUDANG A',
      subtitle: '',
      showWorkOrder: false,
      showBoxNumber: true,
      showQuantity: false,
      showDetail: false,
      showQr: false,
      showPayload: true,
    );
    final payload = String.fromCharCodes(
      await printer.buildLabelBytes(label, template: template),
    );

    expect(payload, contains('GUDANG A'));
    expect(payload, isNot(contains('PRODUCTION BOX')));
    expect(payload, isNot(contains('WO: WO-1042')));
    expect(payload, contains('B-001'));
    expect(payload, isNot(contains('Qty: 18')));
    expect(payload, isNot(contains('Housing')));
    expect(payload, contains('WO-1042-B-001-1'));
  });

  test('the saved template is what the printer reads next', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = LabelTemplateStore(preferences);
    await store.save(
      const LabelTemplate(
        title: 'GUDANG A',
        subtitle: 'ISI',
        showWorkOrder: true,
        showBoxNumber: true,
        showQuantity: true,
        showDetail: true,
        showQr: true,
        showPayload: true,
      ),
    );

    final printer = BluetoothLabelPrinter(templates: store);
    final payload = String.fromCharCodes(await printer.buildLabelBytes(label));
    expect(payload, contains('GUDANG A'));
    expect(payload, contains('ISI'));
    expect(store.read().title, 'GUDANG A');
  });
}
