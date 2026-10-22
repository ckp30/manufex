import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';

class Login {
  const Login(this._repository);

  final AuthRepository _repository;

  ResultFuture<User> call({
    required String username,
    required String password,
  }) {
    return _repository.login(username: username, password: password);
  }
}
