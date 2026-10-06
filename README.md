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
- [x] Increment 3 — Safe-Zone and Location Monitoring (centre from the phone's
      GPS, 3 consecutive valid outside readings confirm an exit, SafetyEvent,
      spoken warning and notification; monitoring runs while the app is open)
- [x] Increment 4 — Emergency and Fall Response (2-second SOS hold, possible-fall
      detection from accelerometer + gyroscope, 15-second "I am OK" countdown,
      audible alarm, emergency contacts with primary first, location attempt that
      never blocks, SafetyEvent record, spoken status, one-tap call)
- [x] Increment 5 — AI subsystem integration: all 15 agreed action codes
      (Table 3.1.6.1) validated, executed and reported back; persistent
      "Voice command" button; clarification instead of guessing; confirmed
      voice emergencies. A simulated AI subsystem stands in until Heng Siang
      Lun's speech and intent recognition is connected — see
      [docs/AI_INTEGRATION.md](docs/AI_INTEGRATION.md)
- [x] Firebase code: Authentication, Cloud Firestore sync, caregiver linking
      (Pending / Accepted / Rejected / Revoked), safety-alert deliveries with
      explicit caregiver acknowledgement, FCM device registration, security
      rules (tested on the Firestore emulator) and the `submitSafetyAlert`
      Cloud Function
- [x] Connected to Firebase project `smart-communication-fyp` (rules and index
      deployed). Push to a closed caregiver app still needs the Cloud Function
      (Blaze plan)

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
    Location Services/gl.dart     #   geolocator (device GPS, no map API)
    Phone Dialler/pd.dart         #   url_launcher tel: intent
    Motion Sensors/ms.dart        #   sensors_plus accelerometer + gyroscope
    AI Subsystem/ai_subsystem.dart #  AI subsystem gateway + simulator (JSON contract)

  Data_layer/
    service/                      # data access built on the external services
      Local Database Service/     #   collection read/write/watch (Firestore-shaped)
      Local Auth Service/         #   device-only sign-in (salted SHA-256)
      Dialler Service/
      Notification Service/       #   schedule / cancel / tap handling
      Voice Assistance Service/   #   speech priority queue, replay, fallback
      Location Service/           #   permission, current reading, 15 s readings
      Motion Sensor Service/      #   sensor readings for fall detection
      Alarm Service/              #   alarm-tone notification on / off
      AI Integration Service/     #   action requests in, results out
    repository/                   # models + business rules
      User Repository/            #   UserAccount, UserRepository
      Contact Repository/         #   TrustedContact, ContactRepository, ContactMatcher, PhoneNumber
      Settings Repository/        #   AppLanguage, SettingsRepository
      Reminder Repository/        #   Reminder, ReminderOccurrence, ReminderSchedule
      Profile Repository/         #   voice preferences (speech rate, automatic reading)
      Safe Zone Repository/       #   SafeZone, SafeZoneMonitor (exit detection)
      Safety Event Repository/    #   SafetyEvent (emergencies and Safe-Zone exits)
      Emergency Repository/       #   FallDetector (impact → rotation → stillness)
      Command Repository/         #   ActionCode, ActionRequest, ActionResult, ActionValidator

  UI_layer/
    viewmodel/                    # ChangeNotifier state and logic (provider)
      Authentication Login ViewModel/
      Language ViewModel/
      Contact Management ViewModel/
      Smart Reminder ViewModel/
      Voice Assistance ViewModel/
      Safe Zone ViewModel/
      Emergency ViewModel/
      Voice Command ViewModel/    #   command execution for the global voice assistant
      form_validators.dart
    view/                         # widgets only, no business rules
      Language Selection View/
      Authentication Login View/
      Contact Management View/    #   list, add/edit form, safety setup, widgets/
      Home View/                  #   elderly + caregiver home, SOS button, widgets/
      Smart Reminder View/        #   list, form, alert, widgets/
      Voice Assistance View/      #   speaking bar, voice settings
      Safe Zone View/             #   status, setup form, optional setup step
      Emergency View/             #   fall countdown, emergency status, fall detection settings
      Voice Command View/         #   voice assistant screen, persistent microphone bar
      Settings View/
      Shared Widgets/
