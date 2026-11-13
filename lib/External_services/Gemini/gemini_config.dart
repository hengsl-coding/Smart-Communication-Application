/// Gemini API settings, passed in at build time so the key never sits in
/// the source code or in Git.
///
/// In Android Studio, add `--dart-define-from-file=secrets.json` to the
/// run configuration's "Additional run args". From a terminal:
///
///     flutter run --dart-define-from-file=secrets.json
///
/// `secrets.json` is ignored by Git; copy `secrets.example.json` to make
/// one. Without it the key is empty and [isConfigured] is `false`, so
/// features that use Gemini can fall back to the on-device behaviour.
///
/// The key is still built into the app, so this is for testing only:
/// before release, call Gemini from a Cloud Function and keep the key
/// there.
abstract final class GeminiConfig {
  static const String apiKey = String.fromEnvironment('GEMINI_API_KEY');

  static bool get isConfigured => apiKey.isNotEmpty;
}
