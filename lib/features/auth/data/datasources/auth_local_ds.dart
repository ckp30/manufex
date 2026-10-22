import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/storage/secure_token_store.dart';
import 'package:manufex/core/storage/session_cache.dart';
import 'package:manufex/features/auth/data/models/user_model.dart';
import 'package:uuid/uuid.dart';

class AuthLocalDataSource {
  AuthLocalDataSource({
    required SecureTokenStore tokenStore,
    required SessionCache sessionCache,
    Uuid uuid = const Uuid(),
  }) : _tokenStore = tokenStore,
       _sessionCache = sessionCache,
       _uuid = uuid;

  final SecureTokenStore _tokenStore;
  final SessionCache _sessionCache;
  final Uuid _uuid;

  Future<String> persistSession(UserModel user) async {
    final token = 'manufex_${_uuid.v4()}';
    await _tokenStore.write(token);
    await _sessionCache.write(user);
    return token;
  }

  Future<UserModel?> readSession() async {
    try {
      final token = await _tokenStore.read();
      if (token == null || token.isEmpty) {
        await clearSession();
        return null;
      }
      final user = _sessionCache.read();
      if (user == null) {
        await clearSession();
        return null;
      }
      return user;
    } on Exception {
      await clearSession();
      rethrow;
    }
  }

  Future<void> clearSession() async {
    await _tokenStore.clear();
    await _sessionCache.clear();
  }
}
