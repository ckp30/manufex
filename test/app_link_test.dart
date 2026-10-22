import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/subscription/data/subscription_api.dart';

void main() {
  test('a missing edge function is recognized from the relay response', () {
    expect(
      appLinkFunctionMissing(
        const AppLinkFailure(404, {
          'code': 'NOT_FOUND',
          'message': 'Requested function was not found',
        }),
      ),
      isTrue,
    );
    expect(
      appLinkFunctionMissing(
        const AppLinkFailure(401, {'error': 'unauthorized'}),
      ),
      isFalse,
    );
  });

  test('the function error text is taken from the response body', () {
    expect(
      appLinkErrorText({'error': 'redirect url not allowed'}),
      'redirect url not allowed',
    );
    expect(appLinkErrorText(null), 'email_failed');
  });
}
