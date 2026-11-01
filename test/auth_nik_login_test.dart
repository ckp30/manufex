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
    bool allowMockFallback = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return AuthRepositoryImpl(
      remoteDataSource: remote,
      mockDataSource: AuthMockDataSource(),
      localDataSource: AuthLocalDataSource(
        tokenStore: const SecureTokenStore(FlutterSecureStorage()),
        sessionCache: SessionCache(prefs),
      ),
      allowMockFallback: allowMockFallback,
    );
  }

  test('mock login uses demo accounts only when fallback is enabled', () async {
    final auth = await repository(
      remote: _OfflineRemote(),
      allowMockFallback: true,
    );

    final result = await auth.login(
      username: 'operator',
      password: 'operator123',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (user) {
      expect(user.username, '1001');
      expect(user.role, UserRole.operator);
    });
  });

  test('demo NIK works when cloud rejects but mock fallback is on', () async {
    final auth = await repository(
      remote: _FailingRemote(),
      allowMockFallback: true,
    );

    final result = await auth.login(
      username: '1006',
      password: AuthMockDataSource.demoPassword,
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (user) {
      expect(user.username, '1006');
      expect(user.role, UserRole.sales);
    });
  });

  test('demo PPIC NIK maps to ppic workspace role', () async {
    final auth = await repository(
      remote: _OfflineRemote(),
      allowMockFallback: true,
    );

    final result = await auth.login(
      username: '1007',
      password: AuthMockDataSource.demoPassword,
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (user) {
      expect(user.role, UserRole.ppic);
    });
  });

  test('offline cloud without mock fallback rejects login', () async {
    final auth = await repository(remote: _OfflineRemote());

    final result = await auth.login(
      username: 'operator',
      password: 'operator123',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<AuthFailure>());
      expect(failure.message, contains('Cloud login is unavailable'));
    }, (_) {});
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

  test('restore clears local session when cloud JWT is missing', () async {
    final remote = _FakeRemote(
      const UserModel(
        id: 'emp-1',
        name: 'Ada Operator',
        username: 'NIK-1001',
        role: UserRole.operator,
      ),
    );
    final auth = await repository(remote: remote);
    await auth.login(username: 'NIK-1001', password: 'secret-password');
    remote.cloudSession = false;

    final restored = await auth.restoreSession();
    restored.fold((_) => fail('restore failed'), (user) {
      expect(user, isNull);
    });
  });
}

class _OfflineRemote implements AuthRemoteDataSource {
  @override
  bool get isReady => false;

  @override
  bool get hasCloudSession => false;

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
  _FakeRemote(this.user, {this.cloudSession = true});

  final UserModel user;
  bool cloudSession;

  @override
  bool get isReady => true;

  @override
  bool get hasCloudSession => cloudSession;

  @override
  Future<UserModel> authenticate({
    required String username,
    required String password,
  }) async {
    expect(username, user.username);
    cloudSession = true;
    return user;
  }

  @override
  Future<void> signOut() async {
    cloudSession = false;
  }
}

class _FailingRemote implements AuthRemoteDataSource {
  @override
  bool get isReady => true;

  @override
  bool get hasCloudSession => false;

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
