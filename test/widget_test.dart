import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';

void main() {
  test('role storage values match RBAC contract', () {
    expect(UserRole.operator.storageValue, 'operator');
    expect(UserRole.warehouseStaff.storageValue, 'warehouse_staff');
    expect(UserRole.qualityControl.storageValue, 'quality_control');
    expect(UserRole.admin.storageValue, 'admin');
    expect(UserRole.inventory.storageValue, 'inventory');
    expect(UserRole.inventory.homePath, AppRoutes.inventory);
    expect(UserRole.admin.homePath, AppRoutes.catalog);
    expect(UserRole.qualityControl.homePath, AppRoutes.quality);
  });

  test('operators are sent to production and blocked from warehouse', () {
    const user = User(
      id: '1',
      name: 'Op',
      username: 'operator',
      role: UserRole.operator,
    );
    const authed = AuthAuthenticated(user);

    expect(homePathFor(user.role), AppRoutes.production);
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.login),
      AppRoutes.production,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.warehouse),
      AppRoutes.unauthorized,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.production),
      isNull,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.productionScan),
      isNull,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.catalog),
      AppRoutes.unauthorized,
    );
  });

  test('admins manage the product catalog and cannot open the floor', () {
    const user = User(
      id: '3',
      name: 'Admin',
      username: 'admin',
      role: UserRole.admin,
    );
    const authed = AuthAuthenticated(user);

    expect(homePathFor(user.role), AppRoutes.catalog);
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.login),
      AppRoutes.catalog,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.catalog),
      isNull,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.production),
      AppRoutes.unauthorized,
    );
  });

  test('quality control sees selesai and reject and cannot open the floor', () {
    const user = User(
      id: '4',
      name: 'QC',
      username: 'quality',
      role: UserRole.qualityControl,
    );
    const authed = AuthAuthenticated(user);

    expect(homePathFor(user.role), AppRoutes.quality);
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.login),
      AppRoutes.quality,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.quality),
      isNull,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.catalog),
      AppRoutes.unauthorized,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.production),
      AppRoutes.unauthorized,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.warehouse),
      AppRoutes.unauthorized,
    );
  });

  test('inventory keeps material stock and cannot open formulas', () {
    const user = User(
      id: '5',
      name: 'Inv',
      username: 'inventory',
      role: UserRole.inventory,
    );
    const authed = AuthAuthenticated(user);

    expect(homePathFor(user.role), AppRoutes.inventory);
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.login),
      AppRoutes.inventory,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.inventory),
      isNull,
    );
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.catalog),
      AppRoutes.unauthorized,
    );
  });

  test('warehouse staff are sent to warehouse and blocked from production', () {
    const user = User(
      id: '2',
      name: 'Wh',
      username: 'warehouse',
      role: UserRole.warehouseStaff,
    );
    const authed = AuthAuthenticated(user);

    expect(homePathFor(user.role), AppRoutes.warehouse);
    expect(
      redirectForAuth(authState: authed, location: AppRoutes.production),
      AppRoutes.unauthorized,
    );
    expect(
      redirectForAuth(
        authState: const AuthUnauthenticated(),
        location: AppRoutes.warehouse,
      ),
      AppRoutes.login,
    );
  });

  test('blocks web and non-phone devices from the operational app', () {
    const authed = AuthAuthenticated(
      User(
        id: '1',
        name: 'Op',
        username: 'operator',
        role: UserRole.operator,
      ),
    );

    expect(
      isMobilePhonePlatform(isWeb: false, platform: TargetPlatform.android),
      isTrue,
    );
    expect(
      isMobilePhonePlatform(isWeb: false, platform: TargetPlatform.iOS),
      isTrue,
    );
    expect(
      isMobilePhonePlatform(isWeb: true, platform: TargetPlatform.android),
      isFalse,
    );
    expect(
      isMobilePhonePlatform(isWeb: true, platform: TargetPlatform.iOS),
      isFalse,
    );
    expect(
      isMobilePhonePlatform(isWeb: false, platform: TargetPlatform.linux),
      isFalse,
    );
    expect(
      isMobilePhonePlatform(isWeb: false, platform: TargetPlatform.macOS),
      isFalse,
    );
    expect(
      isMobilePhonePlatform(isWeb: false, platform: TargetPlatform.windows),
      isFalse,
    );

    expect(
      redirectForAuth(
        authState: const AuthUnauthenticated(),
        location: AppRoutes.login,
        isWeb: true,
      ),
      AppRoutes.mobileOnly,
    );
    expect(
      redirectForAuth(
        authState: authed,
        location: AppRoutes.production,
        isWeb: true,
      ),
      AppRoutes.mobileOnly,
    );
    expect(
      redirectForAuth(
        authState: authed,
        location: AppRoutes.production,
        isWeb: false,
        platform: TargetPlatform.linux,
      ),
      AppRoutes.mobileOnly,
    );
    expect(
      redirectForAuth(
        authState: authed,
        location: AppRoutes.mobileOnly,
        isWeb: true,
      ),
      isNull,
    );
    expect(
      redirectForAuth(
        authState: authed,
        location: AppRoutes.mobileOnly,
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      AppRoutes.production,
    );
  });
}
