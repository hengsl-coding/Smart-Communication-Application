# Smart-Communication-Application

Smart Communication Application for Elderly Users — TAR UMT Final Year Project
(Bachelor of Software Engineering). Flutter app for Android 10+.

| Subsystem | Owner | Modules |
|---|---|---|
| Voice-Assisted Communication & Safety Support | Siah Soon Kang | Emergency & Fall Response, Safe-Zone Monitoring, Smart Reminders, Contact Management, Voice Assistance (TTS) |
| AI-Based Speech & Intent Recognition | Heng Siang Lun | Speech-to-Text, Intent Recognition & Command Routing, Chatbot, Scam Detection, User Profile |

## Status

All modules of both subsystems are implemented. Requirement-by-requirement
test evidence: [docs/TEST_TRACEABILITY.md](docs/TEST_TRACEABILITY.md).

**Siah Soon Kang — Voice-Assisted Communication & Safety Support**

- [x] Increment 1 — app foundation (language selection EN/BM, sign-in with
      forgot / change password, role-based navigation, initial safety setup)
      and Contact Management
- [x] Increment 2 — Smart Reminder Notification (local notifications with Taken /
      Snooze, due-now and next reminder) and Voice Assistance (device TTS, EN/BM,
      priority queue, stop / replay, speech rate, automatic reading)
- [x] Increment 3 — Safe-Zone and Location Monitoring (centre from the phone's
      GPS, 3 consecutive valid outside readings confirm an exit, SafetyEvent,
      spoken warning and notification, also in the background)
- [x] Increment 4 — Emergency and Fall Response (2-second SOS hold, possible-fall
      detection from accelerometer + gyroscope, 15-second "I am OK" countdown,
      audible alarm, emergency contacts with primary first, location attempt that
      never blocks, SafetyEvent record, spoken status, one-tap call,
      shaking the phone hard also brings up the alert)
- [x] Increment 5 — AI subsystem integration: all 15 agreed action codes
      (Table 3.1.6.1) validated, executed and reported back; persistent
      "Voice command" button; clarification instead of guessing; confirmed
      voice emergencies — see [docs/AI_INTEGRATION.md](docs/AI_INTEGRATION.md)
- [x] Firebase: Authentication, Cloud Firestore sync, caregiver linking
      (Pending / Accepted / Rejected / Revoked), safety-alert deliveries with
      explicit caregiver acknowledgement, FCM device registration, security
      rules (tested on the Firestore emulator) and the `submitSafetyAlert`
      Cloud Function (needs the Blaze plan to deploy)

**Heng Siang Lun — AI-Based Speech & Intent Recognition** (built with his
agreement, commits labelled `[Heng]`)

- [x] H1 User Profile Management — Profile & Accessibility screen: preferred
      name, text size, high contrast, chatbot and scam-warning preferences,
      favourite commands, permission status (`user_profiles/{uid}`)
- [x] H2 Intent Recognition and Command Routing — text preprocessing,
      rule-based EN/BM intent recognition with confidence and parameters,
      routing to the safety subsystem or to the AI subsystem's own screens,
      `command_logs` and `integration_logs` (98.8% on 80 prepared commands,
      97.5% on 40 held-out commands)
- [x] H3 Speech-to-Text — "Tap to speak" with the phone's recogniser (EN /
      Malay), retry messages M1–M7
- [x] H4 Well-being Chatbot — emotion detection, six categories, personalised
      replies read aloud, distress safeguards (trusted contact, Befrienders,
      Talian Kasih, 999, SOS), no medical or money advice, `chatbot_records`
- [x] H5 Scam Inbox, Calling and Messaging Detection — message, caller or
      screenshot (on-device ML Kit OCR), risk score and Low / Medium / High with
      reasons, SCAM_WARNING to Voice Assistance, safety actions (explain, tell
      family, block, report to 997), `scam_detection_records` (96.7% on 30
      prepared samples)

**Shared**

- [x] In-app messaging (`ChatMessage`) between an elderly user and linked
      caregivers: dictated messages reviewed before sending, Sent / Read,
      read aloud, real-time scam check of received messages
- [x] Scam check of chats — one chat checked as a whole conversation
      (scam chance %, the kind of scam, the messages behind it, Semak Mule
      look-up of account numbers) and an automatic scam watch that checks
      every new chat message for 1 hour, 1 day, 7 days or always
- [x] Missed medication alert — a medication reminder not marked Taken
      30 minutes after it rang (or after its snooze) alerts linked caregivers
      once; marking it Taken later resolves the alert
