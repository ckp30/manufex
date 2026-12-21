import 'dart:io';

import 'package:flutter/material.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/update/app_update_service.dart';

Future<void> checkAndPromptAppUpdate(
  BuildContext context, {
  required AppUpdateService service,
  bool forceCheck = false,
  bool showUpToDate = false,
}) async {
  if (!service.isConfigured) {
    if (showUpToDate && context.mounted) {
      final text = AppStrings.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(text.updateManifestNotConfigured)));
    }
    return;
  }
  if (!forceCheck && !service.autoUpdateEnabled) {
    // Still check for required updates? We'll do a silent check below.
  }

  final result = await service.checkForUpdate();
  if (!context.mounted) return;
  final text = AppStrings.of(context);

  final required = result.status == AppUpdateStatus.required;
  final optional = result.status == AppUpdateStatus.optional;
  final shouldShow =
      required || (optional && (forceCheck || service.autoUpdateEnabled));

  if (!shouldShow) {
    if (showUpToDate && context.mounted) {
      final message = switch (result.status) {
        AppUpdateStatus.upToDate => text.updateUpToDateBody,
        AppUpdateStatus.unavailable => result.message ?? text.updateCheckFailed,
        AppUpdateStatus.notConfigured => text.updateManifestNotConfigured,
        _ => text.updateUpToDateBody,
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
    return;
  }

  final info = result.info;
  if (info == null) return;

  final title = required ? text.updateRequiredTitle : text.updateAvailableTitle;
  final body = info.releaseNotes.isNotEmpty
      ? info.releaseNotes
      : (required ? text.updateRequiredBody : text.updateAvailableBody);

  final action = await showDialog<_UpdateAction>(
    context: context,
    barrierDismissible: !required,
    builder: (context) => PopScope(
      canPop: !required,
      child: AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body),
            const SizedBox(height: 12),
            Text(
              '${text.currentVersionLabel}: ${result.currentVersion} (${result.currentBuild})',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            Text(
              '${text.latestVersionLabel}: ${info.latestVersion} (${info.latestBuild})',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (!required)
            TextButton(
              onPressed: () => Navigator.of(context).pop(_UpdateAction.later),
              child: Text(text.updateLater),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_UpdateAction.update),
            child: Text(text.updateNow),
          ),
        ],
      ),
    ),
  );

  if (action != _UpdateAction.update || !context.mounted) return;

  final canInstall = await service.canInstallPackages();
  if (!canInstall) {
    if (!context.mounted) return;
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(text.installUpdate),
        content: Text(text.updateInstallPermissionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(text.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(text.openInstallSettings),
          ),
        ],
      ),
    );
    if (open == true) {
      await service.openInstallPermissionSettings();
    }
    return;
  }

  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _DownloadInstallDialog(service: service, info: info),
  );
}

enum _UpdateAction { update, later }

class _DownloadInstallDialog extends StatefulWidget {
  const _DownloadInstallDialog({required this.service, required this.info});

  final AppUpdateService service;
  final AppUpdateInfo info;

  @override
  State<_DownloadInstallDialog> createState() => _DownloadInstallDialogState();
}

class _DownloadInstallDialogState extends State<_DownloadInstallDialog> {
  double? _progress;
  String? _error;
  File? _file;
  var _installing = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final file = await widget.service.downloadApk(
        widget.info,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress = total > 0 ? received / total : null;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _file = file;
        _progress = 1;
      });
      await _install();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
      });
    }
  }

  Future<void> _install() async {
    final file = _file;
    if (file == null || _installing) return;
    setState(() {
      _installing = true;
      _error = null;
    });
    try {
      await widget.service.installApk(file);
      if (!mounted) return;
      // Installer opened; keep dialog so user can retry if they came back.
      setState(() {
        _installing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _installing = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final hasFile = _file != null;
    return AlertDialog(
      title: Text(hasFile ? text.updateReadyToInstall : text.downloadingUpdate),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
          ],
          if (!hasFile) ...[
            LinearProgressIndicator(value: _progress),
            const SizedBox(height: 8),
            Text(
              _progress == null
                  ? text.downloadingUpdate
                  : '${(_progress! * 100).toStringAsFixed(0)}%',
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ] else
            Text(text.installUpdateBody),
        ],
      ),
      actions: [
        if (_error != null || hasFile)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(text.cancel),
          ),
        if (_error != null && !hasFile)
          FilledButton(
            onPressed: () {
              setState(() {
                _error = null;
                _progress = null;
                _file = null;
              });
              _start();
            },
            child: Text(text.downloadUpdate),
          ),
        if (hasFile)
          FilledButton(
            onPressed: _installing ? null : _install,
            child: Text(text.installUpdate),
          ),
      ],
    );
  }
}
