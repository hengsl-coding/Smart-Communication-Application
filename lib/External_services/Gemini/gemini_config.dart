/// Gemini API settings, passed in at build time so the keys never sit in
/// the source code or in Git.
///
/// In Android Studio, add `--dart-define-from-file=secrets.json` to the
/// run configuration's "Additional run args". From a terminal:
///
///     flutter run --dart-define-from-file=secrets.json
///
/// `secrets.json` is ignored by Git; copy `secrets.example.json` to make
/// one. `GEMINI_API_KEY` holds one key, or several separated by commas.
/// Without it [isConfigured] is `false`, so features that use Gemini can
/// fall back to the on-device behaviour.
///
/// The keys are still built into the app, so this is for testing only:
/// before release, call Gemini from a Cloud Function and keep the key
/// there.
abstract final class GeminiConfig {
  static const String _raw = String.fromEnvironment('GEMINI_API_KEY');

  /// Every key given, in order, without blanks or repeats.
  static final List<String> apiKeys = _raw
      .split(',')
      .map((key) => key.trim())
      .where((key) => key.isNotEmpty)
      .toSet()
      .toList(growable: false);

  /// The key to use: the first one given, or `''` when there is none.
  static String get apiKey => apiKeys.isEmpty ? '' : apiKeys.first;

  static bool get isConfigured => apiKeys.isNotEmpty;
}
