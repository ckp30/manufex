import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/catalog/data/services/qc_inspection_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/presentation/widgets/scan_reticle.dart';
import 'package:manufex/features/sop/sop_checklist.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QcInspectionPanel extends StatefulWidget {
  const QcInspectionPanel({super.key});

  /// Guide anchors. Static so the QC page can build a tour that activates the
  /// inspection tab before focusing each target.
  static final qrKey = GlobalKey();
  static final queueKey = GlobalKey();
  static final inspectKey = GlobalKey();
  static final observeKey = GlobalKey();

  @override
  State<QcInspectionPanel> createState() => _QcInspectionPanelState();
}

class _QcInspectionPanelState extends State<QcInspectionPanel> {
  final _qc = sl<QcInspectionService>();
  final _qr = TextEditingController();
  final _sample = TextEditingController(text: '5');
  final _passed = TextEditingController(text: '5');
  final _rework = TextEditingController(text: '0');
  final _rejected = TextEditingController(text: '0');
  String? _selectedBoxId;
  String? _message;

  @override
  void dispose() {
    _qr.dispose();
    _sample.dispose();
    _passed.dispose();
    _rework.dispose();
    _rejected.dispose();
    super.dispose();
  }

  void _selectByQr(String raw) {
    final text = AppStrings.of(context);
    final code = raw.trim();
    if (code.isEmpty) {
      setState(() {
        _message = text.indonesian
            ? 'Masukkan atau scan QR box dulu.'
            : 'Enter or scan a box QR first.';
      });
      return;
    }
    final queue = _qc.inspectionQueue();
    ProductionBoxModel? match;
    for (final box in queue) {
      if (box.uniqueCode == code ||
          box.qrData == code ||
          box.boxNumber == code ||
          box.id == code) {
        match = box;
        break;
      }
    }
    setState(() {
      if (match == null) {
        _selectedBoxId = null;
        _message = text.indonesian
            ? 'QR box tidak ditemukan di antrean In-Transit.'
            : 'Box QR not found in the In-Transit queue.';
      } else {
        _selectedBoxId = match.id;
        _message = text.indonesian
            ? 'Box dipilih: ${match.uniqueCode}'
            : 'Box selected: ${match.uniqueCode}';
      }
    });
  }

