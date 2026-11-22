import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';

import 'External_services/Firebase/firebase.dart';
import 'External_services/Foreground Service/fs.dart';
import 'External_services/Permissions/permissions.dart';
import 'External_services/Speech Recognition/stt.dart';
import 'External_services/Image Picker/ip.dart';
import 'External_services/File Picker/fp.dart';
import 'External_services/Contact Picker/cp.dart';
import 'External_services/Local Storage/ls.dart';
import 'External_services/Local Notifications/ln.dart';
import 'External_services/Location Services/gl.dart';
import 'External_services/Motion Sensors/ms.dart';
import 'External_services/Phone Dialler/pd.dart';
import 'External_services/Share/share.dart';
import 'External_services/Map Launcher/ml.dart';
import 'External_services/Audio Player/ap.dart';
import 'External_services/Audio Recorder/ar.dart';
import 'External_services/Ringtone/rt.dart';
import 'External_services/WebRTC/webrtc.dart';
import 'External_services/Text To Speech/tts.dart';

import 'Data_layer/service/AI Scam Service/ai_scam.dart';
import 'Data_layer/service/AI Assistant Service/ai_assistant.dart';
import 'Data_layer/service/Voice Transcription Service/voice_transcription.dart';
import 'Data_layer/service/Food Photo Service/food_photo.dart';
import 'Data_layer/service/Food Database Service/food_database.dart';
import 'Data_layer/service/Place Search Service/place_search.dart';
import 'UI_layer/viewmodel/Health Suggestion ViewModel/health_suggestion_viewmodel.dart';
import 'External_services/Geocoder/geocoder.dart';
import 'UI_layer/viewmodel/Safe Zone ViewModel/location_picker_viewmodel.dart';
import 'Data_layer/service/Battery Service/battery.dart';
import 'Data_layer/service/Live Update Service/live_update.dart';
import 'Data_layer/service/Local Database Service/local_database.dart';
import 'Data_layer/service/Local Auth Service/local_auth.dart';
import 'Data_layer/service/Auth Service/auth_service.dart';
import 'Data_layer/service/Firebase Auth Service/firebase_auth_service.dart';
import 'Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'Data_layer/service/Cloud Sync Service/cloud_sync.dart';
import 'Data_layer/service/Dialler Service/dialler.dart';
import 'Data_layer/service/Map Service/map.dart';
import 'Data_layer/repository/Wellbeing Repository/wellbeing.dart';
import 'Data_layer/repository/Live Location Repository/live_location.dart';
import 'UI_layer/viewmodel/Wellbeing ViewModel/wellbeing_sharing_viewmodel.dart';
import 'UI_layer/viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import 'UI_layer/viewmodel/Wake Word ViewModel/wake_word_viewmodel.dart';
import 'Data_layer/service/Wake Word Service/wake_word.dart';
import 'External_services/Wake Word/ww.dart';
import 'External_services/Call Screening/call_screening.dart';
import 'External_services/Battery/battery.dart';
import 'External_services/Gemini/gemini.dart';
import 'External_services/Health Connect/health_connect.dart';
import 'External_services/Pedometer/pedometer.dart';
import 'External_services/Usage Stats/us.dart';
import 'Data_layer/service/Screen Time Service/screen_time.dart';
import 'UI_layer/viewmodel/Screen Time ViewModel/screen_time_viewmodel.dart';
import 'UI_layer/viewmodel/Health Report ViewModel/health_report_viewmodel.dart';
import 'Data_layer/service/Activity Service/activity.dart';
import 'UI_layer/viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import 'External_services/Live Updates/live_updates.dart';
import 'Data_layer/service/Picker Service/picker.dart';
import 'Data_layer/service/Voice Message Service/voice_message.dart';
import 'Data_layer/service/Call Service/call.dart';
import 'UI_layer/viewmodel/Call ViewModel/call_viewmodel.dart';
import 'Data_layer/service/Notification Service/notification.dart';
import 'Data_layer/service/Location Service/location.dart';
import 'Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'Data_layer/service/Alarm Service/alarm.dart';
import 'Data_layer/service/Background Monitoring Service/background_monitoring.dart';
import 'Data_layer/service/Permission Service/permission.dart';
import 'Data_layer/service/Speech To Text Service/speech_to_text.dart';
import 'Data_layer/service/Text Preprocessing Service/text_preprocessing.dart';
import 'Data_layer/repository/Intent Repository/command_log.dart';
import 'Data_layer/repository/Intent Repository/intent_recognizer.dart';
import 'Data_layer/service/Voice Assistance Service/voice_assistance.dart';

