import 'package:manufex/subscription/auth_callback_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Session parameters Supabase appends when a signup or magic-link email is opened.
class AuthCallback {
  const AuthCallback({
    required this.uri,
    this.code,
    this.tokenHash,
    this.type,
    this.accessToken,
    this.error,
    this.errorDescription,
  });

  final Uri uri;
  final String? code;
  final String? tokenHash;
  final String? type;
  final String? accessToken;
  final String? error;
  final String? errorDescription;

  bool get isPresent {
    return _filled(code) ||
        _filled(tokenHash) ||
        _filled(accessToken) ||
        _filled(error) ||
        _filled(errorDescription);
  }

  OtpType get otpType {
    return switch (type) {
      'signup' => OtpType.signup,
      'invite' => OtpType.invite,
      'recovery' => OtpType.recovery,
      'magiclink' => OtpType.magiclink,
      'email_change' => OtpType.emailChange,
      _ => OtpType.email,
    };
  }

  static AuthCallback? tryParse(Uri uri) {
    final query = uri.queryParameters;
    final fragment = _fragmentParameters(uri);
    final callback = AuthCallback(
      uri: uri,
      code: _read(query, fragment, 'code'),
      tokenHash: _read(query, fragment, 'token_hash'),
      type: _read(query, fragment, 'type'),
      accessToken: _read(query, fragment, 'access_token'),
      error: _read(query, fragment, 'error'),
      errorDescription: _read(query, fragment, 'error_description'),
    );
    if (!callback.isPresent) return null;
    return callback;
  }
}

/// True when the callback proves the person opened the verification email.
bool confirmsEmailInbox(AuthCallback callback) {
  const types = {'magiclink', 'email', 'signup'};
  return types.contains(callback.type) || _filled(callback.tokenHash);
}

/// True when the employee opened the password-setup invite or recovery link.
bool isPasswordSetupCallback(AuthCallback callback) {
  return callback.type == 'invite' || callback.type == 'recovery';
}

/// Employee invites carry this flag in user metadata.
bool isEmployeeAuthUser(User? user) {
  final meta = user?.userMetadata;
  if (meta == null) return false;
  return meta['manufex_employee'] == true;
}

/// Finishes the email confirmation that Flutter web otherwise drops.
///
/// The browser lands on the portal with `?code=` or `#access_token=`. Flutter
/// then rewrites that address before Supabase reads it, so the portal stays on
/// the sign-in form. [web/index.html] stores the original address first.
///
/// Returns the callback that was consumed, including a Google return that only
/// carries an access token.
Future<AuthCallback?> completePortalSignIn(GoTrueClient auth) async {
  final callback = _incomingCallback();
  if (callback == null) {
    clearStoredAuthCallback();
    return null;
  }
  try {
    final failure = callback.errorDescription ?? callback.error;
    if (failure != null) {
      throw AuthException(failure);
    }
    if (auth.currentSession != null) return callback;
    if (callback.tokenHash != null) {
      await auth.verifyOTP(
        tokenHash: callback.tokenHash!,
        type: callback.otpType,
      );
      return callback;
    }
    await auth.getSessionFromUrl(callback.uri);
    return callback;
  } finally {
    clearStoredAuthCallback();
    clearAuthParamsFromAddressBar();
  }
}

AuthCallback? _incomingCallback() {
  final stored = readStoredAuthCallback();
  final candidates = <String>[
    if (stored != null && stored.isNotEmpty) stored,
    Uri.base.toString(),
  ];
  for (final href in candidates) {
    final uri = Uri.tryParse(href);
    if (uri == null) continue;
    final callback = AuthCallback.tryParse(uri);
    if (callback != null) return callback;
  }
  return null;
}

String? _read(
  Map<String, String> query,
  Map<String, String> fragment,
  String key,
) {
  final value = query[key] ?? fragment[key];
  if (value == null || value.isEmpty) return null;
  return value;
}

Map<String, String> _fragmentParameters(Uri uri) {
  if (uri.fragment.isEmpty) return const {};
  try {
    return Uri.splitQueryString(uri.fragment);
  } on FormatException {
    return const {};
  }
}

bool _filled(String? value) => value != null && value.isNotEmpty;
