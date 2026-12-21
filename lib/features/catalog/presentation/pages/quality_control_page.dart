import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/services/qc_inspection_service.dart';
import 'package:manufex/features/catalog/data/services/reject_scan_service.dart';
import 'package:manufex/features/catalog/presentation/widgets/qc_inspection_panel.dart';
import 'package:manufex/features/catalog/presentation/widgets/reject_history_list.dart';
import 'package:manufex/features/production/presentation/widgets/bluetooth_printer_sheet.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Quality control home. Passed barcodes are scanned on the production line.
/// Rejected barcodes are packed here into a mixed reject box and printed with
/// a reject QR for repair stock.
class QualityControlPage extends StatefulWidget {
  const QualityControlPage({super.key});

  @override
  State<QualityControlPage> createState() => _QualityControlPageState();
}

class _QualityControlPageState extends State<QualityControlPage>
    with TickerProviderStateMixin {
  final _scans = sl<RejectScanLocalService>();
  final _recorder = sl<RejectScanService>();
  final _printer = sl<BoxLabelPrinter>();
  final _code = TextEditingController();
  late List<RejectScanModel> _rejects = _scans.newestFirst();
  late List<RejectRepairBox> _open = _scans.openBoxes();
  late List<RejectRepairBox> _repairBoxes = _scans.repairBoxes();
  late var _printerConnected = _printer.isConnected;
  late String? _printerName = _printer.connectedName;
  late final StreamSubscription<dynamic> _changes;
  late final TabController _tabController;
  final _rejectScanKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _changes = _scans.watch().listen((_) => _reload());
    unawaited(_refresh());
    unawaited(_syncPrinter());
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    _tabController.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _syncPrinter() async {
    final connected = await _printer.ensureConnected();
    if (!mounted) return;
    setState(() {
      _printerConnected = connected;
      _printerName = _printer.connectedName;
    });
  }

  Future<void> _showPrinterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return BluetoothPrinterSheet(
          printer: _printer,
          onConnectionChanged: (connected, name) {
            if (!mounted) return;
            setState(() {
              _printerConnected = connected;
              _printerName = name;
            });
          },
        );
      },
    );
  }

  Future<void> _print(RejectRepairBox box) async {
    final label = _recorder.labelFor(box);
    try {
      await _printer.printLabel(label);
      if (!mounted) return;
      _snack(
        AppStrings.of(context)
            .labelPrinted(label.boxNumber, label.woNumber, label.quantity),
      );
    } catch (error) {
      if (!mounted) return;
      _snack(AppStrings.of(context).phrase('$error'));
    }
    if (!mounted) return;
    setState(() {
      _printerConnected = _printer.isConnected;
      _printerName = _printer.connectedName;
    });
  }

  Future<void> _refresh() async {
    await sl<SupabaseCrudSync>().sync();
    if (!mounted) return;
    _reload();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _rejects = _scans.newestFirst();
      _open = _scans.openBoxes();
      _repairBoxes = _scans.repairBoxes();
    });
  }

  Future<void> _seal(RejectRepairBox box) async {
    try {
      final sealed = await _recorder.sealBox(box.boxNumber);
      if (!mounted) return;
      unawaited(_print(sealed));
      await _openBox(sealed);
    } on CacheException catch (error) {
      if (!mounted) return;
      _snack(AppStrings.of(context).phrase(error.message));
    }
  }

  Future<void> _find() async {
    final text = AppStrings.of(context);
    final match = _scans.findRepairBox(_code.text);
    if (match == null) {
      _snack(text.phrase('QR reject tidak ditemukan.'));
      return;
    }
    await _openBox(match);
  }

  Future<void> _openBox(RejectRepairBox box) async {
    final stage = await showDialog<RepairStage>(
      context: context,
      builder: (context) =>
          _RejectRepairDialog(box: box, onPrint: () => _print(box)),
    );
    if (stage == null || !mounted) return;
    try {
      await _recorder.setBoxStage(rawCode: box.boxNumber, stage: stage);
    } on NotFoundException catch (error) {
      if (!mounted) return;
      _snack(AppStrings.of(context).phrase(error.message));
    } on CacheException catch (error) {
      if (!mounted) return;
      _snack(AppStrings.of(context).phrase(error.message));
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _activateTab(int index) async {
    if (_tabController.index == index) return;
    // Jump instantly: the spotlight itself still morphs over 350ms.
    _tabController.animateTo(index, duration: Duration.zero);
  }

  List<CoachmarkStep> _guideSteps(bool indonesian) {
    String t(String id, String en) => indonesian ? id : en;
    return [
      CoachmarkStep(
        title: t('Scan/Input QR', 'Scan/enter QR'),
        body: t(
          'Scan atau masukkan QR box In-Transit untuk memilih box.',
          'Scan or enter an In-Transit box QR to select a box.',
        ),
        key: QcInspectionPanel.qrKey,
        onActivate: () => _activateTab(0),
      ),
      CoachmarkStep(
        title: t('Pilih antrean', 'Select queue'),
        body: t(
          'Pilih box dari antrean inspeksi In-Transit.',
          'Select a box from the In-Transit inspection queue.',
        ),
        key: QcInspectionPanel.queueKey,
        onActivate: () => _activateTab(0),
      ),
      CoachmarkStep(
        title: t('Submit QC', 'Submit QC'),
        body: t(
          'Isi sample/hasil lalu submit In-Line/Final QC.',
          'Fill sample/results then submit In-Line/Final QC.',
        ),
        key: QcInspectionPanel.inspectKey,
        onActivate: () => _activateTab(0),
      ),
      CoachmarkStep(
        title: t('Observasi / Disposisi', 'Observation / disposition'),
        body: t(
          'Tandai observasi lalu buka box observasi untuk disposisi OK/Rework/Reject.',
          'Flag observation then open the observed box to set OK/Rework/Reject disposition.',
        ),
        key: QcInspectionPanel.observeKey,
        onActivate: () => _activateTab(0),
      ),
      CoachmarkStep(
        title: t('Reject / Repair', 'Reject / Repair'),
        body: t(
          'Scan produk reject di tab ini untuk packing box repair.',
          'Scan rejected products on this tab to pack a repair box.',
        ),
        key: _rejectScanKey,
        onActivate: () => _activateTab(1),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final tone = _printerConnected ? AppColors.mint : AppColors.rose;
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(text.qualityControl),
          actions: [
            RolePageGuide(
              role: UserRole.qualityControl,
              route: AppRoutes.quality,
              steps: _guideSteps(text.indonesian),
            ),
            IconButton(
              tooltip: text.bluetoothDevices,
              onPressed: _showPrinterSheet,
              icon: Icon(
                _printerConnected
                    ? Icons.bluetooth_connected
                    : Icons.bluetooth_disabled,
                color: tone,
              ),
            ),
            const ProfileAppBarAction(),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppColors.indigo,
            dividerColor: Colors.transparent,
            labelColor: AppColors.text,
            unselectedLabelColor: AppColors.textMuted,
            tabs: [
              Tab(text: text.indonesian ? 'Inspeksi' : 'Inspection'),
              Tab(
                text: text.indonesian ? 'Reject / Repair' : 'Reject / Repair',
              ),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            RefreshIndicator(
              color: AppColors.indigo,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  if (sl.isRegistered<QcInspectionService>())
                    const QcInspectionPanel()
                  else
                    Text(
                      text.indonesian
                          ? 'Layanan inspeksi tidak tersedia.'
                          : 'Inspection service is unavailable.',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                ],
              ),
            ),
            RefreshIndicator(
              color: AppColors.indigo,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _showPrinterSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tone.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _printerConnected
                                ? Icons.print_outlined
                                : Icons.print_disabled,
                            size: 18,
                            color: tone,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              text.printerStatus(
                                _printerName ?? AppConstants.thermalPrinterName,
                                connected: _printerConnected,
                              ),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.indigo.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text.finishedAndReject,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text.finishedAndRejectBody,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    key: _rejectScanKey,
                    onPressed: () => context.push(AppRoutes.qualityScan),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: Text(text.scanRejectProduct),
                  ),
                  const SizedBox(height: 20),
                  _OpenRejectBoxes(boxes: _open, onSeal: _seal),
                  const SizedBox(height: 20),
                  _RepairStockSection(
                    boxes: _repairBoxes,
                    code: _code,
                    onFind: _find,
                    onOpen: _openBox,
                  ),
                  const SizedBox(height: 20),
                  RejectHistoryList(scans: _rejects),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenRejectBoxes extends StatelessWidget {
  const _OpenRejectBoxes({required this.boxes, required this.onSeal});

  final List<RejectRepairBox> boxes;
  final ValueChanged<RejectRepairBox> onSeal;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.rejectPacking,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        if (boxes.isEmpty)
          Text(
            text.noOpenRejectBox,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (final box in boxes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${box.boxNumber} · ${text.mixBox}',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text.rejectCount(box.quantity),
                      style: const TextStyle(color: AppColors.rose),
                    ),
                    if (box.lines.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      for (final line in box.lines)
                        Text(
                          line,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => onSeal(box),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(text.sealRejectBox),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _RepairStockSection extends StatelessWidget {
  const _RepairStockSection({
    required this.boxes,
    required this.code,
    required this.onFind,
    required this.onOpen,
  });

  final List<RejectRepairBox> boxes;
  final TextEditingController code;
  final VoidCallback onFind;
  final ValueChanged<RejectRepairBox> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.repairStock,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text.repairStockBody,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: code,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onFind(),
          decoration: InputDecoration(
            labelText: text.rejectQrLabel,
            prefixIcon: const Icon(Icons.qr_code_2_rounded),
            suffixIcon: IconButton(
              onPressed: onFind,
              icon: const Icon(Icons.arrow_forward_rounded),
              tooltip: text.findRepair,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (boxes.isEmpty)
          Text(
            text.noRepairBoxesYet,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (final box in boxes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  onTap: () => onOpen(box),
                  title: Text('${box.boxNumber} · ${text.mixBox}'),
                  subtitle: Text(
                    box.lines.isEmpty
                        ? '${text.rejectCount(box.quantity)} · ${box.qrData ?? ''}'
                        : '${box.lines.join(' · ')} · ${box.qrData ?? ''}',
                  ),
                  trailing: Text(
                    _stageLabel(text, box.stage),
                    style: TextStyle(
                      color: _stageColor(box.stage),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  String _stageLabel(AppStrings text, RepairStage stage) {
    return switch (stage) {
      RepairStage.waiting => text.waitingRepair,
      RepairStage.repairing => text.repairingNow,
      RepairStage.repaired => text.repairFinished,
    };
  }

  Color _stageColor(RepairStage stage) {
    return switch (stage) {
      RepairStage.waiting => AppColors.amber,
      RepairStage.repairing => AppColors.indigo,
      RepairStage.repaired => AppColors.mint,
    };
  }
}

class _RejectRepairDialog extends StatelessWidget {
  const _RejectRepairDialog({required this.box, required this.onPrint});

  final RejectRepairBox box;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final qr = box.qrData ?? box.boxNumber;
    return AlertDialog(
      scrollable: true,
      title: Text('${box.boxNumber} · ${text.mixBox}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: QrImageView(
              data: qr,
              version: QrVersions.auto,
              size: 136,
              padding: EdgeInsets.zero,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            qr,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            text.rejectCount(box.quantity),
            style: const TextStyle(
              color: AppColors.rose,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (box.lines.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final line in box.lines)
              Text(
                line,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 44),
              foregroundColor: AppColors.mint,
              side: const BorderSide(color: AppColors.mint),
            ),
            onPressed: onPrint,
            icon: const Icon(Icons.print_outlined),
            label: Text(text.printRejectQr),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(RepairStage.waiting),
          child: Text(text.returnToRepairStock),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(RepairStage.repairing),
          child: Text(text.startRepair),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(RepairStage.repaired),
          child: Text(text.finishRepair),
        ),
      ],
    );
  }
}
