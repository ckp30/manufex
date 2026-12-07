import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/printer/printer_service.dart';
import 'package:manufex/features/production/data/services/label_template_store.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:thermal_printer_flutter/thermal_printer_flutter.dart';

/// A Bluetooth device the production line can use as a label printer.
class NearbyPrinter {
  const NearbyPrinter({
    required this.address,
    required this.name,
    this.connected = false,
  });

  final String address;
  final String name;
  final bool connected;

  NearbyPrinter copyWith({bool? connected}) {
    return NearbyPrinter(
      address: address,
      name: name,
      connected: connected ?? this.connected,
    );
  }
}

/// Result of asking the phone which Bluetooth printers it can reach.
class NearbyPrinterScan {
  const NearbyPrinterScan({required this.devices, this.unavailable = false});

  final List<NearbyPrinter> devices;

  /// Bluetooth is off, permission was denied, or this platform cannot list it.
  final bool unavailable;
}

abstract class BoxLabelPrinter {
  bool get isConnected;

  /// Name of the printer last chosen, including after it is disconnected.
  String? get connectedName;

  Future<bool> ensureConnected({bool promptToEnable = false});

  Future<NearbyPrinterScan> nearbyPrinters({bool promptToEnable = false});

  Future<bool> connectDevice(NearbyPrinter device);

  Future<void> disconnectDevice();

  /// Opens the system chooser on the web. Native platforms return null.
  Future<NearbyPrinter?> authorizePrinter();

  Future<void> printLabel(ProductionLabel label);
}

class PrinterException implements Exception {
  const PrinterException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Bluetooth thermal labels for a full production box.
///
/// The operator picks a paired printer from the floor. Until one is chosen,
/// the line still tries the printer named in [AppConstants.thermalPrinterName]
/// (or [AppConstants.thermalPrinterAddress] when that is set). A manual
/// disconnect stays disconnected until the operator turns that printer on
/// again.
class BluetoothLabelPrinter implements BoxLabelPrinter {
  BluetoothLabelPrinter({
    PrinterService? printer,
    LabelTemplateStore? templates,
  }) : _printer = printer ?? PrinterService(),
       _templates = templates;

  final PrinterService _printer;
  final LabelTemplateStore? _templates;
  CapabilityProfile? _profile;
  Future<void> _queue = Future<void>.value();
  Printer? _selected;
  var _userDisconnected = false;

  @override
  bool get isConnected {
    if (_userDisconnected) return false;
    return _printer.connectedPrinter != null;
  }

  @override
  String? get connectedName => _labelOf(
    _userDisconnected ? _selected : _printer.connectedPrinter ?? _selected,
  );

