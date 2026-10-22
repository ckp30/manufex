import 'package:flutter/foundation.dart';
import 'package:thermal_printer_flutter/thermal_printer_flutter.dart';

/// Bluetooth thermal printing through [ThermalPrinterFlutter].
///
/// [bondedDevices] returns nearby or paired BLE printers. Connect one before
/// sending an ESC/POS job with [printBytes].
class PrinterService {
  PrinterService({ThermalPrinterFlutter? printer})
    : _printer = printer ?? ThermalPrinterFlutter();

  final ThermalPrinterFlutter _printer;
  Printer? _active;
  var _permissionsGranted = false;

  bool get isSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;

  Printer? get connectedPrinter => _active;

  /// Asks for Bluetooth access while no printer socket is open.
  ///
  /// Android 12+ throws if the adapter is touched before `BLUETOOTH_CONNECT`
  /// is granted, and that crash closes the activity ("Lost connection to
  /// device"). The grant is therefore requested first. [promptToEnable] is
  /// the only path that opens the system Bluetooth screen; the automatic
  /// floor sync leaves that screen closed so the debug session stays up.
  Future<bool> ensurePermissions({bool promptToEnable = false}) async {
    if (!isSupported) return false;
    if (kIsWeb) {
      _permissionsGranted = true;
      return true;
    }
    try {
      if (!_permissionsGranted) {
        final granted = await _printer.checkBluetoothPermissions();
        if (!granted) return false;
        _permissionsGranted = true;
        // The grant resumes the activity and tears down a socket opened in
        // the same turn. Wait until the adapter is stable before connecting.
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      if (await _printer.isBluetoothEnabled()) return true;
      if (!promptToEnable) return false;
      return await _printer.enableBluetooth();
    } catch (_) {
      return false;
    }
  }

  Future<List<Printer>> bondedDevices() async {
    if (!await ensurePermissions()) return const [];
    return _printer.getPrinters(printerType: PrinterType.bluetooth);
  }

  /// Web Bluetooth chooser. Native platforms return null; use [bondedDevices].
  Future<Printer?> requestBluetoothPrinter() {
    return _printer.requestPrinter(printerType: PrinterType.bluetooth);
  }

  Future<bool> hasOpenLink(Printer printer) async {
    try {
      return await _printer.isConnected(printer: printer);
    } catch (_) {
      return false;
    }
  }

  Future<bool> connect(Printer printer) async {
    final connected = await _printer.connect(printer: printer);
    if (connected) {
      _active = printer.copyWith(isConnected: true);
    }
    return connected;
  }

  Future<void> disconnect() async {
    final current = _active;
    if (current == null) return;
    await _printer.disconnect(printer: current);
    _active = null;
  }

  Future<void> printBytes(
    List<int> bytes, {
    Printer? printer,
    int copies = 1,
  }) async {
    if (!isSupported) {
      throw UnsupportedError(
        'Bluetooth printing is not supported on this platform.',
      );
    }
    var target = printer ?? _active;
    if (target == null) {
      throw StateError('No thermal printer is connected.');
    }
    if (target.type == PrinterType.bluetooth && !await hasOpenLink(target)) {
      final restored = await connect(target);
      if (!restored) {
        throw StateError('No thermal printer is connected.');
      }
      target = _active ?? target;
    }
    await _printer.printBytes(bytes: bytes, printer: target, copies: copies);
    _active = target;
  }
}