import 'Data_layer/repository/User Repository/account_deletion.dart';
import 'Data_layer/repository/User Repository/user.dart';
import 'Data_layer/repository/User Repository/phone_directory.dart';
import 'Data_layer/repository/Settings Repository/settings.dart';
import 'Data_layer/repository/Contact Repository/contact.dart';
import 'Data_layer/repository/Contact Repository/trusted_contact.dart';
import 'Data_layer/repository/Profile Repository/profile.dart';
import 'Data_layer/repository/Reminder Repository/reminder.dart';
import 'Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import 'Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import 'Data_layer/repository/Alert Delivery Repository/alert_delivery.dart';
import 'Data_layer/repository/Device Repository/registered_device.dart';
import 'Data_layer/repository/Emergency Repository/calibration_trial.dart';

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
import 'UI_layer/viewmodel/Emergency ViewModel/calibration_viewmodel.dart';
import 'UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'UI_layer/viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import 'UI_layer/viewmodel/Check In ViewModel/check_in_viewmodel.dart';
import 'UI_layer/viewmodel/Check Request ViewModel/check_request_viewmodel.dart';
import 'UI_layer/viewmodel/Health ViewModel/health_viewmodel.dart';
import 'UI_layer/viewmodel/Privacy ViewModel/privacy_viewmodel.dart';
import 'UI_layer/viewmodel/Feedback ViewModel/feedback_viewmodel.dart';
import 'UI_layer/viewmodel/Tutorial ViewModel/tutorial_viewmodel.dart';
import 'UI_layer/viewmodel/Phone Watch ViewModel/phone_watch_viewmodel.dart';
import 'UI_layer/viewmodel/Morning Briefing ViewModel/morning_briefing_viewmodel.dart';
import 'UI_layer/viewmodel/Medical Card ViewModel/medical_card_viewmodel.dart';
import 'UI_layer/viewmodel/Medicine Stock ViewModel/medicine_stock_viewmodel.dart';
import 'UI_layer/viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import 'UI_layer/viewmodel/Cloud Sync ViewModel/cloud_sync_viewmodel.dart';
import 'UI_layer/viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import 'UI_layer/viewmodel/User Profile ViewModel/profile_photo_viewmodel.dart';
import 'Data_layer/repository/Profile Photo Repository/profile_photo.dart';
import 'UI_layer/viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import 'UI_layer/viewmodel/Chatbot ViewModel/chatbot_viewmodel.dart';
import 'UI_layer/viewmodel/Scam Check ViewModel/scam_check_viewmodel.dart';
import 'UI_layer/viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import 'UI_layer/viewmodel/Messaging ViewModel/conversation_viewmodel.dart';

