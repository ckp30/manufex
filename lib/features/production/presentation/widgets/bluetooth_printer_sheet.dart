import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';

Future<void> showBluetoothPrinterSheet(
  BuildContext context, {
  required BoxLabelPrinter printer,
}) {
  final bloc = context.read<ProductionBloc>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return BluetoothPrinterSheet(
        printer: printer,
        onConnectionChanged: (connected, name) {
          bloc.add(
            ProductionPrinterConnectionChanged(
              connected: connected,
              printerName: name,
            ),
          );
        },
      );
    },
  );
}

class BluetoothPrinterSheet extends StatefulWidget {
  const BluetoothPrinterSheet({
    required this.printer,
    required this.onConnectionChanged,
    super.key,
  });

  final BoxLabelPrinter printer;
  final void Function(bool connected, String name) onConnectionChanged;

  @override
  State<BluetoothPrinterSheet> createState() => _BluetoothPrinterSheetState();
}

class _BluetoothPrinterSheetState extends State<BluetoothPrinterSheet> {
  var _loading = true;
  var _unavailable = false;
  var _printing = false;
  String? _busyAddress;
  String? _error;
  List<NearbyPrinter> _devices = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final scan = await widget.printer.nearbyPrinters(promptToEnable: true);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _unavailable = scan.unavailable;
      _devices = scan.devices;
    });
  }

  Future<void> _toggle(NearbyPrinter device, bool connect) async {
    if (_busyAddress != null) return;
    setState(() {
      _busyAddress = device.address;
      _error = null;
    });
    final connected = connect
        ? await widget.printer.connectDevice(device)
        : await _disconnect();
    if (!mounted) return;
    if (connect && !connected) {
      setState(() {
        _busyAddress = null;
        _error = AppStrings.of(context).couldNotConnectPrinter;
      });
      return;
    }
    setState(() {
      _busyAddress = null;
      _devices = [
        for (final item in _devices)
          item.copyWith(connected: connect && item.address == device.address),
      ];
    });
    widget.onConnectionChanged(connected, device.name);
  }

  Future<bool> _disconnect() async {
    await widget.printer.disconnectDevice();
    return false;
  }

  bool get _printerConnected => _devices.any((device) => device.connected);

  Future<void> _printTest() async {
    if (_printing || !_printerConnected) return;
    final text = AppStrings.of(context);
    setState(() => _printing = true);
    try {
      await widget.printer.printLabel(LabelTemplate.sampleLabel);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.testPrintSent)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.phrase('$error'))));
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _authorize() async {
    if (_busyAddress != null) return;
    setState(() => _error = null);
    final picked = await widget.printer.authorizePrinter();
    if (!mounted || picked == null) return;
    final known = _devices.any((device) => device.address == picked.address);
    if (!known) {
      setState(() => _devices = [..._devices, picked]);
    }
    await _toggle(picked, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bluetooth_rounded, color: AppColors.mint),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text.bluetoothDevices,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: text.refresh,
                onPressed: _loading || _busyAddress != null ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          Text(
            text.nearbyBluetoothHint,
            style: const TextStyle(color: AppColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_unavailable)
            _Notice(message: text.bluetoothUnavailable)
          else if (_devices.isEmpty)
            _Notice(message: text.noBluetoothDevices)
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _devices.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, index) {
                  final device = _devices[index];
                  final busy = _busyAddress == device.address;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      device.connected
                          ? Icons.print_outlined
                          : Icons.print_disabled_outlined,
                      color: device.connected
                          ? AppColors.mint
                          : AppColors.textFaint,
                    ),
                    title: Text(
                      device.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      device.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textFaint),
                    ),
                    trailing: busy
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Switch(
                            value: device.connected,
                            onChanged: _busyAddress == null
                                ? (value) => _toggle(device, value)
                                : null,
                          ),
                  );
                },
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.rose)),
          ],
          if (_printerConnected) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 48),
                foregroundColor: AppColors.mint,
                side: const BorderSide(color: AppColors.mint),
              ),
              onPressed: _printing || _busyAddress != null ? null : _printTest,
              icon: _printing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print_outlined),
              label: Text(text.testPrint),
            ),
          ],
          if (kIsWeb) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _loading || _busyAddress != null ? null : _authorize,
              icon: const Icon(Icons.bluetooth_searching_rounded),
              label: Text(text.findBluetoothDevice),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted, height: 1.4),
      ),
    );
  }
}