- [x] Daily check-in — "I'm OK today" on the home screen; with no check-in
      and no app use by the chosen time (default 10:00) the user is asked
      "Are you OK?", and 30 minutes later caregivers are alerted; the last
      check-in is in the caregiver's well-being summary
- [x] Live location during an SOS or fall — shared every 30 s until the
      emergency is resolved; the caregiver's alert map follows it and "Open
      location" opens where they are now
- [x] SOS escalation — no caregiver acknowledgement after 3 minutes: call
      the next contact (shown and spoken), after 6 minutes: call 999; the
      caregiver's phone notifies again every 3 minutes until acknowledged
- [x] Emergency medical card — blood type, allergies, conditions, medicines
      (filled from medication reminders) and notes; opened from the SOS
      screen, and on the lock screen during an emergency for paramedics
- [x] Scam call warnings — Android call screening warns while the phone
      rings about hidden, overseas, unknown or blocked numbers (calls are
      never blocked); warned calls are listed with a Semak Mule look-up
- [x] SOS by SMS — the SMS app opens with the message and a map link for
      every emergency contact (works with phone signal only)
- [x] Medicine refill reminder — tablets left per medication reminder,
      counted down with each Taken; at 5 days left the user and caregivers
      are told once per refill
- [x] Caregiver "Are you OK?" — asked with one tap; answered with "I'm OK"
      (also today's check-in) or "I need help" (starts an SOS)
- [x] Health readings — blood pressure, blood sugar, heart rate and weight
      with trend lines and warnings outside common ranges; shared in the
      caregiver's well-being summary
- [x] Weekly caregiver report — a one-page PDF of the last 7 days to share
      or print for doctor visits
- [x] Safe Zone watching times — all the time, or chosen hours and days
- [x] Continuous integration — GitHub Actions run analysis, all Flutter
      tests and the Firestore rules tests on every push
- [x] Gemini AI scam checking — chats are checked by Google Gemini
      (`gemini-flash-latest`, then `gemini-flash-lite-latest` when busy) for
      the scam chance, kind, reasons and flagged messages; the on-device
      rules keep an OTP request from ever showing as Low and take over when
      Gemini cannot be reached (no key, offline, busy)
- [x] Privacy (Malaysia's PDPA) — a privacy notice agreed to when
      registering (existing accounts agree once), and "Delete my account and
      data", which removes the account, its cloud records and caregiver
      links after the password is entered
- [x] Phone checks — caregivers are alerted when the phone's battery is
      low (15 %, once until charged) and, if switched on, when the phone has
      not moved for 6 waking hours
- [x] Backup caregivers — alerted only if nobody acknowledges an SOS or
      fall within 3 minutes (or straight away when every caregiver is a
      backup)
- [x] Other safe places — up to five more places (a daughter's home, the
      clinic) that count as inside the Safe Zone; an exit is alerted only
      after leaving them all
- [x] Morning briefing — the first time the app is opened each morning,
      the day's medicines, appointments, tasks and low medicines are read
      aloud; also shown on a home card and in Settings
- [x] "Time to leave" — an appointment can remind the user to leave 15 to
      90 minutes before it
- [x] First-run tour — five large-text steps for a new elderly account,
      each readable aloud; again from Settings
- [x] PulseChat icon (speech bubble, heart and heartbeat line) and release
      signing from `android/key.properties`
- [x] Usability test kit — tasks, SUS questionnaire and results sheet in
      [docs/USABILITY_TEST_KIT.md](docs/USABILITY_TEST_KIT.md)
- [x] Gemini AI Assistant (with Heng Siang Lun's agreement) — free speech
      in English, Malay or a mix is understood by Google Gemini, several
      tasks in one sentence ("call my daughter and remind me my pill at 8")
      each wait for Yes, and chat replies come from Gemini behind the
      chatbot's safeguards; the on-device rules answer an SOS at once and
      take over offline or when Gemini is busy (see
      [docs/AI_INTEGRATION.md](docs/AI_INTEGRATION.md))
- [x] Health tab (bottom bar) — steps from the phone's own step counter
      with a daily goal and the last 7 days; sleep and food with calories
      (quick choices for common Malaysian foods), entered by hand; Google
      Health Connect brings in steps, sleep, meals and calories burned from
      Google Fit, Samsung Health or a watch (read only); the blood pressure,
      sugar, heart rate and weight readings moved here; with well-being
      sharing on, caregivers see today's steps and last night's sleep
- [x] Feedback form — what it is about, a 1–5 face rating and what to
      improve, sent to the write-only `feedback` collection that the team
      reads in the Firebase console; from Settings, or from the AI chat:
      a complaint about the app or the assistant ("your app sucks at AI
      chat", "aplikasi ni teruk") gets an apology and "tell us what went
      wrong?", and Yes opens the form filled in (never for distress)
- [x] Modern, elderly-friendly UI design (see [UI design](#ui-design))
- [x] Reminder countdown — a notification counting down to the next
      reminder from 15 minutes before, also when the app is closed
- [x] Profile photos — choose from the phone's photos or take one; shown to
      linked people only
- [x] Message notifications for both the elderly user and the caregiver;
      tapping one opens that conversation
- [x] Chat with photos (gallery or camera) and files such as a PDF, up to
      500 KB each, stored inside the message (no Firebase Storage needed)
- [x] "Choose from phone contacts" on the contact form: Android's own
      contact picker fills one person's name and number, with no contacts
      permission (the enhancement named in Chapter 2, Table 2.2.5.1)
- [x] Full emulator walkthrough of every module, with the bugs it found
      fixed (see [docs/TEST_TRACEABILITY.md](docs/TEST_TRACEABILITY.md#emulator-walkthrough))

## UI design

The screens follow the team's Figma prototype ("Demo version"), adapted
for accessibility:

- **Theme** (`lib/UI_layer/view/Shared Widgets/app_theme.dart`): navy headers (`#1A2B4A`), teal
  actions, light `#F5F7FA` background, rounded cards and 2 px field
  borders. Fonts: Nunito for text and DM Sans for headings
  (`assets/fonts/`, SIL Open Font License). Teal and orange are darkened
  where white text sits on them so every pair passes WCAG AA.
- **Elderly home**: bottom navigation (Chats, Contacts, Reminders,
  Profile). The Chats tab has a navy header with the greeting and the SOS
  button, the next reminder, "Call" for the primary contact, the Safe Zone
  status, Fall detection and Scam check, and the chat list. A "Tap to
  speak" pill sits on every tab, with the orange Well-being Chat button
  beside it on Chats.
- **Language and sign-in**: navy header with the teal microphone logo and
  a rounded sheet; the language is chosen with radio cards and Continue.
- **Contacts and Reminders**: soft badges, Call and Edit side by side,
  tinted Read aloud / Edit / Delete buttons, full-width Add buttons and
  "Try saying" cards that run the phrase in the voice assistant.
- **Safe Zone**: status banner, a map-style picture of the last position
  drawn on the phone from distance and bearing (no map service), and a
  details grid.
- **Scam warning**: risk banner with a score bar, the checked message,
  reasons and coloured safety actions.
- **Well-being chat**: orange header ("AI companion, not a voice command")
  so it is not mistaken for voice commands.
- **Caregiver**: navy greeting header, "Link an elderly user" request form,
  waiting-for-approval, linked-person and alert cards; an alert opens a full
  Safety alert page with Acknowledge.
- **Notifications** instead of an in-app status pill: Safe-Zone exits,
  caregiver alerts and new messages are normal notifications, also while
  the app is open (except for the chat already on screen), and the next
  reminder gets a silent ongoing countdown notification from 15 minutes
  before (`android/.../LiveUpdates.kt`, posted by an exact alarm, so it
  also appears when the app is closed).
- **Profile photos** (`Settings View/profile_photo_button.dart`): tap the
  photo on the Profile card to choose from photos, take a photo (front
  camera) or remove it. Stored as a small JPEG (256 px, about 20 KB) on the
  phone and in `profile_photos/{uid}`, readable only by people linked by
  an accepted link; no Firebase Storage needed. Shown on the home greeting,
  chat list and chat header, the caregiver's linked card and alert page.
- **Voice-unavailable notice**: a small white card ("Voice is not
  available · Everything is still shown on screen") instead of a full-width
  panel; TalkBack reads the full explanation.
- **Emergency screens** stay red: countdown ring on the possible-fall
  screen, "What has happened" card on the emergency status screen.
- **Kept from the requirements instead of the prototype**: the 15-second
  fall countdown (FR1.6), hold-to-activate SOS (FR1.2), email sign-in, and
  Fall detection and Scam check on the home screen.
- **High-contrast mode** (Profile & Accessibility) switches to strong
  colours with visible outlines.

Shared building blocks live in `lib/UI_layer/view/Shared Widgets/`
(`feature_widgets.dart` with `InitialAvatar`, which shows a person's photo
when there is one, `brand_header.dart`, `voice_tip_card.dart`). The
accessibility test checks 19 screen states at 100 %, 150 % and 200 % text
for overflow, 48 dp tap targets, TalkBack labels and WCAG contrast, and
that home cards are separate TalkBack items.

## Architecture (MVVM)

Layer-first structure. Each layer only talks to the layer directly below it:

```
View  →  ViewModel  →  Repository  →  Service  →  External service
```

```
lib/
  main.dart                       # app entry, providers, AppGate (first-screen routing)
  app_dependencies.dart           # wires externals → services → repositories → ViewModels
  demo_data.dart                  #   (part of app_dependencies) demo accounts' sample data
  firebase_options.dart           # generated by flutterfire configure
  l10n/                           # app_en.arb / app_ms.arb (English, Bahasa Melayu)

  External_services/              # thin gateways to SDKs / device APIs
    Firebase/                     #   Firebase Auth, Firestore, Messaging (+ local emulators)
    Local Storage/ls.dart         #   SharedPreferences
    Local Notifications/ln.dart   #   flutter_local_notifications + time zones
    Text To Speech/tts.dart       #   flutter_tts (device engine, offline)
    Speech Recognition/stt.dart   #   speech_to_text (device recogniser)
    Location Services/gl.dart     #   geolocator (device GPS, no map API)
    Motion Sensors/ms.dart        #   sensors_plus accelerometer + gyroscope
    Foreground Service/fs.dart    #   background monitoring service
    Permissions/permissions.dart  #   permission_handler
    Phone Dialler/pd.dart         #   url_launcher tel: intent
    Image Picker/ip.dart          #   image_picker (screenshots)
    Text Recognition/tr.dart      #   google_mlkit_text_recognition (on-device OCR)

  Data_layer/
    service/                      # data access built on the external services
      Local Database Service/     #   collection read/write/watch (Firestore-shaped)
      Auth Service/               #   AuthService interface
      Local Auth Service/         #   device-only accounts (salted SHA-256)
      Firebase Auth Service/
      Cloud Database Service/     #   Firestore documents and queries
      Cloud Sync Service/         #   mirrors the user's records to Firestore
      Notification Service/       #   schedule / cancel / tap handling
      Voice Assistance Service/   #   speech priority queue, replay, fallback
      Speech To Text Service/
      Text Preprocessing Service/ #   shared by intents, chatbot and scam detection
      Screenshot Text Service/    #   pick a screenshot and read its text
      Location Service/           #   permission, current reading, 5 s readings
      Motion Sensor Service/
      Background Monitoring Service/
      Alarm Service/
      Permission Service/
      Dialler Service/
      Health Suggestion Service/  #   asks Gemini for health tips
      Share Service/              #   phone share sheet
      Lock Screen Service/        #   back behind the lock after an alarm
      Call Screening Service/     #   scam-call warnings
      Report Service/             #   health report PDF
      Push Notification Service/  #   this phone's FCM token
      ... (one folder per service)
    repository/                   # models + business rules
      User Repository/            #   UserAccount, UserRepository
      Settings Repository/        #   AppLanguage
      Profile Repository/         #   UserProfile (shared)
      Contact Repository/         #   TrustedContact, ContactMatcher, PhoneNumber
      Reminder Repository/        #   Reminder, ReminderOccurrence, ReminderSchedule
      Safe Zone Repository/       #   SafeZone, SafeZoneMonitor (exit detection)
      Safety Event Repository/    #   SafetyEvent
      Emergency Repository/       #   FallDetector
      Caregiver Link Repository/  #   CaregiverLink
      Alert Delivery Repository/  #   AlertDelivery (per caregiver)
      Device Repository/          #   RegisteredDevice (FCM)
      Health Repository/          #   HealthReading, health suggestions (prompt, rules)
      Command Repository/         #   ActionCode, ActionRequest, ActionResult, ActionValidator
      Intent Repository/          #   IntentRule, IntentRecognizer, CommandLog, IntegrationLog
      Chatbot Repository/         #   ChatbotEngine (templates), ChatbotRecord
      Scam Detection Repository/  #   ScamDetector, ScamDetectionRecord, blocked senders
      Message Repository/         #   ChatMessage

  UI_layer/
    viewmodel/                    # ChangeNotifier state and logic (provider)
      view_model_factory.dart     #   per-screen view models for views
    view/                         # widgets only, no business rules
      Shared Widgets/app_theme.dart  # Material 3 theme, feature colours, high contrast

Layers only use the ones below them: views → view models (and
repository models) → repositories → services → External_services. No view
or view model talks to an SDK directly, and views never see
AppDependencies (they ask the ViewModelFactory).
      Home View/                  #   elderly + caregiver home, SOS button
      Voice Command View/         #   voice assistant, persistent microphone bar
      Speech Input View/          #   "Tap to speak" panel
      Chatbot View/  Scam Check View/  Messaging View/  Settings View/ …
      Shared Widgets/             #   feature_widgets.dart, brand_header.dart, password field
```

Views read ViewModels with `context.watch` / `context.read`.

## On-device mode and cloud mode

Records are always kept on the phone, so reminders, fall detection, the Safe
Zone and emergencies work without internet. Without a Firebase project the app
runs fully on the device (accounts included). With Firebase connected:

- accounts use Firebase Authentication;
- the signed-in user's contacts, reminders, Safe Zone and voice settings are
  mirrored to Cloud Firestore and restored on a new phone;
- a caregiver sends a link request with the elderly user's email, their own
  phone number and relationship; the elderly user approves it on their home
  or Contacts screen, which adds (or reuses) the caregiver as a trusted
  contact. The caregiver then receives emergency and Safe-Zone alerts, can
  message the elderly user, and their acknowledgement is announced.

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

**Rules publish themselves.** Building the app never sends `firestore.rules`
to Firebase, so the GitHub workflow
`.github/workflows/deploy-firestore-rules.yml` does it: on every push to
`main` that changes the rules it runs the security-rule tests on the
emulator and, only if they pass, publishes the rules to
`smart-communication-fyp`. It can also be run by hand from the repository's
**Actions** tab. One-time setup by a project owner:

1. Firebase console → **Project settings → Service accounts → Generate new
   private key**. A JSON file downloads; keep it out of this folder and
   never commit it.
2. GitHub repository → **Settings → Secrets and variables → Actions → New
   repository secret**: name `FIREBASE_SERVICE_ACCOUNT`, value the whole
   content of that JSON file.
3. Delete the downloaded file. If a deploy reports a permission error, give
   that service account the **Firebase Rules Admin** role in Google Cloud
   **IAM**.

**Message notifications** work while the app is open or in the background,
for the elderly user and the caregiver, and tapping one opens that
conversation. When the app has been closed (swiped away), nothing arrives
until it is opened again; that, like caregiver alerts to a closed app, needs
a push from a Cloud Function.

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

Firestore layout follows Chapter 4, Table 4.2.5.1, with these choices:
reminder occurrences are stored flat at `users/{uid}/reminder_occurrences`
for simpler sync, and in-app messages live under the caregiver link
(`caregiver_links/{linkId}/chat_messages`) so the rules can allow exactly
the two linked people. Intent rules and chatbot response templates are kept
in code (`DefaultIntentRules`, `ChatbotEngine`) rather than in Firestore, so
they work offline and are covered by the accuracy tests.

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
- **Fall thresholds** (impact 24.5 m/s² ≈ 2.5 g, rotation 3 rad/s within
  1 s, then 2 s of reduced movement) come from common smartphone
  fall-detection studies; shaking the phone hard (4 strong jolts within
  1.5 s) also brings up the alert, for demonstrations. The Fall detection
  screen shows live and highest motion levels. The values live in
  `FallDetectionConfig`.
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

Release APK (for installing on a phone for the demo):

```bash
flutter build apk --release --split-per-abi
```

`--split-per-abi` makes one smaller APK per CPU type; most phones use
`app-arm64-v8a-release.apk`. Add `--dart-define-from-file=secrets.json` for
Gemini scam checking.

Release signing: copy `android/key.properties.example` to
`android/key.properties` and fill in your own keystore (the file and any
`.jks` stay out of git). Without it, release builds are signed with the
debug key, which is fine for a demo but cannot be published. Keep the
keystore safe: every update must be signed with the same key.

The launcher and notification icons are drawn by
`tool/generate_icons_test.dart` (`flutter test tool/generate_icons_test.dart`). `android/app/proguard-rules.pro` lets the
release shrinker leave out ML Kit's non-Latin text recognisers, which the
app does not use. The release build connects to the live Firebase project.

UI text lives in `lib/l10n/*.arb`; `flutter run`/`flutter gen-l10n` regenerates
`app_localizations*.dart`.
