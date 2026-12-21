import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/catalog/data/services/qc_repack_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/presentation/widgets/bluetooth_printer_sheet.dart';

class RepackPage extends StatefulWidget {
  const RepackPage({super.key});

  @override
  State<RepackPage> createState() => _RepackPageState();
}

class _RepackPageState extends State<RepackPage> {
  final _repack = sl<QcRepackService>();
  final _printer = sl<BoxLabelPrinter>();
  final _workOrders = sl<WorkOrderLocalService>();
  final Set<String> _selected = {};
  String? _message;
  bool _busy = false;
  final _okListKey = GlobalKey();
  final _printerKey = GlobalKey();
  final _sealOkKey = GlobalKey();
  final _repairKey = GlobalKey();

  void _toggle(String id, bool? value) {
    setState(() {
      if (value == true) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
  }

  Future<void> _seal({
    required List<Map<String, dynamic>> tasks,
    required ProductionBoxStatus resultStatus,
  }) async {
    if (_busy) return;
    final selectedTasks = tasks
        .where((t) => _selected.contains(t['id']))
        .toList();
    if (selectedTasks.isEmpty) {
      setState(() => _message = 'Pilih task repack dulu.');
      return;
    }
    final workOrderIds = selectedTasks.map((t) => t['work_order_id']).toSet();
    if (workOrderIds.length != 1) {
      setState(() => _message = 'Pilih task dari work order/produk yang sama.');
      return;
    }
    final total = selectedTasks.fold<int>(
      0,
      (sum, t) => sum + ((t['qty'] as num?)?.toInt() ?? 0),
    );
    if (total != 12) {
      setState(
        () => _message = 'Total qty harus pas 12 pcs (sekarang $total).',
      );
      return;
    }
    if (!_printer.isConnected) {
      setState(
        () => _message = 'Printer belum terhubung. Sambungkan printer dulu sebelum seal QR baru.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final box = await _repack.sealRepackBox(
        taskIds: selectedTasks.map((t) => t['id'] as String).toList(),
        actorRole: 'operator',
        maxCapacity: 12,
        resultStatus: resultStatus,
      );
      final wo = _workOrders.getById(box.workOrderId);
      final label = ProductionLabel(
        boxId: box.id,
        qrData: box.qrData,
        woNumber: wo?.woNumber ?? box.workOrderId,
        boxNumber: box.boxNumber,
        quantity: box.contentCounter,
      );
      String printNote;
      try {
        await _printer.printLabel(label);
        printNote =
            'QR baru dibuat & dicetak: ${box.uniqueCode} (${box.contentCounter} pcs).';
      } catch (_) {
        printNote =
            'QR baru dibuat: ${box.uniqueCode} (${box.contentCounter} pcs). Printer belum siap.';
      }
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _message = printNote;
      });
    } on CacheException catch (e) {
      setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final okTasks = _repack.pendingTasks(type: 'repack_ok');
    final repairTasks = _repack.pendingTasks(type: 'repair');
    final selectedTotal = [...okTasks, ...repairTasks]
        .where((t) => _selected.contains(t['id']))
        .fold<int>(0, (sum, t) => sum + ((t['qty'] as num?)?.toInt() ?? 0));

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            text.indonesian ? 'Repack / Seal Baru' : 'Repack / New Seal',
          ),
          actions: [
            IconButton(
              key: _printerKey,
              tooltip: text.indonesian ? 'Printer' : 'Printer',
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (sheetContext) {
                    return BluetoothPrinterSheet(
                      printer: _printer,
                      onConnectionChanged: (_, _) {
                        if (mounted) setState(() {});
                      },
                    );
                  },
                );
              },
              icon: Icon(
                _printer.isConnected ? Icons.print : Icons.print_disabled,
                color: _printer.isConnected ? AppColors.mint : AppColors.rose,
              ),
            ),
            const ProfileAppBarAction(),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            RolePageGuide(
              role: UserRole.operator,
              route: AppRoutes.repack,
              steps: [
                CoachmarkStep(
                  title: text.indonesian ? 'Pilih task OK' : 'Select OK tasks',
                  body: text.indonesian
                      ? 'Centang task repack OK hasil disposisi QC sampai total 12 pcs.'
                      : 'Check QC OK repack tasks until total is 12 pcs.',
                  key: _okListKey,
                ),
                CoachmarkStep(
                  title: text.indonesian
                      ? 'Hubungkan printer'
                      : 'Connect printer',
                  body: text.indonesian
                      ? 'Pastikan printer terhubung sebelum seal QR baru.'
                      : 'Make sure printer is connected before sealing new QR.',
                  key: _printerKey,
                ),
                CoachmarkStep(
                  title: text.indonesian ? 'Seal QR OK' : 'Seal OK QR',
                  body: text.indonesian
                      ? 'Tekan tombol ini untuk membuat QR baru box QC-Passed.'
                      : 'Press this button to create a new QC-Passed QR box.',
                  key: _sealOkKey,
                ),
                CoachmarkStep(
                  title: text.indonesian ? 'Task repair' : 'Repair task',
                  body: text.indonesian
                      ? 'Untuk barang selesai repair, pilih task repair lalu seal sebagai In-Transit untuk QC ulang.'
                      : 'For repaired goods, select repair task and seal as In-Transit for QC re-inspection.',
                  key: _repairKey,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.indigo.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                'Terpilih: $selectedTotal / 12 pcs',
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              key: _okListKey,
              child: Text(
                'Task OK (siap gabung/repack)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            if (okTasks.isEmpty)
              const Text(
                'Tidak ada task OK pending.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else
              for (final task in okTasks)
                CheckboxListTile(
                  value: _selected.contains(task['id']),
                  onChanged: (v) => _toggle(task['id'] as String, v),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    '${task['qty']} pcs · ${task['source_unique_code'] ?? task['source_box_id']}',
                  ),
                  subtitle: Text(
                    'WO: ${task['work_order_id']} · ${task['status']}',
                  ),
                ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: _sealOkKey,
              onPressed: _busy
                  ? null
                  : () => _seal(
                      tasks: okTasks,
                      resultStatus: ProductionBoxStatus.qcPassed,
                    ),
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Seal QR Baru (OK / QC-Passed)'),
            ),
            const SizedBox(height: 24),
            Container(
              key: _repairKey,
              child: Text(
                'Task Repair (setelah diperbaiki)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            if (repairTasks.isEmpty)
              const Text(
                'Tidak ada task repair pending.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else
              for (final task in repairTasks)
                CheckboxListTile(
                  value: _selected.contains(task['id']),
                  onChanged: (v) => _toggle(task['id'] as String, v),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    '${task['qty']} pcs · ${task['source_unique_code'] ?? task['source_box_id']}',
                  ),
                  subtitle: Text(
                    'WO: ${task['work_order_id']} · ${task['status']}',
                  ),
                ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _seal(
                      tasks: repairTasks,
                      resultStatus: ProductionBoxStatus.inTransit,
                    ),
              icon: const Icon(Icons.build_outlined),
              label: const Text('Seal QR Baru (Repair -> In-Transit QC ulang)'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 16),
              Text(_message!, style: const TextStyle(color: AppColors.mint)),
            ],
          ],
        ),
      ),
    );
  }
}
