import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';

class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  ResultFuture<User?> call() => _repository.restoreSession();
}
