import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionCache {
  const SessionCache(this._prefs);

  final SharedPreferences _prefs;

  Future<void> write(UserModel user) async {
    try {
      final json = user.toJson();
      await Future.wait([
        _prefs.setString(AppConstants.sessionIdKey, json['id']!),
        _prefs.setString(AppConstants.sessionNameKey, json['name']!),
        _prefs.setString(AppConstants.sessionUsernameKey, json['username']!),
        _prefs.setString(AppConstants.sessionRoleKey, json['role']!),
      ]);
    } on Exception catch (error) {
      throw CacheException('Unable to persist profile cache: $error');
    }
  }

  UserModel? read() {
    try {
      final id = _prefs.getString(AppConstants.sessionIdKey);
      final name = _prefs.getString(AppConstants.sessionNameKey);
      final username = _prefs.getString(AppConstants.sessionUsernameKey);
      final role = _prefs.getString(AppConstants.sessionRoleKey);
      if (id == null || name == null || username == null || role == null) {
        return null;
      }
      return UserModel.fromJson({
        'id': id,
        'name': name,
        'username': username,
        'role': role,
      });
    } on Exception catch (error) {
      throw CacheException('Unable to read profile cache: $error');
    }
  }

  Future<void> clear() async {
    try {
      await Future.wait([
        _prefs.remove(AppConstants.sessionIdKey),
        _prefs.remove(AppConstants.sessionNameKey),
        _prefs.remove(AppConstants.sessionUsernameKey),
        _prefs.remove(AppConstants.sessionRoleKey),
      ]);
    } on Exception catch (error) {
      throw CacheException('Unable to clear profile cache: $error');
    }
  }
}
