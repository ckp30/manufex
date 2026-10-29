import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/storage/secure_token_store.dart';
import 'package:manufex/core/storage/session_cache.dart';
import 'package:manufex/features/auth/data/datasources/auth_local_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_mock_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_remote_ds.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:manufex/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<AuthRepositoryImpl> repository({
    required AuthRemoteDataSource remote,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return AuthRepositoryImpl(
      remoteDataSource: remote,
      mockDataSource: AuthMockDataSource(),
      localDataSource: AuthLocalDataSource(
        tokenStore: const SecureTokenStore(FlutterSecureStorage()),
        sessionCache: SessionCache(prefs),
      ),
    );
  }

  test('mock login still uses the demo accounts when remote is offline', () async {
    final auth = await repository(remote: _OfflineRemote());

    final result = await auth.login(
      username: 'operator',
      password: 'operator123',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (user) {
      expect(user.username, 'operator');
      expect(user.role, UserRole.operator);
    });
  });

  test('remote login persists the NIK as the username', () async {
    final auth = await repository(
      remote: _FakeRemote(
        const UserModel(
          id: 'emp-1',
          name: 'Ada Operator',
          username: 'NIK-1001',
          role: UserRole.operator,
        ),
      ),
    );

    final result = await auth.login(
      username: 'NIK-1001',
      password: 'secret-password',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (user) {
      expect(user.username, 'NIK-1001');
      expect(user.name, 'Ada Operator');
    });

    final restored = await auth.restoreSession();
    restored.fold((_) => fail('restore failed'), (user) {
      expect(user?.username, 'NIK-1001');
    });
  });

  test('remote auth failures become AuthFailure', () async {
    final auth = await repository(remote: _FailingRemote());

    final result = await auth.login(username: 'NIK-x', password: 'nope');
    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<AuthFailure>());
      expect(failure.message, 'Invalid username or password.');
    }, (_) {});
  });
}

class _OfflineRemote implements AuthRemoteDataSource {
  @override
  bool get isReady => false;

  @override
  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) {
    throw StateError('offline remote should not authenticate');
  }

  @override
  Future<void> signOut() async {}
}

class _FakeRemote implements AuthRemoteDataSource {
  _FakeRemote(this.user);

  final UserModel user;

  @override
  bool get isReady => true;

  @override
  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    expect(username, user.username);
    return user;
  }

  @override
  Future<void> signOut() async {}
}

class _FailingRemote implements AuthRemoteDataSource {
  @override
  bool get isReady => true;

  @override
  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    throw const AuthException('Invalid username or password.');
  }

  @override
  Future<void> signOut() async {}
}
