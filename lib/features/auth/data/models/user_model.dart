import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
  });

  final String id;
  final String name;
  final String username;
  final UserRole role;

  User toEntity() => User(id: id, name: name, username: username, role: role);

  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      name: user.name,
      username: user.username,
      role: user.role,
    );
  }

  factory UserModel.fromCache({
    required String id,
    required String name,
    required String username,
    required String role,
  }) {
    return UserModel.fromJson({
      'id': id,
      'name': name,
      'username': username,
      'role': role,
    });
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final username = json['username'];
    final role = json['role'];
    if (id is! String ||
        name is! String ||
        username is! String ||
        role is! String) {
      throw const FormatException('Incomplete user payload in session cache.');
    }
    final parsed = UserRole.fromStorage(role);
    if (parsed == null) {
      throw FormatException('Unknown role in session cache: $role');
    }
    return UserModel(id: id, name: name, username: username, role: parsed);
  }

  Map<String, String> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'role': role.storageValue,
  };
}