  Future<void> _scanQr() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _QrScanDialog(),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    _qr.text = code.trim();
    _selectByQr(code);
  }

  Future<void> _disposeObservation(String boxId) async {
    final ok = TextEditingController(text: '0');
    final rework = TextEditingController(text: '0');
    final reject = TextEditingController(text: '0');
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disposisi Observasi'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ok,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty OK'),
              ),
              TextField(
                controller: rework,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty Rework'),
              ),
              TextField(
                controller: reject,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty Reject'),
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    void disposeControllers() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ok.dispose();
        rework.dispose();
        reject.dispose();
        note.dispose();
      });
    }

    if (confirmed != true) {
      disposeControllers();
      return;
    }
    try {
      await _qc.recordDisposition(
        boxId: boxId,
        okQty: int.tryParse(ok.text.trim()) ?? 0,
        reworkQty: int.tryParse(rework.text.trim()) ?? 0,
        rejectQty: int.tryParse(reject.text.trim()) ?? 0,
        note: note.text,
      );
      if (!mounted) return;
      setState(() {
        _message = 'Disposisi tersimpan. Task repack/repair dibuat (menunggu eksekusi operator).';
      });
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    } finally {
      disposeControllers();
    }
  }

  Future<void> _submit(QcInspectionKind kind) async {
    final boxId = _selectedBoxId;
    if (boxId == null) {
      setState(() => _message = 'Pilih box inspeksi dulu.');
      return;
    }
    try {
      final result = await _qc.recordInspection(
        boxId: boxId,
        kind: kind,
        sampleSize: int.tryParse(_sample.text.trim()) ?? 0,
        passedQty: int.tryParse(_passed.text.trim()) ?? 0,
        reworkQty: int.tryParse(_rework.text.trim()) ?? 0,
        rejectedQty: int.tryParse(_rejected.text.trim()) ?? 0,
      );
      setState(() {
        _message =
            '${result.disposition.name}'
            '${result.coaText.isEmpty ? '' : ' · ${result.coaText}'}';
        _selectedBoxId = null;
      });
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _flagObservation() async {
    final boxId = _selectedBoxId;
    if (boxId == null) {
      setState(() => _message = 'Pilih box inspeksi dulu.');
      return;
    }
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tandai Observasi'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'Alasan observasi',
            hintText: 'Contoh: barang NG lolos scan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(reasonController.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      reasonController.dispose();
    });
    if (reason == null) return;
    try {
      await _qc.flagForObservation(boxId: boxId, reason: reason);
      if (!mounted) return;
      setState(() {
        _message = 'Box dipindahkan ke observasi.';
        _selectedBoxId = null;
      });
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final queue = _qc.inspectionQueue();
    final history = _qc.inspections();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SopChecklistCard(role: UserRole.qualityControl),
        const SizedBox(height: 12),
        Container(
          key: QcInspectionPanel.queueKey,
          child: Text(
            'Antrean inspeksi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          key: QcInspectionPanel.qrKey,
          children: [
            Expanded(
              child: TextField(
                controller: _qr,
                decoration: InputDecoration(
                  labelText: text.indonesian
                      ? 'Scan / input QR box'
                      : 'Scan / enter box QR',
                  hintText: text.indonesian
                      ? 'Kode unik / QR box In-Transit'
                      : 'Unique code / In-Transit box QR',
                  prefixIcon: const Icon(Icons.qr_code_2_rounded),
                ),
                onSubmitted: _selectByQr,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: text.indonesian ? 'Scan kamera' : 'Scan camera',
              onPressed: _scanQr,
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
            IconButton.outlined(
              tooltip: text.indonesian ? 'Cari box' : 'Find box',
              onPressed: () => _selectByQr(_qr.text),
              icon: const Icon(Icons.search_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (queue.isEmpty)
          const Text(
            'Tidak ada box In-Transit.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        if (queue.isNotEmpty)
          RadioGroup<String>(
            groupValue: _selectedBoxId,
            onChanged: (value) => setState(() => _selectedBoxId = value),
            child: Column(
              children: [
                for (final box in queue)
                  RadioListTile<String>(
                    value: box.id,
                    title: Text(box.uniqueCode),
                    subtitle: Text(
                      'Box ${box.boxNumber} · ${box.contentCounter} pcs',
                    ),
                  ),
              ],
            ),
          ),
        TextField(
          controller: _sample,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Sample size'),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _passed,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Passed'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _rework,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rework'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _rejected,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rejected'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              key: QcInspectionPanel.inspectKey,
              onPressed: () => _submit(QcInspectionKind.inLine),
              child: const Text('In-Line QC'),
            ),
            OutlinedButton(
              onPressed: () => _submit(QcInspectionKind.finalInspection),
              child: const Text('Final QC'),
            ),
            OutlinedButton.icon(
              key: QcInspectionPanel.observeKey,
              onPressed: _flagObservation,
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Tandai Observasi'),
            ),
          ],
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: const TextStyle(color: AppColors.mint)),
        ],
        const SizedBox(height: 16),
        Text('Box Observasi', style: Theme.of(context).textTheme.titleMedium),
        Builder(
          builder: (context) {
            final observation = _qc.observationQueue();
            if (observation.isEmpty) {
              return const Text(
                'Tidak ada box observasi.',
                style: TextStyle(color: AppColors.textMuted),
              );
            }
            return Column(
              children: [
                for (final box in observation)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(box.uniqueCode),
                    subtitle: Text(
                      'Box ${box.boxNumber} · ${box.contentCounter} pcs',
                    ),
                    trailing: TextButton(
                      onPressed: () => _disposeObservation(box.id),
                      child: const Text('Disposisi'),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Riwayat inspeksi',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final row in history.take(10))
          ListTile(
            dense: true,
            title: Text(row.boxId),
            subtitle: Text(
              '${row.kind.name} · ${row.disposition.name}'
              '${row.coaText.isEmpty ? '' : ' · CoA'}',
            ),
          ),
      ],
    );
  }
}

class _QrScanDialog extends StatefulWidget {
  const _QrScanDialog();

  @override
  State<_QrScanDialog> createState() => _QrScanDialogState();
}

class _QrScanDialogState extends State<_QrScanDialog> {
  late final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 500,
    formats: const [BarcodeFormat.qrCode],
  );
  var _handled = false;

  @override
  void dispose() {
    _controller.dispose();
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
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              final message =
                  error.errorDetails?.message ??
                  (text.indonesian
                      ? 'Kamera tidak tersedia.'
                      : 'Camera unavailable.');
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
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  text.indonesian
                      ? 'Scan QR box inspeksi'
                      : 'Scan inspection box QR',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
