import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/catalog/data/services/reject_scan_service.dart';
import 'package:manufex/features/production/presentation/widgets/scan_reticle.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Scans a rejected product and stores that scan as one reject unit.
class QualityScannerPage extends StatefulWidget {
  const QualityScannerPage({super.key});

  @override
  State<QualityScannerPage> createState() => _QualityScannerPageState();
}

class _QualityScannerPageState extends State<QualityScannerPage> {
  static const _cooldown = Duration(milliseconds: 2000);

  late final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 250,
  );
  final _scans = sl<RejectScanService>();
  DateTime? _lastScanAt;
  var _busy = false;
  String? _banner;
  var _bannerIsError = false;
  var _count = 0;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    String? code;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        code = raw;
        break;
      }
    }
    if (code == null) return;
    final now = DateTime.now();
    if (_lastScanAt != null && now.difference(_lastScanAt!) < _cooldown) {
      return;
    }
    _busy = true;
    _lastScanAt = now;
    unawaited(_submit(code));
  }

  Future<void> _submit(String code) async {
    try {
      final saved = await _scans.record(code);
      if (!mounted) return;
      setState(() {
        _count += 1;
        _banner = saved.boxNumber == null
            ? AppStrings.of(context).rejectRecorded
            : AppStrings.of(context).rejectPackedInto(saved.boxNumber!);
        _bannerIsError = false;
      });
      unawaited(HapticFeedback.mediumImpact());
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _banner = AppStrings.of(context).phrase(error.message);
        _bannerIsError = true;
      });
      unawaited(HapticFeedback.heavyImpact());
    }
    try {
      await _scanner.stop().timeout(const Duration(milliseconds: 400));
    } catch (_) {}
    await Future<void>.delayed(_cooldown);
    if (!mounted) return;
    setState(() => _busy = false);
    try {
      await _scanner.start().timeout(const Duration(milliseconds: 400));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scanner,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return ColoredBox(
                color: Colors.black,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      AppStrings.of(context).cameraUnavailable,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                ),
              );
            },
          ),
          const IgnorePointer(child: ScanReticle()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.text,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          AppStrings.of(context).scanRejectTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.of(context).rejectCount(_count),
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _banner ?? AppStrings.of(context).scanRejectHint,
                          style: TextStyle(
                            color: _bannerIsError
                                ? AppColors.rose
                                : AppColors.textMuted,
                            fontWeight: _bannerIsError
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
