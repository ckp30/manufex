import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/presentation/widgets/bluetooth_printer_sheet.dart';

void main() {
  testWidgets('lists paired printers and toggles the connection', (
    tester,
  ) async {
    final printer = _SheetPrinter();
    String? reportedName;
    bool? reportedConnected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BluetoothPrinterSheet(
            printer: printer,
            onConnectionChanged: (connected, name) {
              reportedConnected = connected;
              reportedName = name;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perangkat Bluetooth'), findsOneWidget);
    expect(find.text('Floor Printer'), findsOneWidget);
    expect(find.text('Spare Printer'), findsOneWidget);
    expect(_switchOf(tester, 'Spare Printer').value, isTrue);
    expect(_switchOf(tester, 'Floor Printer').value, isFalse);
    expect(find.text('Uji cetak label'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Floor Printer'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();

    expect(printer.connected, ['AA:BB']);
    expect(reportedConnected, isTrue);
    expect(reportedName, 'Floor Printer');
    expect(_switchOf(tester, 'Floor Printer').value, isTrue);
    expect(_switchOf(tester, 'Spare Printer').value, isFalse);

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Floor Printer'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();

    expect(printer.disconnected, 1);
    expect(reportedConnected, isFalse);
    expect(_switchOf(tester, 'Floor Printer').value, isFalse);
    expect(find.text('Uji cetak label'), findsNothing);
  });

  testWidgets('keeps the switch off when the printer rejects the connection', (
    tester,
  ) async {
    final printer = _SheetPrinter()..failAddress = 'AA:BB';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BluetoothPrinterSheet(
            printer: printer,
            onConnectionChanged: (connected, name) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Floor Printer'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Printer ini tidak dapat disambungkan.'), findsOneWidget);
    expect(_switchOf(tester, 'Floor Printer').value, isFalse);
  });
}

Switch _switchOf(WidgetTester tester, String name) {
  final tile = find.widgetWithText(ListTile, name);
  return tester.widget<Switch>(
    find.descendant(of: tile, matching: find.byType(Switch)),
  );
}

class _SheetPrinter implements BoxLabelPrinter {
  final connected = <String>[];
  var disconnected = 0;
  String? failAddress;

  @override
  bool get isConnected => false;

  @override
  String? get connectedName => null;

  @override
  Future<bool> ensureConnected({bool promptToEnable = false}) async => false;

  @override
  Future<NearbyPrinterScan> nearbyPrinters({bool promptToEnable = false}) {
    return Future.value(
      const NearbyPrinterScan(
        devices: [
          NearbyPrinter(address: 'AA:BB', name: 'Floor Printer'),
          NearbyPrinter(
            address: 'CC:DD',
            name: 'Spare Printer',
            connected: true,
          ),
        ],
      ),
    );
  }

  @override
  Future<bool> connectDevice(NearbyPrinter device) async {
    connected.add(device.address);
    return device.address != failAddress;
  }

  @override
  Future<void> disconnectDevice() async {
    disconnected++;
  }

  @override
  Future<NearbyPrinter?> authorizePrinter() async => null;

  @override
  Future<void> printLabel(ProductionLabel label) async {}
}
