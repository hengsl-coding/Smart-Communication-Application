import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';

import 'External_services/Local Storage/ls.dart';
import 'External_services/Local Notifications/ln.dart';
import 'External_services/Location Services/gl.dart';
import 'External_services/Motion Sensors/ms.dart';
import 'External_services/Phone Dialler/pd.dart';
import 'External_services/Text To Speech/tts.dart';

import 'Data_layer/service/Local Database Service/local_database.dart';
import 'Data_layer/service/Local Auth Service/local_auth.dart';
import 'Data_layer/service/Dialler Service/dialler.dart';
import 'Data_layer/service/Notification Service/notification.dart';
import 'Data_layer/service/Location Service/location.dart';
import 'Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'Data_layer/service/Alarm Service/alarm.dart';
import 'Data_layer/service/Voice Assistance Service/voice_assistance.dart';

import 'Data_layer/repository/User Repository/user.dart';
import 'Data_layer/repository/Settings Repository/settings.dart';
import 'Data_layer/repository/Contact Repository/contact.dart';
import 'Data_layer/repository/Contact Repository/trusted_contact.dart';
import 'Data_layer/repository/Profile Repository/profile.dart';
import 'Data_layer/repository/Reminder Repository/reminder.dart';
import 'Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import 'Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'Data_layer/repository/Safety Event Repository/safety_event.dart';

import 'UI_layer/viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import 'UI_layer/viewmodel/Language ViewModel/language_viewmodel.dart';
import 'UI_layer/viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import 'UI_layer/viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';
import 'UI_layer/viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import 'UI_layer/viewmodel/Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import 'UI_layer/viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import 'UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import 'UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_form_viewmodel.dart';
import 'UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';

/// Wires the external services, data-layer services, repositories and the
/// app-wide ViewModels:
///
///   View → ViewModel → Repository → Service → External service
///
/// No cloud API is used yet: data is stored on the device, reminders use
/// Android local notifications, speech uses the device TTS engine and the
/// Safe Zone and emergency location use the phone's own GPS (no map API) and
/// fall detection uses the phone's motion sensors.
/// Moving to Firebase later means adding `External_services/Firebase…`
/// gateways plus Firestore / Firebase Auth services and handing those to the
/// repositories here; ViewModels and Views stay unchanged.
///
/// The device gateways can be replaced (e.g. by fakes in tests).
class AppDependencies {
  AppDependencies(
    SharedPreferences preferences, {
    LocalNotificationsExternal? localNotificationsExternal,
    TextToSpeechExternal? textToSpeechExternal,
    LocationExternal? locationExternal,
    MotionSensorsExternal? motionSensorsExternal,
    PhoneDiallerExternal phoneDiallerExternal = const PhoneDiallerExternal(),
  }) {
    final localStorageExternal = LocalStorageExternal(preferences);

    final localDatabaseService = LocalDatabaseService(localStorageExternal);
    final localAuthService = LocalAuthService(localDatabaseService);
    final diallerService = DiallerService(phoneDiallerExternal);
    notificationService = NotificationService(
      localNotificationsExternal ?? LocalNotificationsExternal(),
    );
    final voiceAssistanceService = VoiceAssistanceService(
      textToSpeechExternal ?? TextToSpeechExternal(),
    );
    _locationService = LocationService(locationExternal ?? LocationExternal());
    final motionSensorService = MotionSensorService(
      motionSensorsExternal ?? MotionSensorsExternal(),
    );
    final alarmService = AlarmService(notificationService);

    final userRepository = UserRepository(localAuthService);
    final settingsRepository = SettingsRepository(localDatabaseService);
    final profileRepository = ProfileRepository(localDatabaseService);
    final safetyEventRepository = SafetyEventRepository(localDatabaseService);
    _safeZoneRepository = SafeZoneRepository(localDatabaseService);
    _contactRepository = ContactRepository(localDatabaseService);
    _reminderRepository = ReminderRepository(
      localDatabaseService,
      notificationService,
    );

    languageViewModel = LanguageViewModel(settingsRepository);
    authViewModel = AuthenticationViewModel(userRepository);
    contactListViewModel = ContactListViewModel(
      _contactRepository,
      diallerService,
    );
    reminderViewModel = ReminderViewModel(
      _reminderRepository,
      notificationService,
      () => lookupAppLocalizations(languageViewModel.locale),
    );
    voiceAssistanceViewModel = VoiceAssistanceViewModel(
      voiceAssistanceService,
      profileRepository,
    );
    safeZoneViewModel = SafeZoneViewModel(
      safeZoneRepository: _safeZoneRepository,
      safetyEventRepository: safetyEventRepository,
      settingsRepository: settingsRepository,
      locationService: _locationService,
      notificationService: notificationService,
      voiceAssistanceService: voiceAssistanceService,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
    );
    emergencyViewModel = EmergencyViewModel(
      safetyEventRepository: safetyEventRepository,
      contactRepository: _contactRepository,
      settingsRepository: settingsRepository,
      locationService: _locationService,
      motionSensorService: motionSensorService,
      alarmService: alarmService,
      voiceAssistanceService: voiceAssistanceService,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
    );

    // Session-scoped ViewModels follow the signed-in user.
    authViewModel.addListener(_syncSignedInUser);
    languageViewModel.addListener(_syncLanguage);
  }

