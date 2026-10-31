import 'package:flutter/foundation.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_gateway.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// Floor login against Supabase: NIK → email → password session.
abstract class AuthRemoteDataSource {
  bool get isReady;

  /// True when Supabase holds a JWT for cloud sync.
  bool get hasCloudSession;

  Future<UserModel> authenticate({
    required String username,
    required String password,
  });

  Future<void> signOut();
}

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource(this._gateway);

  final SupabaseGateway _gateway;

  @override
  bool get isReady => _gateway.isReady;

  @override
  bool get hasCloudSession =>
      isReady && _gateway.client.auth.currentSession != null;

  @override
  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    final nik = username.trim();
    if (nik.isEmpty || password.isEmpty) {
      throw const AuthException('Invalid username or password.');
    }

    final profile = await _lookupByNik(nik);
    try {
      await _gateway.client.auth.signInWithPassword(
        email: profile.email,
        password: password,
      );
    } on supabase.AuthException {
      throw const AuthException('Invalid username or password.');
    }

    try {
      await _gateway.client.rpc(
        'claim_employee_auth',
        params: {'p_employee_id': profile.id},
      );
    } catch (error, stackTrace) {
      // Session is valid even if the claim races; login still proceeds.
      debugPrint('claim_employee_auth failed: $error\n$stackTrace');
    }

    return profile.toUserModel();
  }

  @override
  Future<void> signOut() async {
    if (!isReady) return;
    await _gateway.client.auth.signOut();
  }

  Future<_EmployeeLogin> _lookupByNik(String nik) async {
    final raw = await _gateway.client.rpc(
      'employee_login_by_nik',
      params: {'p_nik': nik},
    );
    final rows = _asMaps(raw);
    if (rows.isEmpty) {
      throw const AuthException('Invalid username or password.');
    }
    if (rows.length > 1) {
      throw const AuthException(
        'This NIK matches more than one employee. Contact your administrator.',
      );
    }
    return _EmployeeLogin.fromRow(rows.first);
  }
}

class _EmployeeLogin {
  const _EmployeeLogin({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.employeeNumber,
  });

  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String employeeNumber;

  factory _EmployeeLogin.fromRow(Map<String, dynamic> row) {
    final role = UserRole.fromStorage(row['role'] as String?);
    final id = row['id'] as String?;
    final email = row['email'] as String?;
    final name = row['name'] as String?;
    final number = row['employee_number'] as String?;
    if (role == null ||
        id == null ||
        email == null ||
        name == null ||
        number == null) {
      throw const AuthException('Invalid username or password.');
    }
    return _EmployeeLogin(
      id: id,
      email: email,
      name: name,
      role: role,
      employeeNumber: number,
    );
  }

  UserModel toUserModel() {
    return UserModel(
      id: id,
      name: name,
      username: employeeNumber,
      role: role,
    );
  }
}

List<Map<String, dynamic>> _asMaps(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}
