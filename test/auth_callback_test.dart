import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/subscription/auth_callback.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('signup confirmation tokens in the hash are kept', () {
    final callback = AuthCallback.tryParse(
      Uri.parse(
        'https://manufex.app/#access_token=token&refresh_token=refresh&type=signup',
      ),
    );

    expect(callback, isNotNull);
    expect(callback!.accessToken, 'token');
    expect(callback.otpType, OtpType.signup);
    expect(confirmsEmailInbox(callback), isTrue);
  });

  test('a Google return is not an email-code confirmation', () {
    final callback = AuthCallback.tryParse(
      Uri.parse(
        'https://manufex.app/#access_token=token&provider_token=google',
      ),
    );

    expect(callback, isNotNull);
    expect(confirmsEmailInbox(callback!), isFalse);
  });

  test('a PKCE code in the query is kept', () {
    final callback = AuthCallback.tryParse(
      Uri.parse('https://manufex.app/?code=auth-code'),
    );

    expect(callback?.code, 'auth-code');
  });

  test('an ordinary portal address is not a callback', () {
    expect(AuthCallback.tryParse(Uri.parse('https://manufex.app/')), isNull);
  });
}
