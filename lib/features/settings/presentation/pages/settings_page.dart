import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/settings/presentation/settings_scaffold.dart';
import 'package:manufex/app/locale/app_strings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return SettingsScaffold(
      title: text.settings,
      children: [
        SettingsGroup(
          title: text.myAccount,
          tiles: [
            SettingsTile(
              icon: Icons.badge_outlined,
              title: text.accountInfo,
              onTap: () => context.push(AppRoutes.settingsAccount),
            ),
            SettingsTile(
              icon: Icons.person_outline,
              title: text.accountProfile,
              onTap: () => context.push(AppRoutes.settingsProfile),
            ),
          ],
        ),
        SettingsGroup(
          title: text.preferences,
          tiles: [
            SettingsTile(
              icon: Icons.language_outlined,
              title: text.language,
              onTap: () => context.push(AppRoutes.settingsLanguage),
            ),
            SettingsTile(
              icon: Icons.storage_outlined,
              title: text.storage,
              onTap: () => context.push(AppRoutes.settingsStorage),
            ),
            SettingsTile(
              icon: Icons.info_outline,
              title: text.versionInfo,
              onTap: () => context.push(AppRoutes.settingsVersion),
            ),
            SettingsTile(
              icon: Icons.system_update_alt_outlined,
              title: text.autoUpdate,
              onTap: () => context.push(AppRoutes.settingsUpdates),
            ),
          ],
        ),
        SettingsGroup(
          title: text.help,
          tiles: [
            SettingsTile(
              icon: Icons.help_outline,
              title: text.helpCenter,
              onTap: () => context.push(AppRoutes.settingsHelp),
            ),
            SettingsTile(
              icon: Icons.mail_outline,
              title: text.contact,
              onTap: () => context.push(AppRoutes.settingsContact),
            ),
            SettingsTile(
              icon: Icons.rate_review_outlined,
              title: text.feedback,
              onTap: () => context.push(AppRoutes.settingsFeedback),
            ),
          ],
        ),
      ],
    );
  }
}
