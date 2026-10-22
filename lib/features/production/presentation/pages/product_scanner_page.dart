import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/production_messages.dart';
import 'package:manufex/features/production/presentation/widgets/scan_reticle.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

class ProductScannerPage extends StatefulWidget {
  const ProductScannerPage({super.key});

  @override
  State<ProductScannerPage> createState() => _ProductScannerPageState();
}

class _ProductScannerPageState extends State<ProductScannerPage> {
  /// Ignores the same product while it is still sitting in the frame.
  static const _captureCooldown = Duration(milliseconds: 2000);

  /// How often a frame is sent to the barcode reader.
  ///
  /// The reader skips every frame during this gap. A multi-second gap makes
  /// the first lock feel late: if the opening frame is still out of focus,
  /// the code is not tried again until the gap ends. 250ms is the scanner
  /// default and keeps that retry short.
  static const _analysisInterval = Duration(milliseconds: 250);

  late final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: _analysisInterval.inMilliseconds,
  );
  final ImagePicker _picker = ImagePicker();
  DateTime? _lastScanAt;
  int? _produced;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _produced = context.read<ProductionBloc>().state.view?.producedQuantity;
  }

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    final code = _firstCode(capture);
    if (code == null) return;
    final now = DateTime.now();
    if (_lastScanAt != null &&
        now.difference(_lastScanAt!) < _captureCooldown) {
      return;
    }
    _busy = true;
    _lastScanAt = now;
    unawaited(_submitCode(code));
  }

  String? _firstCode(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) return raw;
    }
    return null;
  }

  Future<void> _submitCode(String raw) async {
    final code = raw.trim();
    if (code.isEmpty || !mounted) {
      _busy = false;
      return;
    }
    final view = context.read<ProductionBloc>().state.view;
    if (view == null || !view.canScan) {
      _busy = false;
      return;
    }
    setState(() => _busy = true);
    _lastScanAt = DateTime.now();
    context.read<ProductionBloc>().add(ProductionBarcodeScanned(code));
    unawaited(HapticFeedback.mediumImpact());
    // Leave the camera running. Stopping it here forced a cold start before
    // the next code could be read, on top of the capture cooldown.
    if (!mounted) return;
    await Future<void>.delayed(_captureCooldown);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _pauseScanner() async {
    try {
      await _scanner.stop().timeout(const Duration(milliseconds: 400));
    } catch (_) {}
  }

  Future<void> _resumeScanner() async {
    if (!mounted || _busy) return;
    try {
      await _scanner.start().timeout(const Duration(milliseconds: 400));
    } catch (_) {}
  }

  Future<void> _pickFromGallery() async {
    if (_busy) return;
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final capture = await _scanner.analyzeImage(file.path);
    if (!mounted) return;
    final code = capture == null ? null : _firstCode(capture);
    if (code == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).noCodeInPhoto)),
      );
      return;
    }
    await _submitCode(code);
  }

  Future<void> _searchBarcode() async {
    if (_busy) return;
    await _pauseScanner();
    if (!mounted) return;
    final orders =
        context.read<ProductionBloc>().state.view?.workOrders ??
        const <WorkOrder>[];
    final code = await showBarcodeSearchDialog(context, orders: orders);
    if (!mounted) return;
    if (code == null || code.trim().isEmpty) {
      await _resumeScanner();
      return;
    }
    await _submitCode(code);
    if (mounted) await _resumeScanner();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: BlocListener<ProductionBloc, ProductionState>(
        listenWhen: (previous, current) =>
            previous.view?.producedQuantity != current.view?.producedQuantity ||
            previous.view?.bannerToken != current.view?.bannerToken,
        listener: (context, state) {
          final produced = state.view?.producedQuantity;
          if (_produced != null && produced != null && produced > _produced!) {
            unawaited(_ScanBeep.play());
            HapticFeedback.selectionClick();
          }
          _produced = produced;
          final banner = state.view?.banner;
          if (banner == ProductionMessages.barcodeMismatch ||
              banner == ProductionMessages.workOrderClosed) {
            HapticFeedback.heavyImpact();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scanner,
              onDetect: _onDetect,
              errorBuilder: (context, error) {
                final message =
                    error.errorDetails?.message ??
                    AppStrings.of(context).cameraUnavailableScan;
                return ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.text),
                      ),
                    ),
                  ),
                );
              },
            ),
            const IgnorePointer(child: ScanReticle(lift: 48)),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                    child: Row(
                      children: [
                        _RoundButton(
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const Spacer(),
                        Text(
                          AppStrings.of(context).alignCode,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        ValueListenableBuilder<MobileScannerState>(
                          valueListenable: _scanner,
                          builder: (context, scannerState, _) {
                            final torchOn =
                                scannerState.torchState == TorchState.on;
                            return _RoundButton(
                              icon: torchOn
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              onTap:
                                  scannerState.torchState ==
                                      TorchState.unavailable
                                  ? () {}
                                  : () => _scanner.toggleTorch(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ActionPill(
                          icon: Icons.photo_library_rounded,
                          label: AppStrings.of(context).gallery,
                          onTap: _pickFromGallery,
                        ),
                        _ActionPill(
                          icon: Icons.search_rounded,
                          label: AppStrings.of(context).search,
                          onTap: _searchBarcode,
                        ),
                      ],
                    ),
                  ),
                  BlocBuilder<ProductionBloc, ProductionState>(
                    builder: (context, state) {
                      final text = AppStrings.of(context);
                      final view = state.view;
                      final order = view?.workOrder;
                      final box = view?.activeBox;
                      final banner = view?.banner;
                      final progress = box == null || box.maxCapacity == 0
                          ? 0.0
                          : (box.contentCounter / box.maxCapacity).clamp(
                              0.0,
                              1.0,
                            );
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.mint.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    text.packingTarget,
                                    style: const TextStyle(
                                      color: AppColors.mint,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    box == null
                                        ? text.noOpenBox
                                        : box.boxNumber,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                order == null
                                    ? text.waitingScan
                                    : '${order.woNumber} · ${order.productName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                box == null
                                    ? text.scanDetectsOrder
                                    : '${box.contentCounter}/${box.maxCapacity}',
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: box == null ? 16 : 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: Colors.white10,
                                  color: AppColors.mint,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                banner == null
                                    ? text.scanMovesOrder
                                    : text.phrase(banner),
                                style: TextStyle(
                                  color: banner == null
                                      ? AppColors.textMuted
                                      : AppColors.rose,
                                  fontSize: 12,
                                  fontWeight: banner == null
                                      ? FontWeight.w400
                                      : FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets the operator pick a work-order barcode by product name or code.
Future<String?> showBarcodeSearchDialog(
  BuildContext context, {
  required List<WorkOrder> orders,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _BarcodeSearchDialog(orders: orders),
  );
}

class _BarcodeSearchDialog extends StatefulWidget {
  const _BarcodeSearchDialog({required this.orders});

  final List<WorkOrder> orders;

  @override
  State<_BarcodeSearchDialog> createState() => _BarcodeSearchDialogState();
}

class _BarcodeSearchDialogState extends State<_BarcodeSearchDialog> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<WorkOrder> get _matches {
    final needle = _query.text.trim().toLowerCase();
    final open = [
      for (final order in widget.orders)
        if (order.status != WorkOrderStatus.closed &&
            order.barcode.trim().isNotEmpty)
          order,
    ]..sort((a, b) => a.productName.compareTo(b.productName));
    if (needle.isEmpty) return open;
    return [
      for (final order in open)
        if (order.productName.toLowerCase().contains(needle) ||
            order.barcode.toLowerCase().contains(needle) ||
            order.woNumber.toLowerCase().contains(needle))
          order,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final matches = _matches;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(text.searchBarcode),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _query,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: text.productOrBarcode,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  text.noMatchingBarcode,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: matches.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final order = matches[index];
                    return ListTile(
                      tileColor: AppColors.surfaceHigh,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Text(order.productName),
                      subtitle: Text('${order.woNumber} · ${order.barcode}'),
                      onTap: () => Navigator.pop(context, order.barcode),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(text.cancel),
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: AppColors.mint),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: AppColors.text, size: 22),
        ),
      ),
    );
  }
}

/// Short beep played when a scan is accepted.
class _ScanBeep {
  static const _channel = MethodChannel('com.manufex.manufex/scan_beep');

  static Future<void> play() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod<void>('beep');
        return;
      } catch (_) {}
    }
    await SystemSound.play(SystemSoundType.click);
  }
}