```

Views read ViewModels with `context.watch` / `context.read`. Adding Firebase
means adding `External_services/Firebase…` gateways and Firestore / Firebase
Auth services, then passing them to the repositories in
`app_dependencies.dart` — ViewModels and Views stay unchanged.

## On-device mode and cloud mode

Records are always kept on the phone, so reminders, fall detection, the Safe
Zone and emergencies work without internet. Without a Firebase project the app
runs fully on the device (accounts included). With Firebase connected:

- accounts use Firebase Authentication;
- the signed-in user's contacts, reminders, Safe Zone and voice settings are
  mirrored to Cloud Firestore and restored on a new phone;
- an elderly user can link a trusted contact to a caregiver account; the
  caregiver accepts in their app and then receives emergency and Safe-Zone
  alerts, and their acknowledgement is announced to the elderly user.

Speech comes from the phone's own Text-to-Speech engine. If an emulator has no offline voice installed, the app shows
"Voice Assistance is currently unavailable" and keeps the text on screen
(install a voice under Settings → System → Languages → Text-to-speech).

## Firebase setup

One-time steps in the [Firebase console](https://console.firebase.google.com):

1. **Add project** (Google Analytics is not needed).
2. **Build → Authentication → Get started → Email/Password → Enable.**
3. **Build → Firestore Database → Create database**, location
   **asia-southeast1 (Singapore)**, production mode.

Then in a terminal in this folder:

```bash
firebase login
flutterfire configure --project=<project-id> --platforms=android --android-package-name=my.edu.tarumt.smart_communication_app
firebase use <project-id>
firebase deploy --only firestore
```

`flutterfire configure` replaces the placeholder `lib/firebase_options.dart`;
the next build runs in cloud mode. `firebase deploy --only firestore` installs
the security rules and the collection-group index for caregiver alerts.

**Push notifications to a closed caregiver app** need the `submitSafetyAlert`
Cloud Function, which requires the Blaze (pay-as-you-go) plan:

```bash
cd functions && npm install && firebase deploy --only functions
```

Without it, deliveries stay *Pending* and caregivers still see alerts live
while their app is open.

**Trying the cloud features without the live project:** see
[docs/EMULATOR_DEMO.md](docs/EMULATOR_DEMO.md) (local Firebase emulators, two demo
accounts).

**Test evidence for the report:** [docs/TEST_TRACEABILITY.md](docs/TEST_TRACEABILITY.md) maps
every functional requirement to its automated tests and emulator checks.

**Security-rule tests** (Firestore emulator, no project needed; uses Android
Studio's Java):

```bash
cd firestore-tests && npm install && JAVA_HOME="/c/Program Files/Android/Android Studio/jbr" npm test
```

Firestore layout follows Chapter 4, Table 4.2.5.1, except that reminder
occurrences are stored at `users/{uid}/reminder_occurrences` (flat, for
simpler sync) and voice preferences at `users/{uid}/voice_profile` so they never
overwrite the AI subsystem's `user_profiles`.

## Known prototype limitations

- **Background monitoring stops when the app is closed.** While fall detection
  or Safe-Zone monitoring is on, a foreground service with an ongoing "Safety
  monitoring is on" notification (types *health* and, for the Safe Zone,
  *location*) keeps both working when the user switches to other apps
  (Chapter 3 §3.1.1, §3.1.2). A possible fall then shows an urgent
  notification and the prompt is spoken; tapping it opens the countdown, and
  the alarm still sounds when the countdown runs out. Verified on the
  Android 16 emulator with the launcher in front. The checks run in the app
  itself, so swiping the app away from the recent-apps list stops the service
  (`stopWithTask`). Fall detection is off until the user turns it on under
  Home → Fall detection. (geolocator's own foreground mode delivers no
  locations on Android 15/16 —
  [flutter-geolocator #1739](https://github.com/baseflow/flutter-geolocator/issues/1739) —
  hence the separate service.)
- **Fall thresholds are starting values** (impact 24.5 m/s² ≈ 2.5 g, rotation
  3 rad/s within 1 s, then 2 s of reduced movement). They are meant to be
  calibrated with the controlled trials of Chapter 3 §3.1.1; the Fall detection
  screen shows live and highest motion levels, and **Fall detection → Calibration
  trials** records each trial (set, activity, placement, peaks, detected or
  not), scores each set against the 90% / 10% targets and copies all trials as
  CSV for the testing chapter. The values live in `FallDetectionConfig`.
- **Speech recognition belongs to the AI subsystem.** Until it is connected,
  the voice assistant takes typed phrases (or example chips) and a keyword
  simulator produces the same JSON requests the AI subsystem will send.
- **Caregiver alerts** need Firebase and an accepted caregiver link. In
  on-device mode the emergency screen says that no remote alert was sent and
  offers one-tap calls to the emergency contacts instead. Events recorded
  offline are published when the user next opens the app online (no
  duplicates).

## Demo on the emulator

Simulate GPS from a terminal (longitude first):

```bash
adb emu geo fix 101.6869 3.1390
```

Move about 800 m away with `adb emu geo fix 101.6869 3.1462` and keep sending it;
the third valid reading (about 30–45 s) confirms the exit.

Simulate a fall (turn on Home → Fall detection first): rotation and a hard
impact, then the phone lying still.

```bash
adb emu sensor set gyroscope 4:2:0 && adb emu sensor set acceleration 20:25:5 && adb emu sensor set gyroscope 0:0:0 && adb emu sensor set acceleration 0:9.8:0
```

After about two seconds the possible-fall countdown opens.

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
