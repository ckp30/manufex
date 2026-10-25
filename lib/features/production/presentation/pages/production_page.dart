import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/presentation/widgets/bluetooth_printer_sheet.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/production/presentation/widgets/batch_target_card.dart';
import 'package:manufex/features/production/presentation/widgets/box_history_list.dart';
import 'package:manufex/features/production/presentation/widgets/box_progress_card.dart';
import 'package:manufex/features/production/presentation/widgets/production_selectors.dart';
import 'package:manufex/features/production/presentation/widgets/work_order_total_list.dart';

class ProductionPage extends StatelessWidget {
  const ProductionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductionBloc, ProductionState>(
      builder: (context, state) {
        final view = state.view;
        final text = AppStrings.of(context);
        return MeshBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(text.productionLine),
              actions: [
                if (view != null)
                  IconButton(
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
              _ => _Dashboard(view: view),
            },
            bottomNavigationBar: view == null
                ? null
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: FilledButton.icon(
                        onPressed: view.canScan
                            ? () => context.push(AppRoutes.productionScan)
                            : null,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: Text(text.countFinishedGoods),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.view});

  final ProductionView view;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final connected = view.printerConnected;
    final tone = connected ? AppColors.mint : AppColors.rose;
    return Column(
      children: [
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
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _TestLabelButton(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              ProductionSelectors(view: view),
              const SizedBox(height: 16),
              BatchTargetCard(view: view),
              const SizedBox(height: 16),
              BoxProgressCard(view: view),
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

class _TestLabelButton extends StatelessWidget {
  const _TestLabelButton();

  Future<void> _print(BuildContext context) async {
    final text = AppStrings.of(context);
    try {
      await sl<BoxLabelPrinter>().printLabel(LabelTemplate.sampleLabel);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.testPrintSent)));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.phrase('$error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: AppColors.mint,
        side: const BorderSide(color: AppColors.mint),
      ),
      onPressed: () => _print(context),
      icon: const Icon(Icons.print_outlined),
      label: Text(AppStrings.of(context).testPrint),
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
