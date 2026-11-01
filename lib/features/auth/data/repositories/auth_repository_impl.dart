import 'package:dartz/dartz.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/features/auth/data/datasources/auth_local_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_mock_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_remote_ds.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthMockDataSource mockDataSource,
    required AuthLocalDataSource localDataSource,
    this.allowMockFallback = false,
  }) : _remoteDataSource = remoteDataSource,
       _mockDataSource = mockDataSource,
       _localDataSource = localDataSource;

  final AuthRemoteDataSource _remoteDataSource;
  final AuthMockDataSource _mockDataSource;
  final AuthLocalDataSource _localDataSource;

  /// When true and Supabase is offline, fall back to demo accounts.
  /// Production builds keep this false; tests pass true explicitly.
  final bool allowMockFallback;

  @override
  Future<Either<Failure, User>> login({
    required String username,
    required String password,
  }) async {
    try {
      final user = await _authenticate(
        username: username,
        password: password,
      );
      await _localDataSource.persistSession(user);
      return Right(user.toEntity());
    } on AuthException catch (error) {
      return Left(AuthFailure(error.message));
    } on CacheException catch (error) {
      return Left(CacheFailure(error.message));
    }
  }

  Future<UserModel> _authenticate({
    required String username,
    required String password,
  }) async {
    if (_remoteDataSource.isReady) {
      try {
        return await _remoteDataSource.authenticate(
          username: username,
          password: password,
        );
      } on AuthException {
        // Debug / explicit mock builds: accept demo NIKs even when Supabase is
        // configured, so SOP roles can be exercised without Studio invites.
        if (!allowMockFallback) rethrow;
        return _mockDataSource.authenticate(
          username: username,
          password: password,
        );
      }
    }
    if (allowMockFallback) {
      return _mockDataSource.authenticate(
        username: username,
        password: password,
      );
    }
    throw const AuthException(
      'Cloud login is unavailable. Check the connection and try again.',
    );
  }

  @override
  Future<Either<Failure, User?>> restoreSession() async {
    try {
      final user = await _localDataSource.readSession();
      if (user == null) return const Right(null);
      // Cloud sync needs a JWT. Keep Hive floor data; force re-login for sync.
      if (_remoteDataSource.isReady && !_remoteDataSource.hasCloudSession) {
        await _localDataSource.clearSession();
        return const Right(null);
      }
      return Right(user.toEntity());
    } on CacheException catch (error) {
      return Left(CacheFailure(error.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _remoteDataSource.signOut();
      await _localDataSource.clearSession();
      return const Right(unit);
    } on CacheException catch (error) {
      return Left(CacheFailure(error.message));
    } catch (error) {
      try {
        await _localDataSource.clearSession();
      } on CacheException catch (cacheError) {
        return Left(CacheFailure(cacheError.message));
      }
      return Left(AuthFailure('$error'));
    }
  }
}
