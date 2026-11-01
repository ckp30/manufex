import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/privacy/device_data_eraser.dart';
import 'package:manufex/core/storage/local_cache_info.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/settings/presentation/settings_scaffold.dart';
import 'package:manufex/features/sop/data/sop_trial_seed.dart';
import 'package:manufex/app/locale/app_language.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountInfoPage extends StatelessWidget {
  const AccountInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final user = _currentUser(context);
    return SettingsScaffold(
      title: text.accountInfo,
      children: [
        SettingsNote(text.issuedAccount),
        _Fact(label: text.username, value: user?.username ?? '—'),
        _Fact(
          label: text.role,
          value: user == null ? '—' : text.roleName(user.role),
        ),
        _Fact(label: text.accountId, value: user?.id ?? '—'),
      ],
    );
  }
}

class AccountProfilePage extends StatelessWidget {
  const AccountProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final user = _currentUser(context);
    return SettingsScaffold(
      title: text.accountProfile,
      children: [
        if (user != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text(user.initials)),
            title: Text(user.name),
            subtitle: Text(user.username),
          ),
        _Fact(label: text.name, value: user?.name ?? '—'),
        _Fact(label: text.username, value: user?.username ?? '—'),
        _Fact(
          label: text.role,
          value: user == null ? '—' : text.roleName(user.role),
        ),
      ],
    );
  }
}

class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final code = sl<AppLanguage>().code;
    return SettingsScaffold(
      title: text.language,
      children: [
        SettingsNote(text.languageSaved),
        RadioGroup<String>(
          groupValue: code,
          onChanged: (value) {
            if (value != null) sl<AppLanguage>().setCode(value);
          },
          child: const Column(
            children: [
              RadioListTile<String>(value: 'id', title: Text('Indonesia')),
              RadioListTile<String>(value: 'en', title: Text('English')),
            ],
          ),
        ),
      ],
    );
  }
}

class StoragePage extends StatefulWidget {
  const StoragePage({super.key});

  @override
  State<StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<StoragePage> {
  var _cacheLabel = '…';
  var _erasing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bytes = await measureLocalCacheBytes();
    if (!mounted) return;
    setState(() => _cacheLabel = formatByteSize(bytes));
  }

  Future<void> _clearCache(AppStrings text) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(text.clearCache),
          content: Text(text.clearCacheBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(text.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(text.clearCache),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _erasing = true);
    try {
      await sl<DeviceDataEraser>().clearCache();
      await sl<BomDirectory>().ensureStandardUnits();
      await _load();
    } on Object {
      if (!mounted) return;
      setState(() => _erasing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.clearCacheFailed)));
      return;
    }
    if (!mounted) return;
    setState(() => _erasing = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text.clearCacheDone)));
  }

  Future<void> _reloadDummy(AppStrings text) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(text.reloadDummyData),
          content: Text(text.reloadDummyDataBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(text.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(text.reloadDummyData),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _erasing = true);
    try {
      await sl<SopTrialSeed>().reload();
      await sl<BomDirectory>().ensureStandardUnits();
      await _load();
    } on Object {
      if (!mounted) return;
      setState(() => _erasing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.reloadDummyDataFailed)));
      return;
    }
    if (!mounted) return;
    setState(() => _erasing = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text.reloadDummyDataDone)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SettingsScaffold(
      title: text.storage,
      children: [
        SettingsNote(text.storageBody),
        _Fact(label: text.storage, value: _cacheLabel),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _erasing ? null : () => _clearCache(text),
          icon: const Icon(Icons.cached_outlined),
          label: Text(text.clearCache),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _erasing ? null : () => _reloadDummy(text),
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(text.reloadDummyData),
        ),
      ],
    );
  }
}

class VersionInfoPage extends StatefulWidget {
  const VersionInfoPage({super.key});

  @override
  State<VersionInfoPage> createState() => _VersionInfoPageState();
}

