import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/supabase/floor_sync_coordinator.dart';
import 'package:manufex/core/sync/sync_health.dart';

class SyncStatusBanner extends StatefulWidget {
  const SyncStatusBanner({super.key, this.compact = false});

  final bool compact;

  @override
  State<SyncStatusBanner> createState() => _SyncStatusBannerState();
}

class _SyncStatusBannerState extends State<SyncStatusBanner> {
  late final SyncHealthStore _store = sl<SyncHealthStore>();
  late SyncHealthSnapshot _snapshot = _store.snapshot;
  var _retrying = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onChanged);
  }

  @override
  void dispose() {
    _store.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() => _snapshot = _store.snapshot);
  }

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await sl<FloorSyncCoordinator>().syncNow();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final id = text.indonesian;
    final phase = _snapshot.phase;
    final (label, color, icon) = switch (phase) {
      SyncPhase.syncing => (
        id ? 'Sinkronisasi berjalan' : 'Sync in progress',
        AppColors.indigo,
        Icons.sync_rounded,
      ),
      SyncPhase.success => (
        id ? 'Data tersinkron' : 'Data synced',
        AppColors.mint,
        Icons.cloud_done_rounded,
      ),
      SyncPhase.degraded => (
        id ? 'Sebagian data tertunda' : 'Some data is pending',
        AppColors.amber,
        Icons.sync_problem_rounded,
      ),
      SyncPhase.failed => (
        id ? 'Sinkronisasi gagal' : 'Sync failed',
        AppColors.rose,
        Icons.cloud_off_rounded,
      ),
      SyncPhase.offline => (
        id ? 'Mode offline' : 'Offline mode',
        AppColors.textMuted,
        Icons.wifi_off_rounded,
      ),
      SyncPhase.idle => (
        id ? 'Status sinkronisasi' : 'Sync status',
        AppColors.textMuted,
        Icons.cloud_queue_rounded,
      ),
    };

    final details = <String>[];
    if (_snapshot.lastSuccessAt != null) {
      details.add(
        id
            ? 'Berhasil: ${_formatTime(_snapshot.lastSuccessAt!)}'
            : 'Last success: ${_formatTime(_snapshot.lastSuccessAt!)}',
      );
    }
    if (_snapshot.pendingDeleteCount > 0) {
      details.add(
        id
            ? 'Hapus tertunda: ${_snapshot.pendingDeleteCount}'
            : 'Pending deletes: ${_snapshot.pendingDeleteCount}',
      );
    }
    if (_snapshot.nextRetryAt != null && _snapshot.hasFailures) {
      details.add(
        id
            ? 'Coba ulang: ${_formatTime(_snapshot.nextRetryAt!)}'
            : 'Retry at: ${_formatTime(_snapshot.nextRetryAt!)}',
      );
    }
    final error = _snapshot.lastError;
    final showRetry =
        phase == SyncPhase.failed ||
        phase == SyncPhase.degraded ||
        phase == SyncPhase.offline ||
        _snapshot.issues.isNotEmpty;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _PhaseIcon(
              icon: icon,
              color: color,
              spinning: phase == SyncPhase.syncing,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: widget.compact ? 13 : 14,
                ),
              ),
            ),
            if (showRetry)
              TextButton.icon(
                onPressed: _retrying || phase == SyncPhase.syncing
                    ? null
                    : _retry,
                icon: _retrying
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(id ? 'Coba lagi' : 'Retry'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.mint,
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            details.join(' · '),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
        if (error != null && _snapshot.hasFailures) ...[
          const SizedBox(height: 6),
          Text(
            error,
            maxLines: widget.compact ? 2 : 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: phase == SyncPhase.failed
                  ? AppColors.rose
                  : AppColors.amber,
              fontSize: 12,
            ),
          ),
        ],
        if (_snapshot.issues.isNotEmpty && !widget.compact) ...[
          const SizedBox(height: 8),
          for (final issue in _snapshot.issues.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline,
                      size: 14,
                      color: AppColors.amber,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      issue.message,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_snapshot.issues.length > 3)
            Text(
              id
                  ? '+${_snapshot.issues.length - 3} masalah lain'
                  : '+${_snapshot.issues.length - 3} more issues',
              style: const TextStyle(color: AppColors.textFaint, fontSize: 11),
            ),
        ],
      ],
    );

    return Container(
      padding: EdgeInsets.all(widget.compact ? 12 : 14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(widget.compact ? 14 : 16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: body,
    );
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}';
  }
}

class _PhaseIcon extends StatelessWidget {
  const _PhaseIcon({
    required this.icon,
    required this.color,
    required this.spinning,
  });

  final IconData icon;
  final Color color;
  final bool spinning;

  @override
  Widget build(BuildContext context) {
    final child = Icon(icon, color: color, size: 20);
    if (!spinning) return child;
    return _Spin(child: child);
  }
}

class _Spin extends StatefulWidget {
  const _Spin({required this.child});
  final Widget child;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(turns: _controller, child: widget.child);
  }
}
