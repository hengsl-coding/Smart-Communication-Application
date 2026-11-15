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

/// Device-level preferences, such as the language chosen on first launch,
/// plus small per-user switches.
class SettingsRepository {
  final LocalDatabaseService localDatabaseService;

  SettingsRepository(this.localDatabaseService);

  static const String _languageKey = 'preferred_language';

  AppLanguage? get preferredLanguage =>
      AppLanguage.fromCode(localDatabaseService.getValue(_languageKey));

  Future<void> savePreferredLanguage(AppLanguage language) =>
      localDatabaseService.setValue(_languageKey, language.code);

  /// Whether the optional Safe-Zone step of the initial safety setup has
  /// been offered to this user (set up or skipped).
  bool isSafeZoneSetupOffered(String userId) =>
      localDatabaseService.getValue('safe_zone_setup_offered_$userId') ==
      'true';

  Future<void> markSafeZoneSetupOffered(String userId) =>
      localDatabaseService.setValue('safe_zone_setup_offered_$userId', 'true');

  /// Whether automatic possible-fall detection is on for this user. It stays
  /// off until the user turns it on (FR1.3).
  bool isFallDetectionEnabled(String userId) =>
      localDatabaseService.getValue('fall_detection_enabled_$userId') == 'true';

  Future<void> setFallDetectionEnabled(String userId, bool enabled) =>
      localDatabaseService.setValue(
        'fall_detection_enabled_$userId',
        enabled.toString(),
      );

  /// Whether this user listens for "Hi Po" while the app is open. Off until
  /// they turn it on; kept per phone, as it uses this phone's microphone.
  bool isWakeWordEnabled(String userId) =>
      localDatabaseService.getValue('wake_word_enabled_$userId') == 'true';

  Future<void> setWakeWordEnabled(String userId, bool enabled) =>
      localDatabaseService.setValue(
        'wake_word_enabled_$userId',
        enabled.toString(),
      );
}