class _VersionInfoPageState extends State<VersionInfoPage> {
  var _version = '${AppConstants.appVersion} (${AppConstants.appBuild})';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version} (${info.buildNumber})');
    } on Object {
      // Keep the version declared with the app.
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SettingsScaffold(
      title: text.versionInfo,
      children: [
        SettingsNote(text.versionBody),
        _Fact(label: text.versionInfo, value: _version),
      ],
    );
  }
}

class AutoUpdatePage extends StatefulWidget {
  const AutoUpdatePage({super.key});

  @override
  State<AutoUpdatePage> createState() => _AutoUpdatePageState();
}

class _AutoUpdatePageState extends State<AutoUpdatePage> {
  late bool _enabled =
      sl<SharedPreferences>().getBool(AppConstants.autoUpdateKey) ?? false;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SettingsScaffold(
      title: text.autoUpdate,
      children: [
        SettingsNote(text.autoUpdateBody),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(text.autoUpdate),
          value: _enabled,
          onChanged: (value) async {
            await sl<SharedPreferences>().setBool(
              AppConstants.autoUpdateKey,
              value,
            );
            if (mounted) setState(() => _enabled = value);
          },
        ),
      ],
    );
  }
}

class HelpCenterPage extends StatefulWidget {
  const HelpCenterPage({super.key});

  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  var _policyRead = false;

  @override
  void initState() {
    super.initState();
    _policyRead =
        sl<SharedPreferences>().getString(
          AppConstants.privacyNoticeVersionKey,
        ) ==
        AppConstants.privacyNoticeVersion;
  }

  Future<void> _setPolicyRead(bool value) async {
    setState(() => _policyRead = value);
    final preferences = sl<SharedPreferences>();
    if (value) {
      await preferences.setString(
        AppConstants.privacyNoticeVersionKey,
        AppConstants.privacyNoticeVersion,
      );
      return;
    }
    await preferences.remove(AppConstants.privacyNoticeVersionKey);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SettingsScaffold(
      title: text.helpCenter,
      children: [
        SettingsNote(text.helpBody),
        SettingsTile(
          icon: Icons.privacy_tip_outlined,
          title: text.privacy,
          onTap: () => context.push(AppRoutes.privacy),
        ),
        SettingsTile(
          icon: Icons.gavel_outlined,
          title: text.terms,
          onTap: () => context.push(AppRoutes.terms),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _policyRead,
          onChanged: (value) => _setPolicyRead(value ?? false),
          title: Text(text.policyRead),
        ),
      ],
    );
  }
}

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final user = _currentUser(context);
    return SettingsScaffold(
      title: text.contact,
      children: [
        SettingsNote(text.contactBody),
        _Fact(label: text.username, value: user?.username ?? '—'),
        _Fact(
          label: text.role,
          value: user == null ? '—' : text.roleName(user.role),
        ),
      ],
    );
  }
}

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _message = TextEditingController();
  var _error = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send(AppStrings text, User? user) async {
    final body = _message.text.trim();
    if (body.isEmpty) {
      setState(() => _error = true);
      return;
    }
    final who = user == null ? '' : '${user.name} (${user.username})\n';
    await SharePlus.instance.share(ShareParams(text: '$who$body'));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final user = _currentUser(context);
    return SettingsScaffold(
      title: text.feedback,
      children: [
        SettingsNote(text.feedbackIntro),
        TextField(
          controller: _message,
          minLines: 4,
          maxLines: 8,
          decoration: InputDecoration(
            labelText: text.feedbackHint,
            errorText: _error ? text.feedbackEmpty : null,
          ),
          onChanged: (_) {
            if (_error) setState(() => _error = false);
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _send(text, user),
          icon: const Icon(Icons.send_outlined),
          label: Text(text.sendFeedback),
        ),
      ],
    );
  }
}

User? _currentUser(BuildContext context) {
  final state = context.watch<AuthBloc>().state;
  if (state is! AuthAuthenticated) return null;
  return state.user;
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
