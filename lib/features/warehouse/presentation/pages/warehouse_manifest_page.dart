import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_manifest.dart';

class WarehouseManifestPage extends StatefulWidget {
  const WarehouseManifestPage({required this.code, super.key});

  final String code;

  @override
  State<WarehouseManifestPage> createState() => _WarehouseManifestPageState();
}

class _WarehouseManifestPageState extends State<WarehouseManifestPage> {
  final _receipts = sl<WarehouseReceiptService>();
  WarehouseManifest? _manifest;
  String? _error;
  var _saving = false;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    try {
      _manifest = _receipts.lookup(widget.code);
    } on CacheException catch (error) {
      _error = error.message;
    } on NotFoundException catch (error) {
      _error = error.message;
    }
    _loaded = true;
  }

  Future<void> _confirm() async {
    final manifest = _manifest;
    if (manifest == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _receipts.confirm(boxId: manifest.boxId);
      if (!mounted) return;
      setState(() {
        _manifest = saved;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).receiptSaved)),
      );
      context.pop();
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final manifest = _manifest;
    return Scaffold(
      appBar: AppBar(title: Text(text.boxManifest)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (manifest == null)
                  Text(
                    text.phrase(_error ?? 'No box matches this QR code.'),
                    style: const TextStyle(color: AppColors.text),
                  )
                else ...[
                  _Row(
                    label: text.workOrder,
                    value: '${manifest.woNumber} · ${manifest.productName}',
                  ),
                  _Row(label: text.boxNo, value: manifest.boxNumber),
                  _Row(
                    label: text.expectedQty,
                    value: '${manifest.expectedQuantity}',
                  ),
                  const SizedBox(height: 12),
                  _OrderMatch(check: _receipts.checkForBox(manifest.boxId)),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      text.phrase(_error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _confirm,
                    child: Text(text.confirmReceipt),
                  ),
                ],
              ],
            ),
    );
  }
}

class _OrderMatch extends StatelessWidget {
  const _OrderMatch({required this.check});

  final OrderReceiptCheck? check;

  @override
  Widget build(BuildContext context) {
    final current = check;
    if (current == null) return const SizedBox.shrink();
    final text = AppStrings.of(context);
    final color = current.matches ? AppColors.mint : AppColors.rose;
    return Text(
      text.manifestProgress(
        current.targetQuantity,
        current.receivedQuantity,
        matches: current.matches,
      ),
      style: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
