import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/presentation/widgets/scan_reticle.dart';

class WarehouseScannerPage extends StatefulWidget {
  const WarehouseScannerPage({this.returnCode = false, super.key});

  /// Pops the scanned code instead of opening an inbound receipt.
  final bool returnCode;

  @override
  State<WarehouseScannerPage> createState() => _WarehouseScannerPageState();
}

class _WarehouseScannerPageState extends State<WarehouseScannerPage> {
  late final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 500,
    formats: const [BarcodeFormat.qrCode],
  );
  var _handled = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    String? code;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        code = raw;
        break;
      }
    }
    if (code == null) return;
    _handled = true;
    if (widget.returnCode) {
      context.pop(code);
      return;
    }
    final location = Uri(
      path: AppRoutes.warehouseReceipt,
      queryParameters: {'code': code},
    ).toString();
    context.pushReplacement(location);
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
              final message =
                  error.errorDetails?.message ??
                  AppStrings.of(context).cameraUnavailableBox;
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
          const IgnorePointer(child: ScanReticle()),
          SafeArea(
            child: Padding(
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
                      widget.returnCode
                          ? AppStrings.of(context).scanOutboundBox
                          : AppStrings.of(context).scanInboundBoxTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _scanner.toggleTorch(),
                    icon: const Icon(
                      Icons.flash_on_rounded,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
