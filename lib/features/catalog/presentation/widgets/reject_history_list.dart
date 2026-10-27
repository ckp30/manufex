import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';

/// Products quality control scanned as rejected.
class RejectHistoryList extends StatelessWidget {
  const RejectHistoryList({required this.scans, super.key});

  final List<RejectScanModel> scans;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.rejectHistory,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text.rejectHistorySubtitle,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (scans.isEmpty)
          Text(
            text.noRejectsYet,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (final scan in scans)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  title: Text(scan.productName),
                  subtitle: Text(
                    scan.boxNumber == null
                        ? dateFormat.format(scan.createdAt.toLocal())
                        : '${scan.boxNumber} · ${dateFormat.format(scan.createdAt.toLocal())}',
                  ),
                  trailing: Text(
                    text.oneReject,
                    style: const TextStyle(
                      color: AppColors.rose,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