  @override
  Future<bool> ensureConnected({bool promptToEnable = false}) async {
    try {
      if (!_printer.isSupported || _userDisconnected) return false;
      final current = _printer.connectedPrinter;
      if (current != null) {
        _selected ??= current;
        if (await _printer.hasOpenLink(current)) {
          return !_userDisconnected;
        }
        // The connect-permission dialog often drops the socket on resume.
        // Reopen the same printer without asking for permission again.
        final restored = await _printer.connect(current);
        if (_userDisconnected) {
          await _printer.disconnect();
          return false;
        }
        if (restored) _selected = current;
        return restored;
      }
      if (!await _printer.ensurePermissions(promptToEnable: promptToEnable)) {
        return false;
      }
      final devices = await _printer.bondedDevices();
      final selected = _selected;
      final match = selected == null
          ? _findDefined(devices)
          : _findAddress(devices, selected.bleAddress) ?? selected;
      if (match == null) return false;
      final connected = await _printer.connect(match);
      if (_userDisconnected) {
        await _printer.disconnect();
        return false;
      }
      if (connected) _selected = match;
      return connected;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<NearbyPrinterScan> nearbyPrinters({
    bool promptToEnable = false,
  }) async {
    try {
      if (!_printer.isSupported) {
        return const NearbyPrinterScan(devices: [], unavailable: true);
      }
      if (!await _printer.ensurePermissions(promptToEnable: promptToEnable)) {
        return const NearbyPrinterScan(devices: [], unavailable: true);
      }
      final devices = await _printer.bondedDevices();
      final active = _printer.connectedPrinter;
      final open =
          !_userDisconnected &&
          active != null &&
          await _printer.hasOpenLink(active);
      final seen = <String>{};
      final list = <NearbyPrinter>[];
      for (final device in devices) {
        final printer = _asNearby(device, open: open, active: active);
        if (printer == null || !seen.add(printer.address)) continue;
        list.add(printer);
      }
      if (open && active != null) {
        final current = _asNearby(active, open: true, active: active)!;
        if (seen.add(current.address)) {
          list.add(current);
        }
      }
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return NearbyPrinterScan(devices: list);
    } catch (_) {
      return const NearbyPrinterScan(devices: [], unavailable: true);
    }
  }

  @override
  Future<bool> connectDevice(NearbyPrinter device) async {
    try {
      if (!_printer.isSupported) return false;
      final address = device.address.trim();
      if (address.isEmpty) return false;
      if (!await _printer.ensurePermissions(promptToEnable: true)) {
        return false;
      }
      final target = Printer(
        type: PrinterType.bluetooth,
        name: device.name,
        bleAddress: address,
      );
      final current = _printer.connectedPrinter;
      if (current != null &&
          current.bleAddress.trim().toLowerCase() != address.toLowerCase()) {
        await _printer.disconnect();
      }
      final connected = await _printer.connect(target);
      if (!connected) return false;
      _userDisconnected = false;
      _selected = target;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> disconnectDevice() async {
    _userDisconnected = true;
    try {
      await _printer.disconnect();
    } catch (_) {}
  }

  @override
  Future<NearbyPrinter?> authorizePrinter() async {
    try {
      final printer = await _printer.requestBluetoothPrinter();
      if (printer == null) return null;
      return _asNearby(printer, open: false, active: null);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> printLabel(ProductionLabel label) {
    final result = _queue.then((_) => _printLabel(label));
    _queue = result.then((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<List<int>> buildLabelBytes(
    ProductionLabel label, {
    LabelTemplate? template,
  }) async {
    final layout = template ?? _templates?.read() ?? LabelTemplate.standard;
    final generator = Generator(PaperSize.mm58, await _capability());
    const center = PosStyles(align: PosAlign.center);
    const centerBold = PosStyles(align: PosAlign.center, bold: true);
    const hero = PosStyles(
      align: PosAlign.center,
      bold: true,
      height: PosTextSize.size2,
      width: PosTextSize.size2,
    );
    final bytes = <int>[...generator.text(layout.title, styles: hero)];
    final subtitle = layout.subtitle.trim();
    if (subtitle.isNotEmpty) {
      bytes.addAll(generator.text(subtitle, styles: centerBold));
    }
    bytes.addAll(generator.hr());
    if (layout.showWorkOrder) {
      bytes.addAll(generator.text('WO: ${label.woNumber}', styles: centerBold));
    }
    if (layout.showBoxNumber) {
      bytes.addAll(generator.text('Box No: ${label.boxNumber}', styles: hero));
    }
    if (layout.showQuantity) {
      bytes.addAll(generator.text('Qty: ${label.quantity}', styles: hero));
    }
    if (layout.showDetail) {
      for (final line in label.detail) {
        bytes.addAll(generator.text(line, styles: center));
      }
    }
    if (layout.showQr || layout.showPayload) {
      bytes.addAll(generator.feed(1));
    }
    if (layout.showQr) {
      bytes.addAll(
        generator.qrcode(
          label.qrData,
          align: PosAlign.center,
          size: QRSize.size5,
          cor: QRCorrection.M,
        ),
      );
      if (layout.showPayload) {
        bytes.addAll(generator.feed(2));
      }
    }
    if (layout.showPayload) {
      bytes.addAll(generator.text(label.qrData, styles: center));
    }
    bytes
      ..addAll(generator.feed(2))
      ..addAll(generator.cut());
    return bytes;
  }

  Future<void> _printLabel(ProductionLabel label) async {
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final connected = await ensureConnected();
        if (!connected) {
          final name = connectedName ?? AppConstants.thermalPrinterName;
          throw PrinterException('Printer "$name" is not connected.');
        }
        final bytes = await buildLabelBytes(label);
        await _printer.printBytes(bytes);
        return;
      } catch (error) {
        lastError = error;
      }
    }
    if (lastError is PrinterException) throw lastError;
    final name = connectedName ?? AppConstants.thermalPrinterName;
    throw PrinterException('Could not print on $name.');
  }

  Future<CapabilityProfile> _capability() async {
    return _profile ??= await CapabilityProfile.load();
  }

  Printer? _findDefined(List<Printer> devices) {
    for (final device in devices) {
      if (_isDefined(device)) return device;
    }
    return null;
  }

  Printer? _findAddress(List<Printer> devices, String address) {
    final needle = address.trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final device in devices) {
      if (device.bleAddress.trim().toLowerCase() == needle) return device;
    }
    return null;
  }

  NearbyPrinter? _asNearby(
    Printer device, {
    required bool open,
    required Printer? active,
  }) {
    final address = device.bleAddress.trim();
    if (address.isEmpty) return null;
    final connected =
        open &&
        active != null &&
        active.bleAddress.trim().toLowerCase() == address.toLowerCase();
    return NearbyPrinter(
      address: address,
      name: _labelOf(device) ?? address,
      connected: connected,
    );
  }

  String? _labelOf(Printer? printer) {
    if (printer == null) return null;
    final name = printer.name.trim();
    if (name.isNotEmpty) return name;
    final address = printer.bleAddress.trim();
    return address.isEmpty ? null : address;
  }

  bool _isDefined(Printer printer) {
    final address = AppConstants.thermalPrinterAddress.trim().toLowerCase();
    if (address.isNotEmpty &&
        printer.bleAddress.trim().toLowerCase() == address) {
      return true;
    }
    final name = AppConstants.thermalPrinterName.trim().toLowerCase();
    return printer.name.trim().toLowerCase() == name;
  }
}
