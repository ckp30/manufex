import 'package:dartz/dartz.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/features/auth/data/datasources/auth_local_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_mock_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_remote_ds.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthMockDataSource mockDataSource,
    required AuthLocalDataSource localDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _mockDataSource = mockDataSource,
       _localDataSource = localDataSource;

  final AuthRemoteDataSource _remoteDataSource;
  final AuthMockDataSource _mockDataSource;
  final AuthLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, User>> login({
    required String username,
    required String password,
  }) async {
    try {
      final user = _remoteDataSource.isReady
          ? await _remoteDataSource.authenticate(
              username: username,
              password: password,
            )
          : await _mockDataSource.authenticate(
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

  @override
  Future<Either<Failure, User?>> restoreSession() async {
    try {
      final user = await _localDataSource.readSession();
      return Right(user?.toEntity());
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
