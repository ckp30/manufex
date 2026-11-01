import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class AdminAuditPanel extends StatelessWidget {
  const AdminAuditPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final logs = sl<AuditLogService>().newestFirst(limit: 50);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SopChecklistCard(role: UserRole.admin),
        const SizedBox(height: 16),
        Text('Audit log', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          const Text(
            'Belum ada jejak audit SOP.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        for (final entry in logs)
          Card(
            child: ListTile(
              title: Text(entry.summary),
              subtitle: Text(
                '${entry.action} · ${entry.actorRole} · '
                '${entry.createdAt.toIso8601String()}',
              ),
            ),
          ),
      ],
    );
  }
}
