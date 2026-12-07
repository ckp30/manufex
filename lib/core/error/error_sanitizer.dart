import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Redacts sensitive data (URLs, tokens, keys) from an error string.
String redactSensitive(String input) {
  var text = input;
  // URLs (may contain project ref / paths / query secrets).
  text = text.replaceAll(
    RegExp(r'https?:\/\/[^\s\)]+', caseSensitive: false),
    '[redacted-url]',
  );
  // Supabase project hostnames (may appear outside full URLs).
  text = text.replaceAll(
    RegExp(r'[a-z0-9-]+\.supabase\.co', caseSensitive: false),
    '[redacted-host]',
  );
  text = text.replaceAll(
    RegExp(r'[a-z0-9-]+\.supabase\.in', caseSensitive: false),
    '[redacted-host]',
  );
  // JWT-like tokens.
  text = text.replaceAll(
    RegExp(r'eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+'),
    '[redacted-token]',
  );
  // Key/value secrets in text.
  text = text.replaceAll(
    RegExp(
      r'(apikey|authorization|bearer|service_role|anon[_-]?key)\s*[:=]\s*[^\s,;]+',
      caseSensitive: false,
    ),
    r'$1=[redacted]',
  );
  return text.trim();
}

const _offlineMessage = 'Tidak dapat terhubung. Periksa koneksi internet Anda.';
const _genericMessage = 'Terjadi kesalahan. Coba lagi.';

/// Maps an exception to a safe, user-facing message.
///
/// Raw exception details (URIs, tokens, stack internals) are never returned.
String sanitizeUserFacingError(
  Object error, {
  String fallback = _genericMessage,
}) {
  if (error is AuthException) {
    final message = redactSensitive(error.message).trim();
    if (message.isEmpty) return fallback;
    return _safeMessage(message, fallback: fallback);
  }

  if (error is PostgrestException) {
    // Do not expose table names, query details, or URLs.
    return _postgrestMessage(error);
  }

  if (error is TimeoutException) {
    return _offlineMessage;
  }

  // Platform/network exceptions (SocketException/HttpException/etc.) are
  // identified by type name to avoid dart:io import (web-incompatible).
  final typeName = error.runtimeType.toString().toLowerCase();
  if (typeName.contains('socketexception') ||
      typeName.contains('httpexception') ||
      typeName.contains('clientexception') ||
      typeName.contains('handshakeexception')) {
    return _offlineMessage;
  }

  if (error is FormatException) {
    return fallback;
  }

  // Supabase FunctionException / others may carry URLs in toString().
  final raw = '$error';
  if (_looksLikeNetworkError(raw)) return _offlineMessage;

  final cleaned = redactSensitive(_stripExceptionPrefix(raw));
  if (cleaned.isEmpty) return fallback;
  return _safeMessage(cleaned, fallback: fallback);
}

/// Safe summary for logs / sync health (never contains URLs or tokens).
String sanitizeErrorForLog(Object error) {
  if (error is AuthException) {
    return 'AuthException: ${redactSensitive(error.message)}';
  }
  if (error is PostgrestException) {
    final code = (error.code ?? '').trim();
    final message = redactSensitive(error.message).trim();
    final details = redactSensitive('${error.details ?? ''}').trim();
    final parts = <String>[
      if (code.isNotEmpty) 'code=$code',
      if (message.isNotEmpty) 'message=$message',
      if (details.isNotEmpty && details != 'null') 'details=$details',
    ];
    return 'PostgrestException(${parts.join(', ')})';
  }
  if (error is TimeoutException) return 'TimeoutException';
  final typeName = error.runtimeType.toString();
  if (typeName.toLowerCase().contains('socketexception') ||
      typeName.toLowerCase().contains('httpexception') ||
      typeName.toLowerCase().contains('clientexception')) {
    return '$typeName: ${redactSensitive('$error')}';
  }
  return redactSensitive(_stripExceptionPrefix('$error'));
}

String _postgrestMessage(PostgrestException error) {
  final code = (error.code ?? '').trim();
  // Permission / RLS.
  if (code == '42501') {
    return 'Akses data ditolak. Periksa izin akun Anda.';
  }
  // Unique violation.
  if (code == '23505') {
    return 'Data sudah ada atau bentrok. Muat ulang lalu coba lagi.';
  }
  // FK violation.
  if (code == '23503') {
    return 'Data terkait belum siap. Muat ulang lalu coba lagi.';
  }
  // Undefined table/column (schema mismatch) - keep generic.
  if (code == '42P01' || code == '42703') {
    return 'Layanan data belum siap. Coba lagi nanti.';
  }
  return 'Permintaan data gagal. Coba lagi.';
}

String _stripExceptionPrefix(String text) {
  var value = text.trim();
  const prefixes = ['Exception: ', 'Bad state: ', 'FormatException: '];
  for (final prefix in prefixes) {
    if (value.startsWith(prefix)) {
      value = value.substring(prefix.length).trim();
    }
  }
  return value;
}

bool _looksLikeNetworkError(String text) {
  final lower = text.toLowerCase();
  return lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('clientexception') ||
      lower.contains('connection refused') ||
      lower.contains('connection reset') ||
      lower.contains('network is unreachable') ||
      lower.contains('no address associated with hostname') ||
      lower.contains('timed out') ||
      lower.contains('handshakeexception') ||
      lower.contains('certificate') && lower.contains('host');
}

final RegExp _safeCode = RegExp(r'^[a-z0-9_]+$');

String _safeMessage(String message, {required String fallback}) {
  // Preserve internal codes used by UI mapping (e.g. function_not_found).
  if (_safeCode.hasMatch(message) && message.length <= 64) return message;
  // If it still contains a sensitive redaction residue, don't expose it.
  if (message.contains('[redacted-url]') ||
      message.contains('[redacted-host]') ||
      message.contains('[redacted-token]') ||
      message.contains('[redacted]')) {
    // If the redaction removed the only sensitive part but left useful text,
    // return a generic message to avoid confusing partial leaks.
    if (_looksLikeNetworkError(message)) return _offlineMessage;
    return fallback;
  }
  // Guard against very long / structured payloads.
  if (message.length > 180) return fallback;
  return message;
}
