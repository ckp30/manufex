/// Gemini settings for the warehouse search.
///
/// Pass them with `--dart-define=GEMINI_API_KEY=...` or
/// `--dart-define-from-file=gemini.env.json`.
abstract final class GeminiConfig {
  static const apiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Free-tier model name. Override with `GEMINI_MODEL` when Google renames it.
  static const model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static bool get isConfigured => apiKey.trim().isNotEmpty;
}
