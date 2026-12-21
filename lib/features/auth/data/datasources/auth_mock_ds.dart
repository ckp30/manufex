import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

/// Local demo floor accounts for debug / `--dart-define=MANUFEX_ALLOW_MOCK_AUTH`.
///
/// Login field is NIK. Prefer the numeric IDs below; legacy usernames stay as
/// aliases so existing unit tests keep working.
class AuthMockDataSource {
  static const demoPassword = 'manufex123';

  /// NIK → role shown on the debug login hint.
  static const demoNikByRole = <UserRole, String>{
    UserRole.operator: '1001',
    UserRole.waterSpider: '1008',
    UserRole.admin: '1002',
    UserRole.qualityControl: '1003',
    UserRole.warehouseStaff: '1004',
    UserRole.inventory: '1005',
    UserRole.sales: '1006',
    UserRole.ppic: '1007',
  };

  static const _accounts = <_MockAccount>[
    _MockAccount(
      usernames: ['1001', 'operator'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_operator',
        name: 'Line Operator',
        username: '1001',
        role: UserRole.operator,
      ),
    ),
    _MockAccount(
      usernames: ['1008', 'waterspider', 'water_spider'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_water_spider',
        name: 'Water Spider',
        username: '1008',
        role: UserRole.waterSpider,
      ),
    ),
    _MockAccount(
      usernames: ['1002', 'admin'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_admin',
        name: 'Catalog Admin',
        username: '1002',
        role: UserRole.admin,
      ),
    ),
    _MockAccount(
      usernames: ['1003', 'quality'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_quality',
        name: 'Quality Control',
        username: '1003',
        role: UserRole.qualityControl,
      ),
    ),
    _MockAccount(
      usernames: ['1004', 'warehouse'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_warehouse',
        name: 'Warehouse Clerk',
        username: '1004',
        role: UserRole.warehouseStaff,
      ),
    ),
    _MockAccount(
      usernames: ['1005', 'inventory'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_inventory',
        name: 'Inventory Clerk',
        username: '1005',
        role: UserRole.inventory,
      ),
    ),
    _MockAccount(
      usernames: ['1006', 'sales'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_sales',
        name: 'Sales Desk',
        username: '1006',
        role: UserRole.sales,
      ),
    ),
    _MockAccount(
      usernames: ['1007', 'ppic'],
      password: demoPassword,
      user: UserModel(
        id: 'usr_ppic',
        name: 'PPIC Planner',
        username: '1007',
        role: UserRole.ppic,
      ),
    ),
    // Legacy passwords still accepted for older docs/tests.
    _MockAccount(
      usernames: ['operator'],
      password: 'operator123',
      user: UserModel(
        id: 'usr_operator',
        name: 'Line Operator',
        username: '1001',
        role: UserRole.operator,
      ),
    ),
    _MockAccount(
      usernames: ['admin'],
      password: 'admin123',
      user: UserModel(
        id: 'usr_admin',
        name: 'Catalog Admin',
        username: '1002',
        role: UserRole.admin,
      ),
    ),
    _MockAccount(
      usernames: ['quality'],
      password: 'quality123',
      user: UserModel(
        id: 'usr_quality',
        name: 'Quality Control',
        username: '1003',
        role: UserRole.qualityControl,
      ),
    ),
    _MockAccount(
      usernames: ['warehouse'],
      password: 'warehouse123',
      user: UserModel(
        id: 'usr_warehouse',
        name: 'Warehouse Clerk',
        username: '1004',
        role: UserRole.warehouseStaff,
      ),
    ),
    _MockAccount(
      usernames: ['inventory'],
      password: 'inventory123',
      user: UserModel(
        id: 'usr_inventory',
        name: 'Inventory Clerk',
        username: '1005',
        role: UserRole.inventory,
      ),
    ),
    _MockAccount(
      usernames: ['sales'],
      password: 'sales123',
      user: UserModel(
        id: 'usr_sales',
        name: 'Sales Desk',
        username: '1006',
        role: UserRole.sales,
      ),
    ),
    _MockAccount(
      usernames: ['ppic'],
      password: 'ppic123',
      user: UserModel(
        id: 'usr_ppic',
        name: 'PPIC Planner',
        username: '1007',
        role: UserRole.ppic,
      ),
    ),
  ];

  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final nik = username.trim();
    for (final account in _accounts) {
      if (account.usernames.contains(nik) && account.password == password) {
        return account.user;
      }
    }
    throw const AuthException('Invalid username or password.');
  }
}

class _MockAccount {
  const _MockAccount({
    required this.usernames,
    required this.password,
    required this.user,
  });

  final List<String> usernames;
  final String password;
  final UserModel user;
}