/// Wires the external services, data-layer services, repositories and the
/// app-wide ViewModels:
///
///   View → ViewModel → Repository → Service → External service
///
/// Records are always kept on the device, so reminders, fall detection and
/// the Safe Zone work offline. When a Firebase project is configured
/// ([firebaseExternal] is not `null`):
/// - accounts use Firebase Authentication;
/// - the signed-in user's records are synced to Cloud Firestore;
/// - caregiver linking, remote safety alerts and acknowledgement work.
/// Without it the app runs fully on the device (on-device mode).
///
/// The device gateways can be replaced (e.g. by fakes in tests).
class AppDependencies {
  AppDependencies(
    SharedPreferences preferences, {
    LocalNotificationsExternal? localNotificationsExternal,
    TextToSpeechExternal? textToSpeechExternal,
    LocationExternal? locationExternal,
    MotionSensorsExternal? motionSensorsExternal,
    ForegroundServiceExternal? foregroundServiceExternal,
    PermissionsExternal? permissionsExternal,
    SpeechRecognitionExternal? speechRecognitionExternal,
    ImagePickerExternal? imagePickerExternal,
    FilesExternal? filesExternal,
    ContactPickerExternal? contactPickerExternal,
    PhoneDiallerExternal phoneDiallerExternal = const PhoneDiallerExternal(),
    MapLauncherExternal mapLauncherExternal = const MapLauncherExternal(),
    AudioRecorderExternal? audioRecorderExternal,
    AudioPlayerExternal? audioPlayerExternal,
    CallMediaExternal? callMediaExternal,
    RingtoneExternal? ringtoneExternal,
    WakeWordExternal? wakeWordExternal,
    LiveUpdatesExternal? liveUpdatesExternal,
    GeminiExternal? geminiExternal,
    CallScreeningExternal? callScreeningExternal,
    BatteryExternal? batteryExternal,
    PedometerExternal? pedometerExternal,
    UsageStatsExternal? usageStatsExternal,
    HealthConnectExternal? healthConnectExternal,
    GeocoderExternal? geocoderExternal,
    this.firebaseExternal,
    Duration wellbeingPublishDelay = const Duration(seconds: 3),
  }) {
    _voiceMessages = VoiceMessageService(
      recorder: audioRecorderExternal ?? AudioRecorderExternal(),
      player: audioPlayerExternal ?? AudioPlayerExternal(),
    );
    // Finding a safe place by its address (the phone's geocoder).
    _placeSearch = PlaceSearchService(geocoderExternal ?? GeocoderExternal());
    _voiceTranscription = geminiExternal == null
        ? VoiceTranscriptionService.standard()
        : VoiceTranscriptionService(geminiExternal);
    _backgroundMonitoringService = BackgroundMonitoringService(
      foregroundServiceExternal ?? ForegroundServiceExternal(),
    );
    final localStorageExternal = LocalStorageExternal(preferences);

    final localDatabaseService = LocalDatabaseService(localStorageExternal);
    _calibrationTrialRepository = CalibrationTrialRepository(
      localDatabaseService,
    );
    final firebase = firebaseExternal;
    final cloudDatabaseService = firebase == null
        ? null
        : CloudDatabaseService(firebase);
    final AuthService authService = firebase == null
        ? LocalAuthService(localDatabaseService)
        : FirebaseAuthService(
            firebase,
            cloudDatabaseService!,
            localDatabaseService,
          );
    _cloudSyncService = cloudDatabaseService == null
        ? null
        : CloudSyncService(localDatabaseService, cloudDatabaseService);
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
    // Heng Siang Lun's AI subsystem: shared text preprocessing and
    // rule-based intent recognition.
    textPreprocessingService = TextPreprocessingService();
    intentRepository = IntentRepository(
      localDatabaseService,
      IntentRecognizer(preprocessing: textPreprocessingService),
    );

    final caregiverLinkRepository = cloudDatabaseService == null
        ? null
        : CaregiverLinkRepository(cloudDatabaseService);
    _phoneDirectory = cloudDatabaseService == null
        ? null
        : PhoneDirectoryRepository(cloudDatabaseService);
    final alertDeliveryRepository = cloudDatabaseService == null
        ? null
        : AlertDeliveryRepository(
            cloudDatabaseService,
            caregiverLinkRepository!,
          );
    final deviceRepository = firebase == null
        ? null
        : DeviceRepository(
            firebase,
            cloudDatabaseService!,
            localDatabaseService,
          );
    final userRepository = UserRepository(authService);
    final settingsRepository = SettingsRepository(localDatabaseService);
    final profileRepository = ProfileRepository(localDatabaseService);
    _safetyEventRepository = SafetyEventRepository(
      localDatabaseService,
      alertDeliveryRepository: alertDeliveryRepository,
      elderlyName: () => authViewModel.currentUser?.name ?? '',
    );
    final safetyEventRepository = _safetyEventRepository;
    _safeZoneRepository = SafeZoneRepository(localDatabaseService);
    _contactRepository = ContactRepository(localDatabaseService);
    _reminderRepository = ReminderRepository(
      localDatabaseService,
      notificationService,
    );

    languageViewModel = LanguageViewModel(settingsRepository);
    authViewModel = AuthenticationViewModel(
      userRepository,
      accountDeletion: AccountDeletionRepository(
        authService: authService,
        localDatabaseService: localDatabaseService,
        cloudDatabaseService: cloudDatabaseService,
        caregiverLinkRepository: caregiverLinkRepository,
      ),
      onRegistered: (userId) => privacyViewModel.recordForNewAccount(userId),
    );
    contactListViewModel = ContactListViewModel(
      _contactRepository,
      diallerService,
      directory: _phoneDirectory,
      share: (text) => ShareExternal().shareText(text),
    );
    reminderViewModel = ReminderViewModel(
      _reminderRepository,
      notificationService,
      () => lookupAppLocalizations(languageViewModel.locale),
      liveUpdates: LiveUpdateService(
        liveUpdatesExternal ?? LiveUpdatesExternal(),
      ),
      safetyEvents: safetyEventRepository,
      onMedicineTaken: (reminder) => medicineStockViewModel.doseTaken(reminder),
    );
    medicineStockViewModel = MedicineStockViewModel(
      MedicineStockRepository(localDatabaseService),
      safetyEvents: safetyEventRepository,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      notifications: notificationService,
    );
    voiceAssistanceViewModel = VoiceAssistanceViewModel(
      voiceAssistanceService,
      profileRepository,
    );
    speechInputViewModel = SpeechInputViewModel(
      SpeechToTextService(
        speechRecognitionExternal ?? SpeechRecognitionExternal(),
      ),
      () => languageViewModel.language.code,
    );
    final imagePicker = imagePickerExternal ?? ImagePickerExternal();
    _pickers = PickerService(
      images: imagePicker,
      files: filesExternal ?? const FilesExternal(),
      contacts: contactPickerExternal ?? ContactPickerExternal(),
    );
    profilePhotoViewModel = ProfilePhotoViewModel(
      ProfilePhotoRepository(localDatabaseService, cloudDatabaseService),
      _pickers,
    );
    final permissionService = PermissionService(
      permissionsExternal ?? PermissionsExternal(),
    );
    userProfileViewModel = UserProfileViewModel(
      profileRepository,
      permissionService,
    );
    wakeWordViewModel = WakeWordViewModel(
      WakeWordService(wakeWordExternal ?? WakeWordExternal()),
      settingsRepository,
      permissionService,
      userId: () {
        final user = authViewModel.activeUser;
        return user != null && user.isElderly ? user.userId : null;
      },
    );
    final liveLocations = cloudDatabaseService == null
        ? null
        : LiveLocationRepository(cloudDatabaseService);
    safeZoneViewModel = SafeZoneViewModel(
      liveLocations: liveLocations,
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
      notificationService: notificationService,
      isAppInForeground: () =>
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
      liveLocations: liveLocations,
      dial: diallerService.openDialler,
      openUri: mapLauncherExternal.openUrl,
      medicalSummary: () => medicalCardViewModel.lockScreenSummary(
        lookupAppLocalizations(languageViewModel.locale),
      ),
    );
    voiceCommandViewModel = VoiceCommandViewModel(
      intents: intentRepository,
      userId: () => authViewModel.currentUser?.userId,
      contacts: contactListViewModel,
      reminders: reminderViewModel,
      safeZone: safeZoneViewModel,
      emergency: emergencyViewModel,
      voice: voiceAssistanceViewModel,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      languageCode: () => languageViewModel.language.code,
      messageToRead: (id) => messagingViewModel.messageToRead(messageId: id),
      setWakeWord: (on) => wakeWordViewModel.setEnabled(on),
      wakeWordAvailable: () => wakeWordViewModel.isAvailable,
    );
    messagingViewModel = MessagingViewModel(
      messages: cloudDatabaseService == null
          ? null
          : MessageRepository(cloudDatabaseService),
      links: caregiverLinkRepository,
      voice: voiceAssistanceViewModel,
      notifications: notificationService,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      isAppInForeground: () =>
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    _callRepository = cloudDatabaseService == null
        ? null
        : CallRepository(cloudDatabaseService);
    callViewModel = CallViewModel(
      messaging: messagingViewModel,
      calls: _callRepository,
      service: CallService(
        media: callMediaExternal ?? CallMediaExternal(),
        ringtone: ringtoneExternal ?? RingtoneExternal(),
      ),
      permissions: permissionService,
      voice: voiceAssistanceViewModel,
      phoneCall: diallerService.openDialler,
    );
    // "Call" on a contact (and "call ..." in the AI Assistant): a PulseChat
    // voice call when they have a linked account, otherwise the phone.
    contactListViewModel.appCall = (contact) async {
      final link = caregiverLinkViewModel.linkFor(contact);
      if (link == null || !link.isAccepted) return false;
      final conversation = messagingViewModel.conversations
          .where((c) => c.link.linkId == link.linkId)
          .firstOrNull;
      if (conversation == null) return false;
      final result = await callViewModel.startCall(
        conversation,
        video: false,
        fallbackPhone: contact.phoneNumber,
      );
      return result == CallStartResult.started;
    };
    final chatbotRepository = ChatbotRepository(
      localDatabaseService,
      engine: ChatbotEngine(preprocessing: textPreprocessingService),
    );
    chatbotViewModel = ChatbotViewModel(
      repository: chatbotRepository,
      contacts: contactListViewModel,
      voice: voiceAssistanceViewModel,
      userId: () => authViewModel.currentUser?.userId,
      languageCode: () => languageViewModel.language.code,
      name: () =>
          userProfileViewModel.preferredName ?? authViewModel.currentUser?.name,
      repliesAloud: () =>
          userProfileViewModel.profile?.chatbotRepliesAloud ?? true,
    );
    feedbackViewModel = FeedbackViewModel(
      repository: FeedbackRepository(
        localDatabaseService,
        cloudDatabaseService,
      ),
      userId: () => authViewModel.currentUser?.userId,
      role: () => authViewModel.currentUser?.role.name ?? '',
      languageCode: () => languageViewModel.language.code,
      // The last chat turns, offered (unticked) on the form.
      recentChat: () => [
        for (final r in chatbotViewModel.messages) ...[
          'You: ${r.userMessage}',
          'Assistant: ${r.reply.text}',
        ],
      ],
    );
    assistantViewModel = AssistantViewModel(
      chatbot: chatbotViewModel,
      commands: voiceCommandViewModel,
      voice: voiceAssistanceViewModel,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      ai: geminiExternal == null
          ? AiAssistantService.forAssistant()
          : AiAssistantService(geminiExternal),
      settings: settingsRepository,
      userId: () => authViewModel.currentUser?.userId,
      // Names, relationships and reminder titles only.
      aiContext: () => AiAssistantContext(
        now: DateTime.now(),
        languageCode: languageViewModel.language.code,
        name:
            userProfileViewModel.preferredName ??
            authViewModel.currentUser?.name,
        contacts: [
          for (final c in contactListViewModel.contacts)
            c.relationshipLabel.trim().isEmpty
                ? c.name
                : '${c.name} (${c.relationshipLabel})',
        ],
        reminders: [
          for (final r in reminderViewModel.reminders)
            if (r.isActive) r.title,
        ],
      ),
    );
    scamCheckViewModel = ScamCheckViewModel(
      repository: ScamDetectionRepository(
        localDatabaseService,
        detector: ScamDetector(preprocessing: textPreprocessingService),
        // At most 3 keys per model, so a busy model cannot stall the
        // check for minutes; the rules answer when Gemini cannot.
        ai: AiScamService(
          geminiExternal ?? GeminiExternal(attemptsPerModel: 3),
        ),
      ),
      contacts: contactListViewModel,
      voiceCommands: voiceCommandViewModel,
      userId: () => authViewModel.currentUser?.userId,
      profile: () => userProfileViewModel.profile,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      voice: voiceAssistanceViewModel,
      messaging: messagingViewModel,
      dial: diallerService.openDialler,
      notify: (title, body) => notificationService.showSafetyAlert(
        id: NotificationService.scamWatchAlertId,
        title: title,
        body: body,
      ),
      openWeb: mapLauncherExternal.openUrl,
      calls: callScreeningExternal ?? CallScreeningExternal(),
    );
    // New or changed trusted contacts: no warning when they call.
    contactListViewModel.addListener(
      () => unawaited(scamCheckViewModel.syncCallWarnings()),
    );
    caregiverLinkViewModel = CaregiverLinkViewModel(
      caregiverLinkRepository,
      contactRepository: _contactRepository,
    );
    // Contacts lists every linked caregiver, with or without a contact.
    contactListViewModel.links = () => caregiverLinkViewModel.links;
    caregiverLinkViewModel.addListener(contactListViewModel.linksChanged);
    final wellbeingRepository = cloudDatabaseService == null
        ? null
        : WellbeingRepository(cloudDatabaseService);
    caregiverHomeViewModel = CaregiverHomeViewModel(
      linkRepository: caregiverLinkRepository,
      deliveryRepository: alertDeliveryRepository,
      deviceRepository: deviceRepository,
      notificationService: notificationService,
      mapService: MapService(mapLauncherExternal),
      diallerService: diallerService,
      wellbeingRepository: wellbeingRepository,
      liveLocations: liveLocations,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
    );
    wellbeingSharingViewModel = WellbeingSharingViewModel(
      repository: wellbeingRepository,
      chatbot: chatbotRepository,
      reminders: _reminderRepository,
      isSharing: () => caregiverLinkViewModel.isSharingWellbeing,
      delay: wellbeingPublishDelay,
    );
    caregiverLinkViewModel.addListener(
      wellbeingSharingViewModel.sharingChanged,
    );
    medicalCardViewModel = MedicalCardViewModel(
      MedicalCardRepository(localDatabaseService),
      reminderMedicines: () => [
        for (final r in reminderViewModel.reminders)
          if (r.isActive && r.isMedication) r.title,
      ],
    );
    privacyViewModel = PrivacyViewModel(settingsRepository);
    tutorialViewModel = TutorialViewModel(settingsRepository);
    phoneWatchViewModel = PhoneWatchViewModel(
      settings: settingsRepository,
      safetyEvents: safetyEventRepository,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      battery: BatteryService(batteryExternal ?? BatteryExternal()),
      motion: motionSensorService,
      notifications: notificationService,
    );
    morningBriefingViewModel = MorningBriefingViewModel(
      settings: settingsRepository,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      reminders: () => reminderViewModel.reminders,
      speak: (text) =>
          voiceAssistanceService.speak(text, priority: SpeechPriority.normal),
      name: () =>
          userProfileViewModel.preferredName ?? authViewModel.currentUser?.name,
      isLow: medicineStockViewModel.isLow,
    );
    screenTimeViewModel = ScreenTimeViewModel(
      ScreenTimeService(usageStatsExternal ?? UsageStatsExternal()),
      share: wellbeingSharingViewModel.updateScreenTime,
    );
    healthReportViewModel = HealthReportViewModel(
      summary: wellbeingSharingViewModel.currentSummary,
    );
    // 100 everyday foods with calories per 100 g, to check the photo
    // estimate against (and to look a food up by name).
    final foodTable = FoodDatabaseService();
    final foodPhotos = geminiExternal == null
        ? FoodPhotoService.standard(database: foodTable)
        : FoodPhotoService(geminiExternal, database: foodTable);
    dailyHealthViewModel = DailyHealthViewModel(
      repository: DailyHealthRepository(localDatabaseService),
      steps: StepCounterService(pedometerExternal ?? PedometerExternal()),
      healthConnect: HealthConnectService(
        healthConnectExternal ?? HealthConnectExternal(),
      ),
      share: wellbeingSharingViewModel.updateActivity,
      pickers: _pickers,
      searchFoods: foodTable.search,
      estimateFood: foodPhotos.isAvailable
          ? (photo) => foodPhotos.estimate(
              photo,
              languageCode: languageViewModel.language.code,
            )
          : null,
    );
    healthViewModel = HealthViewModel(
      HealthRepository(localDatabaseService),
      share: wellbeingSharingViewModel.updateHealth,
    );
    // "Today's tips for you": Gemini's health and exercise suggestions,
    // suited to an older person, from today's records.
    final healthTips = geminiExternal == null
        ? HealthSuggestionService.standard()
        : HealthSuggestionService(geminiExternal);
    healthSuggestionViewModel = HealthSuggestionViewModel(
      storage: localDatabaseService,
      snapshot: _healthSnapshot,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      languageCode: () => languageViewModel.language.code,
      suggest: healthTips.isAvailable
          ? (snapshot, {avoid = const []}) => healthTips.suggest(
              snapshot,
              languageCode: languageViewModel.language.code,
              avoid: avoid,
            )
          : null,
    );
    checkRequestViewModel = CheckRequestViewModel(
      cloudDatabaseService == null
          ? null
          : CheckRequestRepository(cloudDatabaseService),
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      notifications: notificationService,
      speak: (text) => voiceAssistanceViewModel.speak(
        text,
        priority: SpeechPriority.message,
      ),
      onOk: () => checkInViewModel.checkIn(),
      onNeedHelp: () => emergencyViewModel.triggerManualSos(),
    );
    checkInViewModel = CheckInViewModel(
      settings: settingsRepository,
      safetyEvents: safetyEventRepository,
      shareCheckIn: (at, hour) => wellbeingSharingViewModel.updateCheckIn(
        lastCheckInAt: at,
        checkInHour: hour,
      ),
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      notifications: notificationService,
    );
    // "Hi Po" pauses while speech-to-text has the microphone.
    speechInputViewModel.addListener(
      () => wakeWordViewModel.setSpeechListening(
        speechInputViewModel.isListening,
      ),
    );
    cloudSyncViewModel = CloudSyncViewModel(isEnabled: firebase != null);

    // Session-scoped ViewModels follow the signed-in user.
    authViewModel.addListener(_syncSignedInUser);
    languageViewModel.addListener(_syncLanguage);
    // Keep monitoring alive in the background while it is switched on.
    emergencyViewModel.addListener(_syncBackgroundMonitoring);
    safeZoneViewModel.addListener(_syncBackgroundMonitoring);
    languageViewModel.addListener(_syncBackgroundMonitoring);
  }

  /// Creates the dependencies, prepares device services and restores any
  /// saved session.
  static Future<AppDependencies> initialise({
    LocalNotificationsExternal? localNotificationsExternal,
    TextToSpeechExternal? textToSpeechExternal,
    LocationExternal? locationExternal,
    MotionSensorsExternal? motionSensorsExternal,
    ForegroundServiceExternal? foregroundServiceExternal,
    SpeechRecognitionExternal? speechRecognitionExternal,
    ImagePickerExternal? imagePickerExternal,
    FilesExternal? filesExternal,
    ContactPickerExternal? contactPickerExternal,
    PhoneDiallerExternal phoneDiallerExternal = const PhoneDiallerExternal(),
    MapLauncherExternal mapLauncherExternal = const MapLauncherExternal(),
    AudioRecorderExternal? audioRecorderExternal,
    AudioPlayerExternal? audioPlayerExternal,
    CallMediaExternal? callMediaExternal,
    RingtoneExternal? ringtoneExternal,
    WakeWordExternal? wakeWordExternal,
    PermissionsExternal? permissionsExternal,
    CallScreeningExternal? callScreeningExternal,
    GeminiExternal? geminiExternal,
    PedometerExternal? pedometerExternal,
    UsageStatsExternal? usageStatsExternal,
    HealthConnectExternal? healthConnectExternal,
    GeocoderExternal? geocoderExternal,
    bool connectFirebase = true,
  }) async {
    await initializeDateFormatting();
    final firebase = connectFirebase
        ? await FirebaseExternal.initialise()
        : null;
    final dependencies = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: localNotificationsExternal,
      textToSpeechExternal: textToSpeechExternal,
      locationExternal: locationExternal,
      motionSensorsExternal: motionSensorsExternal,
      phoneDiallerExternal: phoneDiallerExternal,
      mapLauncherExternal: mapLauncherExternal,
      audioRecorderExternal: audioRecorderExternal,
      audioPlayerExternal: audioPlayerExternal,
      callMediaExternal: callMediaExternal,
      ringtoneExternal: ringtoneExternal,
      wakeWordExternal: wakeWordExternal,
      permissionsExternal: permissionsExternal,
      foregroundServiceExternal: foregroundServiceExternal,
      speechRecognitionExternal: speechRecognitionExternal,
      imagePickerExternal: imagePickerExternal,
      filesExternal: filesExternal,
      contactPickerExternal: contactPickerExternal,
      callScreeningExternal: callScreeningExternal,
      geminiExternal: geminiExternal,
      pedometerExternal: pedometerExternal,
      usageStatsExternal: usageStatsExternal,
      healthConnectExternal: healthConnectExternal,
      geocoderExternal: geocoderExternal,
      firebaseExternal: firebase,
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
  late final VoiceCommandViewModel voiceCommandViewModel;
  late final CaregiverLinkViewModel caregiverLinkViewModel;
  late final CaregiverHomeViewModel caregiverHomeViewModel;

  /// Shares the elderly user's well-being summary with caregivers they
  /// allow; told when the app is opened again (see `main.dart`).
  late final WellbeingSharingViewModel wellbeingSharingViewModel;

  /// The elderly user's daily "I'm OK" check-in; told when the app is
  /// opened again (see `main.dart`).
  late final CheckInViewModel checkInViewModel;

  /// "Are you OK?" from caregivers, answered by the elderly user.
  late final CheckRequestViewModel checkRequestViewModel;

  /// The elderly user's health readings.
  late final HealthViewModel healthViewModel;
  late final DailyHealthViewModel dailyHealthViewModel;
  late final HealthSuggestionViewModel healthSuggestionViewModel;

  /// Today's records for the health suggestions: steps, sleep, food, the
  /// latest readings and the medical card's conditions and allergies.
  HealthSnapshot _healthSnapshot() {
    final now = DateTime.now();
    final daily = dailyHealthViewModel;
    final pastSteps = [
      for (final d in daily.stepWeek)
        if (d.day.isBefore(dayOf(now)) && d.steps > 0) d.steps,
    ];
    final pastSleep = [
      for (var i = 1; i <= 7; i++)
        ?daily.sleepMinutesOn(dayOf(now).subtract(Duration(days: i))),
    ];
    final card = medicalCardViewModel.card;
    return HealthSnapshot(
      now: now,
      stepsToday: daily.stepsToday,
      stepGoal: daily.stepGoal,
      averageSteps: pastSteps.isEmpty
          ? null
          : pastSteps.reduce((a, b) => a + b) ~/ pastSteps.length,
      sleepLastNightMinutes: daily.lastSleep?.length.inMinutes,
      averageSleepMinutes: pastSleep.isEmpty
          ? null
          : pastSleep.reduce((a, b) => a + b) ~/ pastSleep.length,
      kcalToday: daily.kcalToday,
      readings: HealthSnapshot.latestReadings(healthViewModel.readings, now),
      conditions: card.conditions,
      allergies: card.allergies,
    );
  }

  /// Screen time on the Health tab.
  late final ScreenTimeViewModel screenTimeViewModel;

  /// The elderly user's health report (charts and PDF).
  late final HealthReportViewModel healthReportViewModel;
  late final MorningBriefingViewModel morningBriefingViewModel;

  /// Agreement to the privacy notice.
  late final PrivacyViewModel privacyViewModel;
  late final FeedbackViewModel feedbackViewModel;
  late final TutorialViewModel tutorialViewModel;

  /// Low battery and no-movement alerts.
  late final PhoneWatchViewModel phoneWatchViewModel;

  /// The elderly user's emergency medical card.
  late final MedicalCardViewModel medicalCardViewModel;

  /// Tablets left per medication reminder, and "running low" warnings.
  late final MedicineStockViewModel medicineStockViewModel;
  late final CloudSyncViewModel cloudSyncViewModel;
  late final UserProfileViewModel userProfileViewModel;
  late final ProfilePhotoViewModel profilePhotoViewModel;
  late final PickerService _pickers;
  late final VoiceMessageService _voiceMessages;
  late final VoiceTranscriptionService _voiceTranscription;
  late final PlaceSearchService _placeSearch;
  late final SpeechInputViewModel speechInputViewModel;
  late final ChatbotViewModel chatbotViewModel;

  /// The one assistant: the well-being chat that also takes tasks.
  late final AssistantViewModel assistantViewModel;

  /// "Hi Po" while the app is open (see `main.dart` for when it listens).
  late final WakeWordViewModel wakeWordViewModel;
  late final ScamCheckViewModel scamCheckViewModel;
  late final MessagingViewModel messagingViewModel;

  /// Voice and video calls with linked people (app-wide, one at a time).
  late final CallViewModel callViewModel;
  late final CallRepository? _callRepository;
  late final TextPreprocessingService textPreprocessingService;
  late final IntentRepository intentRepository;

  /// `null` in on-device mode.
  final FirebaseExternal? firebaseExternal;
  bool get isCloudEnabled => firebaseExternal != null;

  late final ContactRepository _contactRepository;

  /// Which numbers are PulseChat accounts; `null` in on-device mode.
  late final PhoneDirectoryRepository? _phoneDirectory;
  late final ReminderRepository _reminderRepository;
  late final SafeZoneRepository _safeZoneRepository;
  late final LocationService _locationService;
  late final SafetyEventRepository _safetyEventRepository;
  late final CalibrationTrialRepository _calibrationTrialRepository;
  late final CloudSyncService? _cloudSyncService;
  late final BackgroundMonitoringService _backgroundMonitoringService;
  String? _attachedUserId;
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
      pickers: _pickers,
      directory: _phoneDirectory,
      share: (text) => ShareExternal().shareText(text),
    );
  }

