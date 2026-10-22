import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

part 'user.freezed.dart';

@freezed
abstract class User with _$User {
  const factory User({
    required String id,
    required String name,
    required String username,
    required UserRole role,
  }) = _User;
}

extension UserInitials on User {
  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    return trimmed[0].toUpperCase();
  }
}
