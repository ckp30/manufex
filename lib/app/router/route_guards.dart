import 'package:flutter/foundation.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';

const _allowedByRole = <UserRole, Set<String>>{
  UserRole.operator: {
    AppRoutes.dashboard,
    AppRoutes.production,
    AppRoutes.repack,
  },
  UserRole.waterSpider: {AppRoutes.dashboard, AppRoutes.production},
  UserRole.warehouseStaff: {AppRoutes.dashboard, AppRoutes.warehouse},
  UserRole.qualityControl: {AppRoutes.dashboard, AppRoutes.quality},
  UserRole.admin: {AppRoutes.dashboard, AppRoutes.catalog, AppRoutes.repack},
  UserRole.inventory: {AppRoutes.dashboard, AppRoutes.inventory},
  UserRole.sales: {AppRoutes.dashboard, AppRoutes.sales},
  UserRole.ppic: {AppRoutes.dashboard, AppRoutes.ppic},
};

const _floorRootPaths = <String>{
  AppRoutes.login,
  AppRoutes.dashboard,
  AppRoutes.production,
  AppRoutes.warehouse,
  AppRoutes.inventory,
  AppRoutes.catalog,
  AppRoutes.quality,
  AppRoutes.sales,
  AppRoutes.ppic,
  AppRoutes.repack,
  AppRoutes.unauthorized,
  AppRoutes.mobileOnly,
  AppRoutes.settings,
};

/// True only when running natively on a mobile phone platform (Android or iOS).
/// Web access and desktop platforms are blocked from the operational floor app.
bool isMobilePhonePlatform({bool isWeb = kIsWeb, TargetPlatform? platform}) {
  if (isWeb) return false;
  final target = platform ?? defaultTargetPlatform;
  return target == TargetPlatform.android || target == TargetPlatform.iOS;
}

/// True when [location] targets an operational floor-app route rather than the
/// public subscription portal root.
bool isFloorAppPath(String location) {
  final normalized = location.trim().isEmpty ? '/' : location.trim();
  final path = Uri.tryParse(normalized)?.path ?? normalized;
  return _floorRootPaths.any(
    (root) => path == root || path.startsWith('$root/'),
  );
}

String homePathFor(UserRole role) => role.homePath;

bool isLegalPath(String location) {
  return location == AppRoutes.privacy || location == AppRoutes.terms;
}

bool isSettingsPath(String location) {
  return location == AppRoutes.settings ||
      location.startsWith('${AppRoutes.settings}/');
}

bool isPathAllowed(UserRole role, String location) {
  final allowed = _allowedByRole[role] ?? const <String>{};
  return allowed.any(
    (path) => location == path || location.startsWith('$path/'),
  );
}

bool isAuthSettled(AuthState state) {
  return state is AuthAuthenticated ||
      state is AuthUnauthenticated ||
      state is AuthFailureState;
}

String? redirectForAuth({
  required AuthState authState,
  required String location,
  bool isWeb = kIsWeb,
  TargetPlatform? platform,
}) {
  if (!isMobilePhonePlatform(isWeb: isWeb, platform: platform)) {
    if (location == AppRoutes.mobileOnly || isLegalPath(location)) {
      return null;
    }
    return AppRoutes.mobileOnly;
  }

  if (location == AppRoutes.mobileOnly) {
    if (authState is AuthAuthenticated) {
      return homePathFor(authState.user.role);
    }
    return AppRoutes.login;
  }

  final onSessionLoading = location == AppRoutes.session;

  if (!isAuthSettled(authState)) {
    // Keep a loading mask visible while restoring a persisted session.
    return onSessionLoading ? null : AppRoutes.session;
  }

  final loggingIn = location == AppRoutes.login;
  final onUnauthorized = location == AppRoutes.unauthorized;

  if (authState is! AuthAuthenticated) {
    if (loggingIn || isLegalPath(location)) {
      return null;
    }
    return AppRoutes.login;
  }

  if (loggingIn || onSessionLoading) {
    return homePathFor(authState.user.role);
  }

  if (isPathAllowed(authState.user.role, location) ||
      onUnauthorized ||
      isLegalPath(location) ||
      isSettingsPath(location)) {
    return null;
  }

  return AppRoutes.unauthorized;
}
