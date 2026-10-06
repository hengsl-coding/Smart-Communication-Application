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

Feature-first folders; each feature has its own Model, ViewModel and View layer.

```
lib/
  main.dart                 # creates repositories (dependency injection)
  app.dart                  # providers, MaterialApp, AppGate (first-screen routing)
  core/                     # theme, local storage, validators, shared services
  l10n/                     # app_en.arb / app_ms.arb (English, Bahasa Melayu)
  features/
    <feature>/
      data/                 # Model: entities + repository interface + implementation
      viewmodel/            # ViewModel: ChangeNotifier state and logic (provider)
      view/                 # View: widgets only, no business rules
```

Views read ViewModels with `context.watch` / `context.read`. ViewModels depend
only on repository **interfaces** (e.g. `ContactRepository`), so the local
implementations can be replaced by Firestore implementations later without
changing ViewModels or Views.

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
