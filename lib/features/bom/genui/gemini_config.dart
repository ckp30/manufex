/// Gemini settings for the formula assistant.
///
/// Pass them with `--dart-define-from-file=gemini.env.json`.
/// Copy `gemini.env.example.json` and put a Gemini API key in it.
abstract final class GeminiConfig {
  static const apiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Free-tier model name. Override with `GEMINI_MODEL` when Google renames it.
  static const model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static bool get isConfigured => apiKey.trim().isNotEmpty;
}
