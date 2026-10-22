// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, unintended_html_in_doc_comment, invalid_annotation_target, unnecessary_library_directive, unused_element_parameter

part of 'user.dart';

mixin _$User {
  String get id;
  String get name;
  String get username;
  UserRole get role;

  $UserCopyWith<User> get copyWith =>
      _$UserCopyWithImpl<User>(this as User, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is User &&
            identical(other.id, id) &&
            identical(other.name, name) &&
            identical(other.username, username) &&
            identical(other.role, role));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, username, role);

  @override
  String toString() {
    return 'User(id: $id, name: $name, username: $username, role: $role)';
  }
}

T _$identity<T>(T value) => value;

abstract mixin class $UserCopyWith<$Res> {
  factory $UserCopyWith(User value, $Res Function(User) _then) =
      _$UserCopyWithImpl;
  $Res call({String id, String name, String username, UserRole role});
}

class _$UserCopyWithImpl<$Res> implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._self, this._then);

  final User _self;
  final $Res Function(User) _then;

  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? username = null,
    Object? role = null,
  }) {
    return _then(
      _self.copyWith(
        id: null == id ? _self.id : id as String,
        name: null == name ? _self.name : name as String,
        username: null == username ? _self.username : username as String,
        role: null == role ? _self.role : role as UserRole,
      ),
    );
  }
}

class _User implements User {
  const _User({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
  });

  @override
  final String id;
  @override
  final String name;
  @override
  final String username;
  @override
  final UserRole role;

  @override
  $UserCopyWith<User> get copyWith =>
      _$UserCopyWithImpl<User>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _User &&
            identical(other.id, id) &&
            identical(other.name, name) &&
            identical(other.username, username) &&
            identical(other.role, role));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, username, role);

  @override
  String toString() {
    return 'User(id: $id, name: $name, username: $username, role: $role)';
  }
}
