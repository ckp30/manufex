import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:manufex/core/constants/app_constants.dart';

enum AppUpdateStatus {
  upToDate,
  optional,
  required,
  notConfigured,
  unavailable,
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.minSupportedBuild,
    required this.force,
    required this.apkUrl,
    required this.sha256,
    required this.releaseNotes,
  });

  final String latestVersion;
  final int latestBuild;
  final int minSupportedBuild;
  final bool force;
  final String apkUrl;
  final String sha256;
  final String releaseNotes;

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    int readInt(Object? value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse('$value'.trim()) ?? 0;
    }

    bool readBool(Object? value) {
      if (value is bool) return value;
      final text = '$value'.trim().toLowerCase();
      return text == 'true' || text == '1';
    }

    String readString(Object? value) => value == null ? '' : '$value'.trim();

    return AppUpdateInfo(
      latestVersion: readString(
        json['latest_version'] ?? json['latestVersion'],
      ),
      latestBuild: readInt(json['latest_build'] ?? json['latestBuild']),
      minSupportedBuild: readInt(
        json['min_supported_build'] ?? json['minSupportedBuild'],
      ),
      force: readBool(json['force']),
      apkUrl: readString(json['apk_url'] ?? json['apkUrl']),
      sha256: readString(json['sha256']).toLowerCase(),
      releaseNotes: readString(json['release_notes'] ?? json['releaseNotes']),
    );
  }
}

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.status,
    required this.currentVersion,
    required this.currentBuild,
    this.info,
    this.message,
  });

  final AppUpdateStatus status;
  final String currentVersion;
  final int currentBuild;
  final AppUpdateInfo? info;
  final String? message;

  bool get hasUpdate =>
      status == AppUpdateStatus.optional || status == AppUpdateStatus.required;
}

class AppUpdateService {
  AppUpdateService({
    required SharedPreferences preferences,
    HttpClient? httpClient,
    String? manifestUrl,
    Future<PackageInfo> Function()? packageInfoLoader,
    MethodChannel? installChannel,
  }) : _preferences = preferences,
       _httpClient = httpClient ?? HttpClient(),
       _manifestUrl = manifestUrl ?? AppConstants.updateManifestUrl,
       _packageInfoLoader = packageInfoLoader ?? PackageInfo.fromPlatform,
       _installChannel =
           installChannel ??
           const MethodChannel(AppConstants.updateChannelName);

  final SharedPreferences _preferences;
  final HttpClient _httpClient;
  final String _manifestUrl;
  final Future<PackageInfo> Function() _packageInfoLoader;
  final MethodChannel _installChannel;

  static const _lastCheckAtKey = 'manufex_update_last_check_at';
  static const _lastCheckBuildKey = 'manufex_update_last_check_build';

  bool get isConfigured => _manifestUrl.trim().isNotEmpty;

  bool get autoUpdateEnabled =>
      _preferences.getBool(AppConstants.autoUpdateKey) ?? false;

  Future<void> setAutoUpdateEnabled(bool value) async {
    await _preferences.setBool(AppConstants.autoUpdateKey, value);
  }

  DateTime? get lastCheckAt {
    final raw = _preferences.getString(_lastCheckAtKey);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<AppUpdateCheckResult> checkForUpdate() async {
    final package = await _packageInfoLoader();
    final currentBuild = int.tryParse(package.buildNumber.trim()) ?? 0;
    final currentVersion = package.version.trim();

    if (!isConfigured) {
      return AppUpdateCheckResult(
        status: AppUpdateStatus.notConfigured,
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        message: 'Update manifest URL belum dikonfigurasi.',
      );
    }

    try {
      final info = await _fetchManifest();
      await _preferences.setString(
        _lastCheckAtKey,
        DateTime.now().toUtc().toIso8601String(),
      );
      await _preferences.setInt(_lastCheckBuildKey, info.latestBuild);

      final needsRequired =
          info.force ||
          (info.minSupportedBuild > 0 && currentBuild < info.minSupportedBuild);
      final hasNewer = info.latestBuild > currentBuild;

      final status = needsRequired
          ? AppUpdateStatus.required
          : hasNewer
          ? AppUpdateStatus.optional
          : AppUpdateStatus.upToDate;
      return AppUpdateCheckResult(
        status: status,
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        info: info,
      );
    } catch (error) {
      debugPrint('[AppUpdate] check failed: $error');
      return AppUpdateCheckResult(
        status: AppUpdateStatus.unavailable,
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        message: '$error',
      );
    }
  }

  Future<AppUpdateInfo> _fetchManifest() async {
    final uri = Uri.parse(_manifestUrl);
    final request = await _httpClient.getUrl(uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Manifest request failed (${response.statusCode})',
        uri: uri,
      );
    }
    final body = await response.transform(utf8.decoder).join();
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Manifest update tidak valid.');
    }
    final info = AppUpdateInfo.fromJson(decoded);
    if (info.latestBuild <= 0 || info.apkUrl.isEmpty) {
      throw const FormatException('Manifest update tidak lengkap.');
    }
    final apkUri = Uri.tryParse(info.apkUrl);
    if (apkUri == null ||
        !(apkUri.isScheme('https') || apkUri.isScheme('http'))) {
      throw const FormatException('URL APK tidak valid.');
    }
    return info;
  }

  /// Downloads APK to app temp storage and returns the local file path.
  Future<File> downloadApk(
    AppUpdateInfo info, {
    void Function(int received, int total)? onProgress,
  }) async {
    final uri = Uri.parse(info.apkUrl);
    final request = await _httpClient.getUrl(uri);
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/vnd.android.package-archive,application/octet-stream',
    );
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Download APK gagal (${response.statusCode})',
        uri: uri,
      );
    }

    final dir = await getTemporaryDirectory();
    final updatesDir = Directory('${dir.path}/updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final name = _safeFileName(info);
    final file = File('${updatesDir.path}/$name');
    final sink = file.openWrite();
    var received = 0;
    final total = response.contentLength;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    if (info.sha256.isNotEmpty) {
      final digest = await _sha256File(file);
      if (digest != info.sha256.toLowerCase()) {
        try {
          await file.delete();
        } catch (_) {}
        throw const FormatException(
          'Checksum APK tidak cocok. Unduhan dibatalkan.',
        );
      }
    }
    return file;
  }

  Future<void> installApk(File file) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Install APK hanya didukung di Android.');
    }
    final ok = await _installChannel.invokeMethod<bool>('installApk', {
      'filePath': file.path,
    });
    if (ok != true) {
      throw StateError('Installer Android tidak dapat dibuka.');
    }
  }

  Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _installChannel.invokeMethod<bool>('canInstallPackages');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _installChannel.invokeMethod<void>('openInstallPermissionSettings');
  }

  String _safeFileName(AppUpdateInfo info) {
    final raw = 'manufex-${info.latestVersion}+${info.latestBuild}.apk';
    return raw.replaceAll(RegExp(r'[^A-Za-z0-9._+\-]'), '_');
  }

  Future<String> _sha256File(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  void dispose() {
    _httpClient.close(force: true);
  }
}
