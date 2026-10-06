# Smart-Communication-Application

Smart Communication Application for Elderly Users — TAR UMT Final Year Project
(Bachelor of Software Engineering). Flutter app for Android 10+.

| Subsystem | Owner | Modules |
|---|---|---|
| Voice-Assisted Communication & Safety Support | Siah Soon Kang | Emergency & Fall Response, Safe-Zone Monitoring, Smart Reminders, Contact Management, Voice Assistance (TTS) |
| AI-Based Speech & Intent Recognition | Heng Siang Lun | Speech-to-Text, Intent Recognition & Command Routing, Chatbot, Scam Detection, User Profile |

## Status

- [x] Increment 1 — app foundation (language selection EN/BM, sign-in, role-based
      navigation, initial safety setup) and Contact Management
- [x] Increment 2 — Smart Reminder Notification (local notifications with Taken /
      Snooze, due-now and next reminder) and Voice Assistance (device TTS, EN/BM,
      priority queue, stop / replay, speech rate, automatic reading)
- [ ] Increment 3 — Safe-Zone and Location Monitoring
- [ ] Increment 4 — Emergency and Fall Response
- [ ] Increment 5 — AI subsystem integration
- [ ] Firebase (Auth, Firestore, FCM, Cloud Functions) — data is stored on the
      device until the Firebase project is created

## Architecture (MVVM)

Layer-first structure. Each layer only talks to the layer directly below it:

```
View  →  ViewModel  →  Repository  →  Service  →  External service
```

```
lib/
  main.dart                       # app entry, providers, AppGate (first-screen routing)
  app_dependencies.dart           # wires externals → services → repositories → ViewModels
  app_theme.dart                  # elderly-friendly theme (large text and touch targets)
  l10n/                           # app_en.arb / app_ms.arb (English, Bahasa Melayu)

  External_services/              # thin gateways to SDKs / device APIs
    Local Storage/ls.dart         #   SharedPreferences
    Local Notifications/ln.dart   #   flutter_local_notifications + time zones
    Text To Speech/tts.dart       #   flutter_tts (device engine, offline)
    Phone Dialler/pd.dart         #   url_launcher tel: intent

  Data_layer/
    service/                      # data access built on the external services
      Local Database Service/     #   collection read/write/watch (Firestore-shaped)
      Local Auth Service/         #   device-only sign-in (salted SHA-256)
      Dialler Service/
      Notification Service/       #   schedule / cancel / tap handling
      Voice Assistance Service/   #   speech priority queue, replay, fallback
    repository/                   # models + business rules
      User Repository/            #   UserAccount, UserRepository
      Contact Repository/         #   TrustedContact, ContactRepository, ContactMatcher, PhoneNumber
      Settings Repository/        #   AppLanguage, SettingsRepository
      Reminder Repository/        #   Reminder, ReminderOccurrence, ReminderSchedule
      Profile Repository/         #   voice preferences (speech rate, automatic reading)

  UI_layer/
    viewmodel/                    # ChangeNotifier state and logic (provider)
      Authentication Login ViewModel/
      Language ViewModel/
      Contact Management ViewModel/
      Smart Reminder ViewModel/
      Voice Assistance ViewModel/
      form_validators.dart
    view/                         # widgets only, no business rules
      Language Selection View/
      Authentication Login View/
      Contact Management View/    #   list, add/edit form, safety setup, widgets/
      Home View/                  #   elderly + caregiver home, SOS button, widgets/
      Smart Reminder View/        #   list, form, alert, widgets/
      Voice Assistance View/      #   speaking bar, voice settings
      Settings View/
      Shared Widgets/
```

Views read ViewModels with `context.watch` / `context.read`. Adding Firebase
means adding `External_services/Firebase…` gateways and Firestore / Firebase
Auth services, then passing them to the repositories in
`app_dependencies.dart` — ViewModels and Views stay unchanged.

## No cloud APIs needed yet

Everything runs on the device: accounts and records in local storage, reminders
as Android local notifications, speech from the phone's own Text-to-Speech
engine. If an emulator has no offline voice installed, the app shows
"Voice Assistance is currently unavailable" and keeps the text on screen
(install a voice under Settings → System → Languages → Text-to-speech).

## Run

Requirements: Flutter (stable), Android Studio with an Android 10+ device or emulator.

```bash
flutter pub get
flutter run
```

Tests and static analysis:

```bash
flutter test
flutter analyze
```

UI text lives in `lib/l10n/*.arb`; `flutter run`/`flutter gen-l10n` regenerates
`app_localizations*.dart`.
