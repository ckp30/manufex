import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/presentation/widgets/bluetooth_printer_sheet.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/batch_target_card.dart';
import 'package:manufex/features/production/presentation/widgets/box_history_list.dart';
import 'package:manufex/features/production/presentation/widgets/box_progress_card.dart';
import 'package:manufex/features/production/presentation/widgets/production_selectors.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/production/presentation/widgets/floor_sop_actions.dart';
import 'package:manufex/features/production/presentation/widgets/work_order_total_list.dart';

final _prodPrinterKey = GlobalKey();
final _prodRepackKey = GlobalKey();
final _prodSelectorKey = GlobalKey();
final _prodBatchKey = GlobalKey();
final _prodProgressKey = GlobalKey();
final _prodScanKey = GlobalKey();

class ProductionPage extends StatelessWidget {
  const ProductionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductionBloc, ProductionState>(
      builder: (context, state) {
        final view = state.view;
        final text = AppStrings.of(context);
        final authState = context.read<AuthBloc>().state;
        final role = authState is AuthAuthenticated
            ? authState.user.role
            : null;
        // Default aman untuk boot/test: operator. Pembatasan eksplisit tetap berlaku.
        final effectiveRole = role ?? UserRole.operator;
        final canUsePrinter = role != UserRole.waterSpider;
        return MeshBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(text.productionLine),
              actions: [
                if (effectiveRole == UserRole.operator ||
                    effectiveRole == UserRole.admin)
                  IconButton(
                    key: _prodRepackKey,
                    tooltip: text.indonesian ? 'Repack QC' : 'QC Repack',
                    onPressed: () => context.push(AppRoutes.repack),
                    icon: const Icon(Icons.inventory_2_outlined),
                  ),
                if (view != null && canUsePrinter)
                  IconButton(
                    key: _prodPrinterKey,
                    tooltip: text.bluetoothDevices,
                    onPressed: () {
                      showBluetoothPrinterSheet(
                        context,
                        printer: sl<BoxLabelPrinter>(),
                      );
                    },
                    icon: Icon(
                      view.printerConnected
                          ? Icons.bluetooth_connected
                          : Icons.bluetooth_disabled,
                      color: view.printerConnected
                          ? AppColors.mint
                          : AppColors.rose,
                    ),
                  ),
                const ProfileAppBarAction(),
              ],
            ),
            body: switch (state) {
              ProductionFailure(:final message) => _Failure(
                message: text.phrase(message),
              ),
              _ when view == null => const Center(
                child: CircularProgressIndicator(),
              ),
              _ => _Dashboard(
                view: view,
                showPrinterStatus: canUsePrinter,
                role: effectiveRole,
              ),
            },
            bottomNavigationBar: view == null
                ? null
                : () {
                    final canScanOutput = effectiveRole == UserRole.operator;
                    if (!canScanOutput) return null;
                    return SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: FilledButton.icon(
                          key: _prodScanKey,
                          onPressed: view.canScan
                              ? () => context.push(AppRoutes.productionScan)
                              : null,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: Text(text.countFinishedGoods),
                        ),
                      ),
                    );
                  }(),
          ),
        );
      },
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({
    required this.view,
    required this.showPrinterStatus,
    required this.role,
  });

  final ProductionView view;
  final bool showPrinterStatus;
  final UserRole? role;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final guideRole = role ?? UserRole.operator;
    final connected = view.printerConnected;
    final tone = connected ? AppColors.mint : AppColors.rose;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: RolePageGuide(
            role: guideRole,
            route: AppRoutes.production,
            steps: [
              CoachmarkStep(
                title: text.indonesian
                    ? 'Pilih WO & kemasan'
                    : 'Select WO & packaging',
                body: text.indonesian
                    ? 'Pilih work order dan packaging sebelum mulai scan.'
                    : 'Choose work order and packaging before scanning.',
                key: _prodSelectorKey,
              ),
              CoachmarkStep(
                title: text.indonesian ? 'Target batch' : 'Batch target',
                body: text.indonesian
                    ? 'Atur target batch/produksi untuk sesi ini.'
                    : 'Set batch/production target for this session.',
                key: _prodBatchKey,
                scrollAlignment: 0.08,
                tooltipPosition: CoachmarkTooltipPosition.bottom,
              ),
              CoachmarkStep(
                title: text.indonesian ? 'Progres box' : 'Box progress',
                body: text.indonesian
                    ? 'Pantau isi box. Scan produk lewat tombol bawah sampai box penuh.'
                    : 'Monitor box fill. Scan products via bottom button until box is full.',
                key: _prodProgressKey,
                scrollAlignment: 0.08,
                tooltipPosition: CoachmarkTooltipPosition.bottom,
              ),
              if (guideRole == UserRole.operator)
                CoachmarkStep(
                  title: text.indonesian ? 'Scan produk' : 'Scan product',
                  body: text.indonesian
                      ? 'Tekan tombol ini untuk scan produk ke dalam box.'
                      : 'Use this button to scan products into the box.',
                  key: _prodScanKey,
                ),
              if (showPrinterStatus)
                CoachmarkStep(
                  title: text.indonesian ? 'Printer' : 'Printer',
                  body: text.indonesian
                      ? 'Sambungkan printer sebelum box penuh agar QR label tercetak.'
                      : 'Connect printer before box is full so QR label is printed.',
                  key: _prodPrinterKey,
                ),
              if (guideRole == UserRole.operator || guideRole == UserRole.admin)
                CoachmarkStep(
                  title: text.indonesian ? 'Repack QC' : 'QC Repack',
                  body: text.indonesian
                      ? 'Buka menu Repack untuk seal QR baru dari task disposisi QC.'
                      : 'Open Repack menu to seal new QR from QC disposition tasks.',
                  key: _prodRepackKey,
                ),
            ],
          ),
        ),
        if (showPrinterStatus)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tone.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(
                    connected ? Icons.print_outlined : Icons.print_disabled,
                    size: 18,
                    color: tone,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text.printerStatus(
                        view.printerName ?? AppConstants.thermalPrinterName,
                        connected: connected,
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
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Container(
                key: _prodSelectorKey,
                child: ProductionSelectors(view: view),
              ),
              if (sl.isRegistered<FloorEventsService>()) ...[
                const SizedBox(height: 16),
                FloorSopActions(view: view),
              ],
              const SizedBox(height: 16),
              Container(
                key: _prodBatchKey,
                child: BatchTargetCard(view: view),
              ),
              const SizedBox(height: 16),
              Container(
                key: _prodProgressKey,
                child: BoxProgressCard(view: view),
              ),
              const SizedBox(height: 16),
              WorkOrderTotalList(totals: view.orderTotals),
              const SizedBox(height: 16),
              BoxHistoryList(view: view),
            ],
          ),
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                context.read<ProductionBloc>().add(const ProductionStarted());
              },
              child: Text(AppStrings.of(context).tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
