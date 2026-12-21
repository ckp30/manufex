abstract final class AppConstants {
  static const appName = 'Manufex';
  static const appVersion = '1.0.0';
  static const appBuild = '1';
  static const tokenKey = 'manufex_auth_token';
  static const sessionIdKey = 'manufex_user_id';
  static const sessionNameKey = 'manufex_user_name';
  static const sessionUsernameKey = 'manufex_username';
  static const sessionRoleKey = 'manufex_user_role';
  static const hiveSubDir = 'manufex';

  /// Version string the user acknowledged. Bump it when the notice changes.
  static const privacyNoticeVersion = '2026-10-17';
  static const privacyNoticeVersionKey = 'manufex_privacy_notice_version';

  /// Set after an explicit device erasure so empty storage is not refilled
  /// with sample work orders and catalog rows.

  /// Last floor [subscription_account_id] synced on this device.
  /// Used to wipe Hive when switching companies.
  static const lastSubscriptionAccountIdKey =
      'manufex_last_subscription_account_id';

  static const languageKey = 'manufex_language';
  static const productionFieldKey = 'manufex_production_field';
  static const autoUpdateKey = 'manufex_auto_update';

  /// Public JSON manifest for Android APK updates (Cloudflare R2/public URL).
  /// Leave empty to disable remote update checks.
  static const updateManifestUrl = '';

  /// Android method channel used for APK installer intents.
  static const updateChannelName = 'com.manufex.manufex/app_update';

  /// Bluetooth thermal printer the production line connects to automatically.
  /// Match is by [thermalPrinterAddress] when it is set, otherwise by name.
  static const thermalPrinterName = 'Manufex Printer';
  static const thermalPrinterAddress = '';
}
