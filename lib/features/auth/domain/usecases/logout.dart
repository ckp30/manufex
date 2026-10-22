import 'package:dartz/dartz.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';

class Logout {
  const Logout(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, Unit>> call() => _repository.logout();
}