  ReminderFormViewModel createReminderFormViewModel({
    required String elderlyUserId,
    Reminder? existing,
    ReminderDraft? draft,
  }) {
    return ReminderFormViewModel(
      reminderRepository: _reminderRepository,
      contentFor: reminderViewModel.notificationContentFor,
      elderlyUserId: elderlyUserId,
      existing: existing,
      draft: draft,
      defaultReadAloud: voiceAssistanceViewModel.automaticReadingEnabled,
    );
  }

  ConversationViewModel createConversationViewModel(
    Conversation conversation,
  ) => ConversationViewModel(
    conversation: conversation,
    messaging: messagingViewModel,
    voice: voiceAssistanceViewModel,
    riskOf: (message) => scamCheckViewModel.quickRisk(
      message.messageText,
      sender: message.senderName,
    ),
    pickers: _pickers,
    voiceMessages: _voiceMessages,
    calls: _callRepository,
    transcribe: _voiceTranscription.isAvailable
        ? _voiceTranscription.transcribe
        : null,
  );

  CalibrationViewModel createCalibrationViewModel() => CalibrationViewModel(
    repository: _calibrationTrialRepository,
    emergency: emergencyViewModel,
  );

  /// Choosing a safe place on the map or by its address.
  LocationPickerViewModel createLocationPickerViewModel(FoundPlace? initial) =>
      LocationPickerViewModel(
        places: _placeSearch,
        locationService: _locationService,
        initial: initial,
      );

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

