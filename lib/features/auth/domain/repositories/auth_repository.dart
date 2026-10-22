import 'package:dartz/dartz.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';

abstract class AuthRepository {
  ResultFuture<User> login({
    required String username,
    required String password,
  });

  ResultFuture<User?> restoreSession();

  Future<Either<Failure, Unit>> logout();
}
