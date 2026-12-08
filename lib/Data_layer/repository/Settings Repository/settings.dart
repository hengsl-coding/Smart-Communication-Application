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

  /// An "I'm out" still running for this user (what, until when, and
  /// whether they had left the zone), so it survives the app being closed.
  String? savedOuting(String userId) =>
      localDatabaseService.getValue('outing_$userId');

  Future<void> saveOuting(String userId, String value) =>
      localDatabaseService.setValue('outing_$userId', value);

  Future<void> clearOuting(String userId) =>
      localDatabaseService.removeValue('outing_$userId');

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

  /// The first-run tour is still to be shown (set for new accounts).
  bool isTutorialPending(String userId) =>
      localDatabaseService.getValue('tutorial_pending_$userId') == 'true';

  Future<void> setTutorialPending(String userId, bool pending) =>
      localDatabaseService.setValue('tutorial_pending_$userId', '$pending');

  /// When the user agreed to the privacy notice, if they did.
  DateTime? privacyConsentAt(String userId) => DateTime.tryParse(
    localDatabaseService.getValue('privacy_consent_$userId') ?? '',
  );

  Future<void> setPrivacyConsent(String userId, DateTime at) =>
      localDatabaseService.setValue(
        'privacy_consent_$userId',
        at.toIso8601String(),
      );

  /// The AI Assistant uses Gemini (when set up): on unless switched off.
  bool isAiAssistantEnabled(String userId) =>
      localDatabaseService.getValue('ai_assistant_$userId') != 'false';

  Future<void> setAiAssistantEnabled(String userId, bool on) =>
      localDatabaseService.setValue('ai_assistant_$userId', '$on');

  /// The spoken morning briefing: on unless switched off.
  bool isMorningBriefingEnabled(String userId) =>
      localDatabaseService.getValue('morning_briefing_$userId') != 'false';

  Future<void> setMorningBriefingEnabled(String userId, bool on) =>
      localDatabaseService.setValue('morning_briefing_$userId', '$on');

  /// The day (yyyy-MM-dd) the morning briefing was last read.
  String? morningBriefingDay(String userId) =>
      localDatabaseService.getValue('morning_briefing_day_$userId');

  Future<void> setMorningBriefingDay(String userId, String day) =>
      localDatabaseService.setValue('morning_briefing_day_$userId', day);

  /// The day (yyyy-MM-dd) the "Today's plan" card was closed with its X.
  String? morningBriefingHiddenOn(String userId) =>
      localDatabaseService.getValue('morning_briefing_hidden_$userId');

  Future<void> setMorningBriefingHiddenOn(String userId, String day) =>
      localDatabaseService.setValue('morning_briefing_hidden_$userId', day);

  /// Low battery alert to caregivers: on unless switched off.
  bool isLowBatteryAlertEnabled(String userId) =>
      localDatabaseService.getValue('low_battery_alert_$userId') != 'false';

  Future<void> setLowBatteryAlertEnabled(String userId, bool on) =>
      localDatabaseService.setValue('low_battery_alert_$userId', '$on');

  /// Already warned for this discharge.
  bool lowBatteryWarned(String userId) =>
      localDatabaseService.getValue('low_battery_warned_$userId') == 'true';

  Future<void> setLowBatteryWarned(String userId, bool warned) =>
      localDatabaseService.setValue('low_battery_warned_$userId', '$warned');

  /// The idempotency key of the last low-battery alert.
  String? lowBatteryKey(String userId) =>
      localDatabaseService.getValue('low_battery_key_$userId');

  Future<void> setLowBatteryKey(String userId, String key) =>
      localDatabaseService.setValue('low_battery_key_$userId', key);

  /// No-movement alert to caregivers: off unless switched on.
  bool isNoMovementAlertEnabled(String userId) =>
      localDatabaseService.getValue('no_movement_alert_$userId') == 'true';

  Future<void> setNoMovementAlertEnabled(String userId, bool on) =>
      localDatabaseService.setValue('no_movement_alert_$userId', '$on');

  /// Idempotency keys of recent no-movement alerts (to resolve them).
  List<String> noMovementKeys(String userId) {
    final raw = localDatabaseService.getValue('no_movement_keys_$userId');
    return raw == null || raw.isEmpty ? const [] : raw.split('\n');
  }

  Future<void> addNoMovementKey(String userId, String key) {
    final keys = [...noMovementKeys(userId), key];
    return localDatabaseService.setValue(
      'no_movement_keys_$userId',
      keys.skip(keys.length > 5 ? keys.length - 5 : 0).join('\n'),
    );
  }

  /// Daily check-in: on unless the user turned it off.
  bool isCheckInEnabled(String userId) =>
      localDatabaseService.getValue('check_in_enabled_$userId') != 'false';

  Future<void> setCheckInEnabled(String userId, bool enabled) =>
      localDatabaseService.setValue(
        'check_in_enabled_$userId',
        enabled.toString(),
      );

  /// The hour by which the user checks in each day (default 10:00).
  int checkInHour(String userId) =>
      int.tryParse(
        localDatabaseService.getValue('check_in_hour_$userId') ?? '',
      ) ??
      10;

  Future<void> setCheckInHour(String userId, int hour) =>
      localDatabaseService.setValue('check_in_hour_$userId', '$hour');

  /// When the user last pressed "I'm OK".
  DateTime? lastCheckIn(String userId) => DateTime.tryParse(
    localDatabaseService.getValue('last_check_in_$userId') ?? '',
  );

  Future<void> setLastCheckIn(String userId, DateTime at) =>
      localDatabaseService.setValue(
        'last_check_in_$userId',
        at.toIso8601String(),
      );

  /// The day (yyyy-mm-dd) the user was last asked "Are you OK?".
  /// The day (yyyy-MM-dd) the check-in card was closed with its X.
  String? checkInCardHiddenOn(String userId) =>
      localDatabaseService.getValue('check_in_hidden_$userId');

  Future<void> setCheckInCardHiddenOn(String userId, String day) =>
      localDatabaseService.setValue('check_in_hidden_$userId', day);

  String? checkInPromptedOn(String userId) =>
      localDatabaseService.getValue('check_in_prompted_$userId');

  Future<void> setCheckInPromptedOn(String userId, String day) =>
      localDatabaseService.setValue('check_in_prompted_$userId', day);
}
