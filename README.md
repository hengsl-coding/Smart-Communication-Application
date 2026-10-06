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
- [ ] Increment 2 — Smart Reminder Notification and Voice Assistance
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
    Phone Dialler/pd.dart         #   url_launcher tel: intent

  Data_layer/
    service/                      # data access built on the external services
      Local Database Service/     #   collection read/write/watch (Firestore-shaped)
      Local Auth Service/         #   device-only sign-in (salted SHA-256)
      Dialler Service/
    repository/                   # models + business rules
      User Repository/            #   UserAccount, UserRepository
      Contact Repository/         #   TrustedContact, ContactRepository, ContactMatcher, PhoneNumber
      Settings Repository/        #   AppLanguage, SettingsRepository

  UI_layer/
    viewmodel/                    # ChangeNotifier state and logic (provider)
      Authentication Login ViewModel/
      Language ViewModel/
      Contact Management ViewModel/
      form_validators.dart
    view/                         # widgets only, no business rules
      Language Selection View/
      Authentication Login View/
      Contact Management View/    #   list, add/edit form, safety setup, widgets/
      Home View/                  #   elderly + caregiver home, SOS button, widgets/
      Settings View/
      Shared Widgets/
```

Views read ViewModels with `context.watch` / `context.read`. Adding Firebase
means adding `External_services/Firebase…` gateways and Firestore / Firebase
Auth services, then passing them to the repositories in
`app_dependencies.dart` — ViewModels and Views stay unchanged.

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
