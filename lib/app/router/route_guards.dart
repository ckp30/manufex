import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';

const _allowedByRole = <UserRole, Set<String>>{
  UserRole.operator: {AppRoutes.production},
  UserRole.warehouseStaff: {AppRoutes.warehouse},
  UserRole.qualityControl: {AppRoutes.quality},
  UserRole.admin: {AppRoutes.catalog},
  UserRole.inventory: {AppRoutes.inventory},
};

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
}) {
  if (!isAuthSettled(authState)) {
    return null;
  }

  final loggingIn = location == AppRoutes.login;
  final onUnauthorized = location == AppRoutes.unauthorized;

  if (authState is! AuthAuthenticated) {
    if (loggingIn || isLegalPath(location)) {
      return null;
    }
    return AppRoutes.login;
  }

  if (loggingIn) {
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
