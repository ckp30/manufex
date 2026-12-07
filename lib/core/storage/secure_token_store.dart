import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/error/exceptions.dart';

class SecureTokenStore {
  const SecureTokenStore(this._storage);

  final FlutterSecureStorage _storage;

  Future<void> write(String token) async {
    try {
      await _storage.write(key: AppConstants.tokenKey, value: token);
    } on Exception catch (error) {
      throw CacheException('Unable to persist session token: $error');
    }
  }

  Future<String?> read() async {
    try {
      return await _storage.read(key: AppConstants.tokenKey);
    } on Exception catch (error) {
      throw CacheException('Unable to read session token: $error');
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: AppConstants.tokenKey);
    } on Exception catch (error) {
      throw CacheException('Unable to clear session token: $error');
    }
  }
}
