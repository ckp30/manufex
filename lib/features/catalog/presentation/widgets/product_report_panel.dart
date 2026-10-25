import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/catalog/data/services/product_report_excel.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ProductReportPanel extends StatelessWidget {
  const ProductReportPanel({
    required this.report,
    this.showExcelExport = true,
    super.key,
  });

  final ProductReport report;
  final bool showExcelExport;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showExcelExport) ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _export(context, report),
              icon: const Icon(Icons.table_chart_outlined, size: 18),
              label: Text(text.exportExcel),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: _TotalCard(
                label: text.totalFinished,
                count: report.completed,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TotalCard(
                label: text.totalReject,
                count: report.rejected,
                color: AppColors.rose,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, ProductReport report) async {
    final subject = AppStrings.of(context).historyTitle;
    final failed = AppStrings.of(context).excelFailed;
    try {
      final bytes = buildProductReportXlsx(report);
      final directory = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
      final name = 'riwayat-produk-$stamp.xlsx';
      final file = File('${directory.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              name: name,
            ),
          ],
          subject: subject,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failed)));
    }
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
