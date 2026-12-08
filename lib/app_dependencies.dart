import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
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
import 'External_services/Map Launcher/ml.dart';
import 'External_services/Audio Player/ap.dart';
import 'External_services/Audio Recorder/ar.dart';
import 'External_services/Ringtone/rt.dart';
import 'External_services/WebRTC/webrtc.dart';
import 'External_services/Text To Speech/tts.dart';

import 'Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import 'Data_layer/service/AI Scam Service/ai_scam.dart';
import 'Data_layer/service/AI Assistant Service/ai_assistant.dart';
import 'Data_layer/service/Voice Transcription Service/voice_transcription.dart';
import 'Data_layer/service/Food Photo Service/food_photo.dart';
import 'Data_layer/service/Food Database Service/food_database.dart';
import 'Data_layer/service/Place Search Service/place_search.dart';
import 'UI_layer/viewmodel/Health Suggestion ViewModel/health_suggestion_viewmodel.dart';
import 'UI_layer/viewmodel/Caregiver Chat ViewModel/caregiver_chat_viewmodel.dart';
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
import 'UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'UI_layer/viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import 'UI_layer/viewmodel/Friend ViewModel/friend_viewmodel.dart';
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
import 'Data_layer/service/Push Notification Service/push_notification.dart';
import 'Data_layer/service/Share Service/share.dart';
import 'Data_layer/service/Call Screening Service/call_screening.dart';
import 'Data_layer/service/Health Suggestion Service/health_suggestion.dart';
import 'UI_layer/viewmodel/view_model_factory.dart';

