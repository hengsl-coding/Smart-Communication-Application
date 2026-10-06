import '../../service/Local Database Service/local_database.dart';

/// Supported UI and spoken-output languages (English and Bahasa Melayu).
enum AppLanguage {
  english('en'),
  malay('ms');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// Device-level preferences that apply before anyone signs in, such as the
/// language chosen on first launch.
class SettingsRepository {
  final LocalDatabaseService localDatabaseService;

  SettingsRepository(this.localDatabaseService);

  static const String _languageKey = 'preferred_language';

  AppLanguage? get preferredLanguage =>
      AppLanguage.fromCode(localDatabaseService.getValue(_languageKey));

  Future<void> savePreferredLanguage(AppLanguage language) =>
      localDatabaseService.setValue(_languageKey, language.code);
}