  void _syncSignedInUser() => unawaited(_attachSignedInUser());

  /// Attaches the session-scoped ViewModels to the signed-in user (once
  /// the email is verified: [AuthenticationViewModel.activeUser]). With
  /// Firebase, the user's cloud records are downloaded first so a new phone
  /// does not briefly look empty.
  Future<void> _attachSignedInUser() async {
    final user = authViewModel.activeUser;
    if (user?.userId == _attachedUserId) return;
    _attachedUserId = user?.userId;
    final sync = _cloudSyncService;
    if (sync != null) {
      cloudSyncViewModel.setRestoring(user != null);
      await sync.attachUser(user?.userId);
      cloudSyncViewModel.setRestoring(false);
      if (authViewModel.activeUser?.userId != user?.userId) return;
    }
    final elderlyUserId = user != null && user.isElderly ? user.userId : null;
    final caregiverUserId = user != null && !user.isElderly
        ? user.userId
        : null;
    caregiverLinkViewModel.attachUser(
      elderlyUserId,
      name: user?.name ?? '',
      phoneNumber: user?.phoneNumber ?? '',
    );
    caregiverHomeViewModel.attachUser(
      caregiverUserId,
      name: user?.name ?? '',
      email: user?.email ?? '',
    );
    contactListViewModel.attachUser(elderlyUserId);
    reminderViewModel.attachUser(elderlyUserId);
    wellbeingSharingViewModel.attachUser(elderlyUserId);
    checkInViewModel.attachUser(elderlyUserId);
    phoneWatchViewModel.attachUser(elderlyUserId);
    morningBriefingViewModel.attachUser(elderlyUserId);
    healthViewModel.attachUser(elderlyUserId);
    unawaited(dailyHealthViewModel.attachUser(elderlyUserId));
    healthSuggestionViewModel.attachUser(elderlyUserId);
    checkRequestViewModel.attachUser(
      user?.userId,
      isElderly: user?.isElderly ?? false,
    );
    medicalCardViewModel.attachUser(elderlyUserId);
    wakeWordViewModel.userChanged();
    safeZoneViewModel.attachUser(elderlyUserId);
    emergencyViewModel.attachUser(elderlyUserId);
    voiceAssistanceViewModel.attachUser(user?.userId);
    userProfileViewModel.attachUser(user?.userId);
    profilePhotoViewModel.attachUser(user?.userId);
    messagingViewModel.attachUser(
      user?.userId,
      isElderly: user?.isElderly ?? false,
      name: user?.name ?? '',
    );
    if (sync != null && elderlyUserId != null) {
      // Reminders restored from the cloud need notifications on this phone.
      unawaited(reminderViewModel.rescheduleNotifications());
      unawaited(_safetyEventRepository.republishRecent(elderlyUserId));
    }
  }

  /// Runs the foreground service while fall detection or Safe-Zone
  /// monitoring is on for a signed-in elderly user (Chapter 3 §3.1.1,
  /// §3.1.2), so both keep working when the user switches apps.
  void _syncBackgroundMonitoring() {
    final user = authViewModel.activeUser;
    final isElderly = user != null && user.isElderly;
    final needs = MonitoringNeeds(
      fallDetection: isElderly && emergencyViewModel.isMonitoringFalls,
      safeZone: isElderly && safeZoneViewModel.isMonitoring,
    );
    final l10n = lookupAppLocalizations(languageViewModel.locale);
    unawaited(
      _backgroundMonitoringService.update(
        needs,
        title: l10n.backgroundMonitoringTitle,
        text: needs.fallDetection && needs.safeZone
            ? l10n.backgroundMonitoringBoth
            : needs.fallDetection
            ? l10n.backgroundMonitoringFall
            : l10n.backgroundMonitoringSafeZone,
      ),
    );
  }

  Future<void> _syncLanguage() async {
    final language = languageViewModel.language;
    if (language == _syncedLanguage) return;
    _syncedLanguage = language;
    await voiceAssistanceViewModel.setLanguage(language);
    await reminderViewModel.onLanguageChanged();
  }
}
