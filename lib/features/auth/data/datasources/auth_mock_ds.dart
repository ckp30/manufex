import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

class AuthMockDataSource {
  static const _accounts = <_MockAccount>[
    _MockAccount(
      username: 'operator',
      password: 'operator123',
      user: UserModel(
        id: 'usr_operator',
        name: 'Line Operator',
        username: 'operator',
        role: UserRole.operator,
      ),
    ),
    _MockAccount(
      username: 'admin',
      password: 'admin123',
      user: UserModel(
        id: 'usr_admin',
        name: 'Catalog Admin',
        username: 'admin',
        role: UserRole.admin,
      ),
    ),
    _MockAccount(
      username: 'quality',
      password: 'quality123',
      user: UserModel(
        id: 'usr_quality',
        name: 'Quality Control',
        username: 'quality',
        role: UserRole.qualityControl,
      ),
    ),
    _MockAccount(
      username: 'warehouse',
      password: 'warehouse123',
      user: UserModel(
        id: 'usr_warehouse',
        name: 'Warehouse Clerk',
        username: 'warehouse',
        role: UserRole.warehouseStaff,
      ),
    ),
    _MockAccount(
      username: 'inventory',
      password: 'inventory123',
      user: UserModel(
        id: 'usr_inventory',
        name: 'Inventory Clerk',
        username: 'inventory',
        role: UserRole.inventory,
      ),
    ),
  ];

  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    for (final account in _accounts) {
      if (account.username == username.trim() && account.password == password) {
        return account.user;
      }
    }
    throw const AuthException('Invalid username or password.');
  }
}

class _MockAccount {
  const _MockAccount({
    required this.username,
    required this.password,
    required this.user,
  });

  final String username;
  final String password;
  final UserModel user;
}
