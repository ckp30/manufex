import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/catalog/data/services/qc_inspection_service.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class QcInspectionPanel extends StatefulWidget {
  const QcInspectionPanel({super.key});

  @override
  State<QcInspectionPanel> createState() => _QcInspectionPanelState();
}

class _QcInspectionPanelState extends State<QcInspectionPanel> {
  final _qc = sl<QcInspectionService>();
  final _sample = TextEditingController(text: '5');
  final _passed = TextEditingController(text: '5');
  final _rework = TextEditingController(text: '0');
  final _rejected = TextEditingController(text: '0');
  String? _selectedBoxId;
  String? _message;

  @override
  void dispose() {
    _sample.dispose();
    _passed.dispose();
    _rework.dispose();
    _rejected.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final queue = _qc.inspectionQueue();
    final history = _qc.inspections();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SopChecklistCard(role: UserRole.qualityControl),
        const SizedBox(height: 12),
        Text('Antrean inspeksi', style: Theme.of(context).textTheme.titleMedium),
        if (queue.isEmpty)
          const Text(
            'Tidak ada box In-Transit.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        for (final box in queue)
          RadioListTile<String>(
            value: box.id,
            groupValue: _selectedBoxId,
            onChanged: (value) => setState(() => _selectedBoxId = value),
            title: Text(box.uniqueCode),
            subtitle: Text('Box ${box.boxNumber} · ${box.contentCounter} pcs'),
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
          children: [
            FilledButton(
              onPressed: () => _submit(QcInspectionKind.inLine),
              child: const Text('In-Line QC'),
            ),
            OutlinedButton(
              onPressed: () => _submit(QcInspectionKind.finalInspection),
              child: const Text('Final QC'),
            ),
          ],
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: const TextStyle(color: AppColors.mint)),
        ],
        const SizedBox(height: 16),
        Text('Riwayat inspeksi', style: Theme.of(context).textTheme.titleMedium),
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