  /// Creates the dependencies, prepares device services and restores any
  /// saved session.
  static Future<AppDependencies> initialise({
    LocalNotificationsExternal? localNotificationsExternal,
    TextToSpeechExternal? textToSpeechExternal,
    LocationExternal? locationExternal,
    MotionSensorsExternal? motionSensorsExternal,
  }) async {
    await initializeDateFormatting();
    final dependencies = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: localNotificationsExternal,
      textToSpeechExternal: textToSpeechExternal,
      locationExternal: locationExternal,
      motionSensorsExternal: motionSensorsExternal,
    );
    try {
      await dependencies.notificationService.initialise();
    } catch (e) {
      // The app must still open; reminders then only show inside the app.
      debugPrint('Notifications unavailable: $e');
    }
    await dependencies._syncLanguage();
    await dependencies.authViewModel.restoreSession();
    return dependencies;
  }

  late final NotificationService notificationService;
  late final LanguageViewModel languageViewModel;
  late final AuthenticationViewModel authViewModel;
  late final ContactListViewModel contactListViewModel;
  late final ReminderViewModel reminderViewModel;
  late final VoiceAssistanceViewModel voiceAssistanceViewModel;
  late final SafeZoneViewModel safeZoneViewModel;
  late final EmergencyViewModel emergencyViewModel;

  late final ContactRepository _contactRepository;
  late final ReminderRepository _reminderRepository;
  late final SafeZoneRepository _safeZoneRepository;
  late final LocationService _locationService;
  AppLanguage? _syncedLanguage;

  ContactFormViewModel createContactFormViewModel({
    required String elderlyUserId,
    TrustedContact? existing,
    bool isInitialSetup = false,
  }) {
    return ContactFormViewModel(
      contactRepository: _contactRepository,
      elderlyUserId: elderlyUserId,
      existing: existing,
      isInitialSetup: isInitialSetup,
    );
  }

  ReminderFormViewModel createReminderFormViewModel({
    required String elderlyUserId,
    Reminder? existing,
  }) {
    return ReminderFormViewModel(
      reminderRepository: _reminderRepository,
      contentFor: reminderViewModel.notificationContentFor,
      elderlyUserId: elderlyUserId,
      existing: existing,
      defaultReadAloud: voiceAssistanceViewModel.automaticReadingEnabled,
    );
  }

  SafeZoneFormViewModel createSafeZoneFormViewModel({
    required String elderlyUserId,
    required String defaultName,
    SafeZone? existing,
  }) {
    return SafeZoneFormViewModel(
      safeZoneRepository: _safeZoneRepository,
      locationService: _locationService,
      elderlyUserId: elderlyUserId,
      defaultName: defaultName,
      existing: existing,
    );
  }

  void _syncSignedInUser() {
    final user = authViewModel.currentUser;
    final elderlyUserId = user != null && user.isElderly ? user.userId : null;
    contactListViewModel.attachUser(elderlyUserId);
    reminderViewModel.attachUser(elderlyUserId);
    safeZoneViewModel.attachUser(elderlyUserId);
    emergencyViewModel.attachUser(elderlyUserId);
    voiceAssistanceViewModel.attachUser(user?.userId);
  }

  Future<void> _syncLanguage() async {
    final language = languageViewModel.language;
    if (language == _syncedLanguage) return;
    _syncedLanguage = language;
    await voiceAssistanceViewModel.setLanguage(language);
    await reminderViewModel.onLanguageChanged();
  }
}