part 'demo_data.dart';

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
class AppDependencies implements ViewModelFactory {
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
    _localDb = localDatabaseService;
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
            PushNotificationService(firebase),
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
      directory: _phoneDirectory,
      share: (text) => ShareService().shareText(text),
    );
    reminderViewModel = ReminderViewModel(
      _reminderRepository,
      notificationService,
      () => lookupAppLocalizations(languageViewModel.locale),
      liveUpdates: LiveUpdateService(
        liveUpdatesExternal ?? LiveUpdatesExternal(),
      ),
      safetyEvents: safetyEventRepository,
      onMedicineTaken: (reminder, occurrenceId) => medicineStockViewModel
          .doseTaken(reminder, occurrenceId: occurrenceId),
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
      // On a phone, short pauses do not end what the user is saying (the
      // recogniser itself stops after a second or two). A recogniser given
      // here (tests) ends at once, as each test decides.
      keepListeningFor: speechRecognitionExternal == null
          ? const Duration(seconds: 4)
          : Duration.zero,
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
      // Elderly users and caregivers: "Hi Po" opens their AI Assistant.
      userId: () => authViewModel.activeUser?.userId,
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
      // The view-models below are created later; these run only when the
      // user asks, after start-up.
      hooks: AssistantHooks(
        logReading: (type, value, value2) =>
            healthViewModel.add(type, value, value2: value2),
        logSleep: (from, to) => dailyHealthViewModel.logSleep(from, to),
        healthSummary: _spokenHealthSummary,
        checkIn: () => checkInViewModel.checkIn(),
        dailyPlan: () => morningBriefingViewModel.briefingText(),
        messageRecipients: () => messagingViewModel.recipientNames,
        messageFriends: () => messagingViewModel.friendNames,
        sendMessage: (name, text) => messagingViewModel.sendTo(name, text),
      ),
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
    );
    // "Call" on a contact (SOS and "call ..." in the AI Assistant too):
    // always a PulseChat voice call, with a linked caregiver or a friend.
    // The phone dialler is never opened for a person.
    contactListViewModel.appCall = (contact) async {
      // A linked caregiver, or else a friend (another elderly user).
      final caregiverLink = caregiverLinkViewModel.linkFor(contact);
      final link = caregiverLink != null && caregiverLink.isAccepted
          ? caregiverLink
          : contactListViewModel.entries
                .where((e) => e.contact?.contactId == contact.contactId)
                .firstOrNull
                ?.chatLink;
      if (link == null || !link.isAccepted) return false;
      final conversation = messagingViewModel.conversations
          .where((c) => c.link.linkId == link.linkId)
          .firstOrNull;
      if (conversation == null) return false;
      final result = await callViewModel.startCall(conversation, video: false);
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
        // The fast model first (the full one is often busy or out of
        // free quota), at most 4 tries of 12 s, so a check never stalls;
        // the rules answer when Gemini cannot.
        ai: AiScamService(
          geminiExternal ??
              GeminiExternal(
                models: const [
                  'gemini-flash-lite-latest',
                  'gemini-flash-latest',
                ],
                timeout: const Duration(seconds: 12),
                attemptsPerModel: 3,
                maxAttempts: 4,
              ),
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
      calls: CallScreeningService(
        callScreeningExternal ?? CallScreeningExternal(),
      ),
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
    contactListViewModel.accountMissing = caregiverLinkViewModel.accountMissing;
    caregiverLinkViewModel.addListener(contactListViewModel.linksChanged);
    friendViewModel = FriendViewModel(
      caregiverLinkRepository,
      contactRepository: _contactRepository,
    );
    contactListViewModel.friendWith = friendViewModel.linkWith;
    friendViewModel.addListener(contactListViewModel.linksChanged);
    final wellbeingRepository = cloudDatabaseService == null
        ? null
        : WellbeingRepository(cloudDatabaseService);
    caregiverHomeViewModel = CaregiverHomeViewModel(
      linkRepository: caregiverLinkRepository,
      deliveryRepository: alertDeliveryRepository,
      deviceRepository: deviceRepository,
      notificationService: notificationService,
      mapService: MapService(mapLauncherExternal),
      wellbeingRepository: wellbeingRepository,
      liveLocations: liveLocations,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      storage: localDatabaseService,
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
    // Someone linked or unlinked (either side): photos refused before are
    // asked for again, so a newly linked person's photo shows at once.
    var linkedIds = <String>{};
    void linksMaybeChanged() {
      final now = {
        for (final l in caregiverLinkViewModel.links)
          if (l.isAccepted) l.linkId,
        for (final l in caregiverHomeViewModel.linkedElderly) l.linkId,
      };
      if (setEquals(now, linkedIds)) return;
      linkedIds = now;
      profilePhotoViewModel.retryUnavailable();
    }

    caregiverLinkViewModel.addListener(linksMaybeChanged);
    caregiverHomeViewModel.addListener(linksMaybeChanged);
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
      shareWatch: wellbeingSharingViewModel.updateWatch,
      // A worrying watch reading (very high heart rate, low blood oxygen):
      // tell the user, and alert caregivers the same way as a low battery
      // (accepted links with alerts on).
      onWatchAlert: (userId, kind, value, at) async {
        final l10n = lookupAppLocalizations(languageViewModel.locale);
        final (id, title, body, type, detail) = switch (kind) {
          WatchAlert.highHeartRate => (
            NotificationService.highHeartRateId,
            l10n.highHeartRateTitle(value),
            l10n.highHeartRateBody,
            SafetyEventType.highHeartRate,
            '$value bpm',
          ),
          WatchAlert.lowBloodOxygen => (
            NotificationService.lowBloodOxygenId,
            l10n.lowBloodOxygenTitle(value),
            l10n.lowBloodOxygenBody,
            SafetyEventType.lowBloodOxygen,
            '$value%',
          ),
        };
        try {
          await notificationService.showSafetyAlert(
            id: id,
            title: title,
            body: body,
          );
        } catch (e) {
          debugPrint('Watch alert notification failed: $e');
        }
        final key = '$userId-${type.name}-${at.millisecondsSinceEpoch}';
        await safetyEventRepository.recordEvent(
          SafetyEvent(
            eventId: key,
            elderlyUserId: userId,
            eventType: type,
            triggerSource: 'watch',
            triggeredAt: at,
            idempotencyKey: key,
            detail: detail,
          ),
        );
      },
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
    final healthTips = HealthSuggestionRepository(
      geminiExternal == null
          ? HealthSuggestionService.standard()
          : HealthSuggestionService(geminiExternal),
    );
    // The caregiver's AI Assistant: a plain chat with Gemini.
    // Quick answers first: the Lite model, a short wait, few tries.
    final caregiverChat = CaregiverChatService(
      geminiExternal ??
          GeminiExternal(
            models: const ['gemini-flash-lite-latest', 'gemini-flash-latest'],
            timeout: const Duration(seconds: 10),
            attemptsPerModel: 1,
            maxAttempts: 2,
          ),
    );
    caregiverChatViewModel = CaregiverChatViewModel(
      reply: caregiverChat.isAvailable ? caregiverChat.reply : null,
      // "Call Soon": answered on the phone, with Call and Chat buttons.
      people: () => [
        for (final l in caregiverHomeViewModel.linkedElderly)
          (linkId: l.linkId, name: l.elderlyName),
      ],
      contactText: (name) =>
          lookupAppLocalizations(languageViewModel.locale)
              .careChatContact(name),
      facts: caregiverFacts,
      // "Call Soon": carried out when the setting allows it.
      acts: () => userProfileViewModel.profile?.assistantActs ?? true,
      doingText: (kind, name) {
        final l10n = lookupAppLocalizations(languageViewModel.locale);
        return switch (kind) {
          CaregiverActionKind.call => l10n.careDoingCall(name),
          CaregiverActionKind.videoCall => l10n.careDoingVideoCall(name),
          CaregiverActionKind.chat => l10n.careDoingChat(name),
          CaregiverActionKind.report => l10n.careDoingReport(name),
          CaregiverActionKind.details => l10n.careDoingDetails(name),
          CaregiverActionKind.askOk => l10n.careDoingAskOk(name),
        };
      },
      speak: (text) {
        if (userProfileViewModel.profile?.chatbotRepliesAloud ?? true) {
          voiceAssistanceViewModel.speak(text);
        }
      },
      // "Make the text bigger", "tukar ke Bahasa Melayu"...
      settings: _CaregiverSettings(this),
      settingText: _caregiverSettingText,
    );
    healthSuggestionViewModel = HealthSuggestionViewModel(
      storage: localDatabaseService,
      snapshot: _healthSnapshot,
      strings: () => lookupAppLocalizations(languageViewModel.locale),
      languageCode: () => languageViewModel.language.code,
      setGoals: dailyHealthViewModel.setGoals,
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
      isLinked: (linkId) => caregiverLinkViewModel.links.any(
        (l) => l.linkId == linkId && l.isAccepted,
      ),
      loadAnnounced: (userId) => {
        ...?localDatabaseService
            .getValue('check_requests_announced_$userId')
            ?.split('\n')
            .where((k) => k.isNotEmpty),
      },
      saveAnnounced: (userId, keys) => localDatabaseService.setValue(
        'check_requests_announced_$userId',
        keys.join('\n'),
      ),
      linksReady: () => caregiverLinkViewModel.linksLoaded,
    );
    // Questions are checked again when the links load or change.
    caregiverLinkViewModel.addListener(checkRequestViewModel.linksChanged);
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

  /// Friends between elderly users: chat and calls, no alerts.
  late final FriendViewModel friendViewModel;
  late final CaregiverHomeViewModel caregiverHomeViewModel;
  late final CaregiverChatViewModel caregiverChatViewModel;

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

  /// What the AI Assistant says about a setting change, in the app's
  /// language (after the change, so a new language is used at once).
  String _caregiverSettingText(SettingChange change, SettingReply reply) {
    final l10n = lookupAppLocalizations(languageViewModel.locale);
    final person = change.linkId == null
        ? ''
        : caregiverHomeViewModel.linkedElderly
                  .where((l) => l.linkId == change.linkId)
                  .firstOrNull
                  ?.elderlyName ??
              '';
    final name = switch (change.setting) {
      CaregiverSetting.language => l10n.languageSetting,
      CaregiverSetting.speechRate => l10n.careSetSpeechRate,
      CaregiverSetting.textSize => l10n.careSetTextSize,
      CaregiverSetting.highContrast => l10n.highContrastSwitch,
      CaregiverSetting.readAloud => l10n.careAssistantAloudSwitch,
      CaregiverSetting.assistantActs => l10n.careAssistantActsSwitch,
      CaregiverSetting.wakeWord => l10n.wakeWordSwitch,
      CaregiverSetting.emergencyAlerts => l10n.careSetEmergencyAlerts(person),
      CaregiverSetting.safeZoneAlerts => l10n.careSetSafeZoneAlerts(person),
    };
    final value = switch (change.value) {
      'on' => l10n.careValueOn,
      'off' => l10n.careValueOff,
      'en' => l10n.languageEnglish,
      'ms' => l10n.languageMalay,
      'slow' => l10n.speechRateSlow,
      'normal' => l10n.speechRateNormal,
      'fast' => l10n.speechRateFast,
      'standard' => l10n.textSizeStandard,
      'large' => l10n.textSizeLarge,
      'extraLarge' => l10n.textSizeExtraLarge,
      final other => other,
    };
    return switch (reply) {
      SettingReply.done => l10n.careSettingDone(name, value),
      SettingReply.failed => l10n.careSettingFailed(name),
      SettingReply.confirmOff => l10n.careSettingConfirmOff(name, person),
    };
  }

  /// What the caregiver can already see in the app about the people
  /// [linkIds], for the AI Assistant to answer "how is Soon today?": the
  /// shared well-being summary (only when they share it), alerts, the last
  /// "Are you OK?" answer and whether they are out. Never chat messages,
  /// exact locations, phone numbers or emails. In English (for Gemini).
  String caregiverFacts(List<String> linkIds) {
    final now = DateTime.now();
    final today = dayOf(now);
    final home = caregiverHomeViewModel;
    String time(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
    String when(DateTime t) => dayOf(t) == today
        ? 'today ${time(t)}'
        : dayOf(t) == today.subtract(const Duration(days: 1))
        ? 'yesterday ${time(t)}'
        : '${t.day}/${t.month} ${time(t)}';
    String ago(Duration d) => d.inMinutes < 60
        ? '${d.inMinutes} min ago'
        : d.inHours < 48
        ? '${d.inHours} h ago'
        : '${d.inDays} days ago';
    String hours(int minutes) => '${minutes ~/ 60} h ${minutes % 60} min';
    String alertName(AlertDelivery a) => switch (a.eventType) {
      SafetyEventType.manualEmergency => 'SOS emergency',
      SafetyEventType.fallEmergency => 'possible fall',
      SafetyEventType.safeZoneExit => 'left their Safe Zone',
      SafetyEventType.missedMedication => 'missed medicine',
      SafetyEventType.highHeartRate =>
        'very high heart rate on the watch (${a.detail ?? ''})',
      SafetyEventType.lowBloodOxygen =>
        'low blood oxygen on the watch (${a.detail ?? ''})',
      _ => a.eventType.name,
    };

    final lines = <String>[];
    for (final link in home.linkedElderly) {
      if (!linkIds.contains(link.linkId)) continue;
      lines.add(
        '${link.elderlyName} (the caregiver is their '
        '${link.relationshipType}):',
      );
      // The well-being summary, only when they share it.
      final summary = home.wellbeingOf(link);
      if (!link.wellbeingSharingEnabled) {
        lines.add('- Has NOT shared their well-being report with you.');
      } else if (summary == null) {
        lines.add('- Well-being report: shared, but nothing has arrived yet.');
      } else {
        final active = summary.lastActiveAt;
        lines.add(
          '- Last used the app: '
          '${active == null ? 'unknown' : '${ago(now.difference(active))} (${when(active)})'}',
        );
        final day = summary.activity
            .where((a) => dayOf(a.day) == today)
            .firstOrNull;
        if (day != null) {
          lines.add(
            '- Today: ${day.steps == null ? 'steps not recorded' : '${day.steps} steps'}, '
            '${day.sleepMinutes == null ? 'sleep not recorded' : 'slept ${hours(day.sleepMinutes!)}'}, '
            '${day.kcalEaten == null ? 'food not recorded' : '${day.kcalEaten} kcal eaten'}',
          );
        } else {
          lines.add('- Today: no steps, sleep or food recorded yet.');
        }
        final watch = summary.watch;
        if (watch == null) {
          lines.add('- Smart watch: none linked, or no readings shared.');
        } else {
          lines.add(
            '- Smart watch (${watch.source ?? 'linked watch'}, read '
            '${when(watch.syncedAt)}): '
            '${[if (watch.heartRate != null) 'heart rate ${watch.heartRate} bpm${watch.heartRateAt == null ? '' : ' at ${when(watch.heartRateAt!)}'}', if (watch.restingHeartRate != null) 'resting ${watch.restingHeartRate} bpm', if (watch.lowestToday != null && watch.highestToday != null) 'today ${watch.lowestToday}-${watch.highestToday} bpm', if (watch.oxygen != null) 'blood oxygen ${watch.oxygen}%', if (watch.sleepMinutes != null) 'slept ${hours(watch.sleepMinutes!)} last night'].join(', ')}. '
            'Usual adult resting heart rate is about 60-100 bpm; '
            'blood oxygen is usually 95-100%.',
          );
        }
        final moods = [
          for (final m in summary.moods)
            if (dayOf(m.at) == today) m,
        ];
        lines.add(
          moods.isEmpty
              ? '- Mood check-ins today: none'
              : '- Mood check-ins today: '
                    '${[for (final m in moods) '${m.emotion.name} at ${time(m.at)}'].join(', ')}',
        );
        final reminders = [
          for (final r in summary.reminders)
            if (dayOf(r.scheduledAt) == today) r,
        ];
        if (reminders.isNotEmpty) {
          int count(ReminderOutcome o) =>
              reminders.where((r) => r.outcome == o).length;
          final missed = [
            for (final r in reminders)
              if (r.outcome == ReminderOutcome.missed)
                '${r.title}${r.isMedication ? ' (medicine)' : ''}',
          ];
          lines.add(
            '- Reminders today: ${count(ReminderOutcome.done)} done, '
            '${count(ReminderOutcome.snoozed)} snoozed, '
            '${missed.length} missed'
            '${missed.isEmpty ? '' : ': ${missed.join(', ')}'}',
          );
        }
      }
      // Alerts.
      final alerts = [
        for (final a in home.alerts)
          if (a.caregiverLinkId == link.linkId) a,
      ];
      final open = [
        for (final a in alerts)
          if (!a.isAcknowledged && a.eventResolvedAt == null) a,
      ];
      lines.add(
        open.isEmpty
            ? '- Open alerts: none'
            : '- OPEN ALERTS (need attention): '
                  '${[for (final a in open) '${alertName(a)} ${when(a.triggeredAt)}'].join('; ')}',
      );
      final recent = [
        for (final a in alerts)
          if (now.difference(a.triggeredAt) < const Duration(days: 2) &&
              !open.contains(a))
            a,
      ];
      if (recent.isNotEmpty) {
        lines.add(
          '- Recent alerts (handled): '
          '${[for (final a in recent.take(5)) '${alertName(a)} ${when(a.triggeredAt)}'].join('; ')}',
        );
      }
      // "Are you OK?"
      final asked = checkRequestViewModel.requestFor(link.linkId);
      lines.add(switch (asked) {
        null => '- "Are you OK?": not asked recently',
        CheckRequest(answer: final a?, answeredAt: final at?) =>
          '- "Are you OK?": answered '
              '${a == CheckAnswer.ok ? 'I am OK' : 'I NEED HELP'} (${when(at)})',
        CheckRequest(:final requestedAt) =>
          '- "Are you OK?": asked ${when(requestedAt)}, no answer yet',
      });
      // Out (what they said, never where).
      final out = home.outingOf(link.elderlyUserId);
      lines.add(
        out?.outing == null
            ? '- Out now: not that they said'
            : '- Out now: ${out!.outing!.name}'
                  '${out.outingUntil == null ? '' : ', back by about ${time(out.outingUntil!)}'}',
      );
      lines.add('');
    }
    return lines.join('\n').trim();
  }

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
    // Age from the account; height and sex from "My health details";
    // how much they move from their steps.
    final profile = userProfileViewModel.profile;
    final age = authViewModel.currentUser?.age ?? 0;
    final averageSteps = pastSteps.isEmpty
        ? null
        : pastSteps.reduce((a, b) => a + b) ~/ pastSteps.length;
    return HealthSnapshot(
      sleepGoalMinutes: daily.sleepGoalMinutes,
      kcalGoal: daily.kcalGoal,
      age: age > 0 ? age : null,
      heightCm: profile?.heightCm,
      sex: profile?.sex,
      mobility: Mobility.fromSteps(averageSteps),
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

  /// "How is my health?" for the assistant: today's steps, last night's
  /// sleep, the watch heart rate and the latest of each reading.
  String _spokenHealthSummary(AppLocalizations l10n) {
    final daily = dailyHealthViewModel;
    final when = DateFormat.MMMd(l10n.localeName).add_jm();
    final time = DateFormat.jm(l10n.localeName);
    final lines = <String>[
      if (daily.stepsToday > 0) l10n.healthSummarySteps('${daily.stepsToday}'),
      if (daily.lastSleep case final sleep?)
        l10n.healthSummarySleep(
          '${sleep.length.inHours}',
          '${sleep.length.inMinutes % 60}',
        ),
      if (daily.watch?.latestHeartRate case final heart?)
        l10n.healthSummaryWatch(
          '${heart.value.round()}',
          time.format(heart.at),
        ),
      for (final type in HealthType.values)
        if (healthViewModel.latest(type) case final r?)
          l10n.healthSummaryReading(
            VoiceCommandViewModel.readingLabel(l10n, type),
            VoiceCommandViewModel.readingValue(type, r.value, r.value2),
            when.format(r.measuredAt),
          ),
    ];
    return lines.isEmpty ? l10n.healthSummaryNothing : lines.join(' ');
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

  /// The on-device database (demo data writes to it directly).
  late final LocalDatabaseService _localDb;

  /// Which numbers are PulseChat accounts; `null` in on-device mode.
  late final PhoneDirectoryRepository? _phoneDirectory;
  late final ReminderRepository _reminderRepository;
  late final SafeZoneRepository _safeZoneRepository;
  late final LocationService _locationService;
  late final SafetyEventRepository _safetyEventRepository;
  late final CloudSyncService? _cloudSyncService;
  late final BackgroundMonitoringService _backgroundMonitoringService;
  String? _attachedUserId;
  AppLanguage? _syncedLanguage;

  @override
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
      share: (text) => ShareService().shareText(text),
      // Never their own number.
      ownPhone: authViewModel.currentUser?.phoneNumber ?? '',
    );
  }

  @override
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

  @override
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

  /// Choosing a safe place on the map or by its address.
  @override
  LocationPickerViewModel createLocationPickerViewModel(FoundPlace? initial) =>
      LocationPickerViewModel(
        places: _placeSearch,
        locationService: _locationService,
        initial: initial,
      );

  @override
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
    friendViewModel.attachUser(
      elderlyUserId,
      name: user?.name ?? '',
      phone: user?.phoneNumber ?? '',
    );
    caregiverChatViewModel.attachUser(
      user != null && !user.isElderly ? user.userId : null,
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

/// The settings the caregiver's AI Assistant may change, through the same
/// view models as the Settings page.
class _CaregiverSettings implements CaregiverSettingsAccess {
  _CaregiverSettings(this._app);

  final AppDependencies _app;

  CaregiverLink? _link(String? linkId) => _app
      .caregiverHomeViewModel
      .linkedElderly
      .where((l) => l.linkId == linkId)
      .firstOrNull;

  static String _onOff(bool on) => on ? 'on' : 'off';

  @override
  String? current(CaregiverSetting setting, String? linkId) {
    final profile = _app.userProfileViewModel.profile;
    return switch (setting) {
      CaregiverSetting.language => _app.languageViewModel.language.code,
      CaregiverSetting.speechRate =>
        _app.voiceAssistanceViewModel.speechRate.name,
      CaregiverSetting.textSize =>
        (profile?.textSize ?? TextSizePreference.standard).name,
      CaregiverSetting.highContrast => _onOff(profile?.highContrast ?? false),
      CaregiverSetting.readAloud => _onOff(
        profile?.chatbotRepliesAloud ?? true,
      ),
      CaregiverSetting.assistantActs => _onOff(profile?.assistantActs ?? true),
      CaregiverSetting.wakeWord => _onOff(_app.wakeWordViewModel.isEnabled),
      CaregiverSetting.emergencyAlerts => switch (_link(linkId)) {
        final link? => _onOff(link.emergencyAlertEnabled),
        null => null,
      },
      CaregiverSetting.safeZoneAlerts => switch (_link(linkId)) {
        final link? => _onOff(link.safeZoneAlertEnabled),
        null => null,
      },
    };
  }

  @override
  Future<bool> apply(SettingChange change) async {
    final on = change.value == 'on';
    final profile = _app.userProfileViewModel;
    switch (change.setting) {
      case CaregiverSetting.language:
        final language = AppLanguage.fromCode(change.value);
        if (language == null) return false;
        await _app.languageViewModel.selectLanguage(language);
      case CaregiverSetting.speechRate:
        final rate = SpeechRate.values.asNameMap()[change.value];
        if (rate == null) return false;
        await _app.voiceAssistanceViewModel.setSpeechRate(rate);
      case CaregiverSetting.textSize:
        final size = TextSizePreference.values.asNameMap()[change.value];
        if (size == null) return false;
        await profile.setTextSize(size);
      case CaregiverSetting.highContrast:
        await profile.setHighContrast(on);
      case CaregiverSetting.readAloud:
        await profile.setChatbotRepliesAloud(on);
      case CaregiverSetting.assistantActs:
        await profile.setAssistantActs(on);
      case CaregiverSetting.wakeWord:
        return _app.wakeWordViewModel.setEnabled(on);
      case CaregiverSetting.emergencyAlerts:
      case CaregiverSetting.safeZoneAlerts:
        final link = _link(change.linkId);
        if (link == null) return false;
        await _app.caregiverHomeViewModel.setAlertPreferences(
          link,
          emergencyAlerts: change.setting == CaregiverSetting.emergencyAlerts
              ? on
              : null,
          safeZoneAlerts: change.setting == CaregiverSetting.safeZoneAlerts
              ? on
              : null,
        );
    }
    return true;
  }
}
