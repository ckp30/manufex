import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/services/product_report_service.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/catalog/presentation/widgets/product_report_panel.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

/// Quality control home. Reads selesai and reject totals, without catalog edits.
class QualityControlPage extends StatefulWidget {
  const QualityControlPage({super.key});

  @override
  State<QualityControlPage> createState() => _QualityControlPageState();
}

class _QualityControlPageState extends State<QualityControlPage> {
  final _reports = sl<ProductReportService>();
  final _scans = sl<RejectScanLocalService>();
  late ProductReport _report = _reports.build();
  late List<RejectScanModel> _rejects = _scans.newestFirst();
  late final List<StreamSubscription<dynamic>> _changes;

  @override
  void initState() {
    super.initState();
    _changes = [
      sl<ProductionBoxLocalService>().watch().listen((_) => _reload()),
      sl<WarehouseInboundLocalService>().watch().listen((_) => _reload()),
      sl<RejectScanLocalService>().watch().listen((_) => _reload()),
    ];
    unawaited(_refresh());
  }

  @override
  void dispose() {
    for (final subscription in _changes) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  Future<void> _refresh() async {
    await sl<SupabaseCrudSync>().sync();
    if (!mounted) return;
    _reload();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _report = _reports.build();
      _rejects = _scans.newestFirst();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(AppStrings.of(context).qualityControl),
          actions: const [ProfileAppBarAction()],
        ),
        body: RefreshIndicator(
          color: AppColors.indigo,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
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
                      AppStrings.of(context).finishedAndReject,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.of(context).finishedAndRejectBody,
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
                onPressed: () => context.push(AppRoutes.qualityScan),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: Text(AppStrings.of(context).scanRejectProduct),
              ),
              const SizedBox(height: 20),
              Text(
                AppStrings.of(context).rejectScans,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              if (_rejects.isEmpty)
                Text(
                  AppStrings.of(context).noRejectsYet,
                  style: const TextStyle(color: AppColors.textMuted),
                )
              else
                for (final scan in _rejects.take(20))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        title: Text(scan.productName),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy HH:mm')
                              .format(scan.createdAt.toLocal()),
                        ),
                        trailing: Text(
                          AppStrings.of(context).oneReject,
                          style: TextStyle(
                            color: AppColors.rose,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 20),
              ProductReportPanel(report: _report, showExcelExport: false),
            ],
          ),
        ),
      ),
    );
  }
}
