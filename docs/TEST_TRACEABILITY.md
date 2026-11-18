# Requirements-to-test traceability

Both subsystems traced against the functional requirements of Chapter 4:
Siah Soon Kang's Voice-Assisted Communication and Safety Support, and Heng
Siang Lun's AI-Based Speech and Intent Recognition (built with his
agreement), plus the shared in-app messaging.

**Test types**
- **Automated:** test files in `test/`, run with `flutter test`.
- **Rules:** security-rule tests in `firestore-tests/`, run with `npm test` on
  the Firestore emulator.
- **Emulator:** checks run on the Android 16 emulator
  (`Medium_Phone_API_36.1`). Sensors and GPS were simulated with
  `adb emu sensor` and `adb emu geo fix`. Cloud features used the local
  Firebase emulators (`docs/EMULATOR_DEMO.md`).

**Abbreviations used in the table**
- **Flow:** `app_flow_test.dart` (end-to-end through the real screens).
- **EVM:** `emergency_viewmodel_test.dart`.
- **Cloud:** `cloud_test.dart`.
- **VCVM:** `voice_command_viewmodel_test.dart`.
- **Contract:** `ai_integration_contract_test.dart`.

**Results at the time of writing (16 October 2026):** 234 automated tests
and 13 security-rule tests pass; `flutter analyze` reports no issues.
Prepared-sample accuracy: intent recognition 98.8 % (79/80; first
measurement 91.3 %) and 97.5 % (39/40) on held-out commands, chatbot
categories 100 % (30/30), scam risk 96.7 % (29/30). The release APK builds
(`flutter build apk --release`).

## Module 1: Emergency and Fall Response

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR1.1 | SOS button on the main screen | Flow: *SOS: holding the button for two seconds…* | SOS on home |
| FR1.2 | Hold SOS for 2 s | Flow: a short tap does nothing; a 2 s hold activates; `accessibility_test`: *home cards are separate TalkBack items* (SOS offers TalkBack's double-tap-and-hold) | Hold via `input swipe … 3000` |
| FR1.3 | Monitor accelerometer and gyroscope when enabled | EVM: *falls are ignored while fall detection is off*; `background_monitoring_test` | Live levels; background service type *health* |
| FR1.4 | Motion magnitudes | `fall_detector_test`: *magnitude combines the three axes* | Motion check shows m/s² and rad/s |
| FR1.5 | Detect a possible fall from the configured conditions | `fall_detector_test` (9 cases: impact + rotation + stillness, put down hard, dropped and picked up, thresholds) | Simulated fall detected, in the foreground and with the app in the background |
| FR1.6 | 15-second countdown | EVM: *a possible fall starts the 15-second countdown*; Flow | Countdown screen |
| FR1.7 | "I am OK" cancels | EVM: *"I am OK" cancels: no event and no alarm*; Flow | Tested |
| FR1.8 | Countdown expiry starts the response | EVM: *no answer: alarm sounds and the emergency is activated* | Expired with the app in the background |
| FR1.9 | Retrieve active emergency contacts | EVM: contacts listed, non-emergency contacts excluded | Emergency screen lists contacts |
| FR1.10 | Retrieve location when available | EVM: event has location when granted | — |
| FR1.11 | Continue without location | EVM: *missing location never stops the emergency (C5)* | "Location permission is not granted…" shown |
| FR1.12 | Alerts to eligible linked caregivers | Cloud: *an SOS reaches the caregiver…*; *alerts respect the caregiver's preferences…*; Rules: deliveries only for accepted links | Alert reached the caregiver (local Firebase emulators) |
| FR1.13 | Store event, timestamp, location, status | EVM; `safe_zone_viewmodel_test`: *events with the same key are stored once* | "Emergency recorded at …" |
| FR1.14 | Caregiver acknowledges | Cloud; Rules: *only that caregiver can acknowledge; a revoked one cannot*; `messaging_test`: *alert card → full alert page → acknowledge* | Alert card opens the Safety alert page; Acknowledge |
| FR1.15 | Inform the elderly user of acknowledgement | Cloud: *…who acknowledges it (M1)* (spoken) | Needs two devices at once |
| FR1.16 | Audible alarm on expiry | EVM: alarm on, Stop alarm | Alarm on `STREAM_ALARM` (`dumpsys audio`) |
| FR1.17 | Primary contact first | EVM: *SOS records … primary contact first* | "Your primary emergency contact" |
| UC-01 E1 | Delivery failure shown and spoken (M4); retry without duplicates | Cloud: *a failed delivery is announced (M4) once*; *never duplicated* | — |

## Module 2: Safe-Zone and Location Monitoring

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR2.1–2.2 | Define the zone and change its radius | `safe_zone_viewmodel_test`: form; Flow | Set up "Home", 200 m |
| FR2.3 | Enable or disable monitoring | `safe_zone_viewmodel_test`: *turning monitoring off…*; `background_monitoring_test` | Switch |
| FR2.4 | Request location permission | `safe_zone_viewmodel_test` (denied, denied forever, service off) | Permission prompt |
| FR2.5 | Retrieve location while monitoring | Flow | Readings every 15 s, also in the background (service type *location*) |
| FR2.6 | Distance to the centre | `safe_zone_monitor_test`: *distance is accurate…* | "About 0 m from the centre" |
| FR2.7 | Show inside or outside | `safe_zone_monitor_test`; Flow | Status card |
| FR2.8 | Three consecutive valid outside readings | `safe_zone_monitor_test`: *three consecutive…*, *GPS jump resets*, *inaccurate readings ignored (C7)* | Confirmed after the 3rd reading |
| FR2.9 | Alert after a confirmed exit | `safe_zone_viewmodel_test`: *a confirmed exit records one event, speaks and notifies* | "You have left Home", also in the background |
| FR2.10 | Submit to eligible caregivers | Cloud: preferences test (Safe-Zone alerts off means no delivery) | Safe Zone screen names the recipients |
| FR2.11 | Include available location | Event and delivery carry latitude and longitude | Caregiver "Open location in Maps" |

## Module 3: Smart Reminder Notification

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR3.1–3.4 | Create; categories; date and time; one-time and recurring | `reminder_schedule_test` (once, daily, weekly, month and year boundaries); `reminder_viewmodel_test`: form | Form |
| FR3.5 | Edit and delete | `reminder_repository_test`: *editing replaces the notification; deleting cancels it* | — |
| FR3.6 | Local notification per active reminder | `reminder_repository_test`; Flow: *…schedules it* | Fired on time in the background |
| FR3.7 | Show at the scheduled time | `reminder_viewmodel_test`: *…is due* | Due now |
| FR3.8–3.9 | Taken or Completed | `reminder_repository_test`; `reminder_viewmodel_test`: *the Taken button on a notification…* | Taken |
| FR3.10 | Snooze | `reminder_repository_test`; `reminder_viewmodel_test`: *a snoozed reminder returns…* | — |
| FR3.11–3.12 | Cancel and reschedule on edit; cancel on delete | `reminder_repository_test` | — |
| FR3.13 | Read aloud | `reminder_viewmodel_test` (speech text); VCVM: READ_REMINDER | Read aloud |
| FR3.14 | Next reminder on the main screen | `reminder_viewmodel_test`: *…next is tomorrow* | Home card |

## Module 4: Contact Management

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR4.1–4.4 | Add, store, edit, remove | `contact_repository_test`; `phone_number_test` | Contacts |
| FR4.2 (enhancement, Ch. 2 Table 2.2.5.1) | Add a contact by choosing one person from the phone's contacts, without a contacts permission | `contact_picker_test` (fills name and number, saves with the number normalised; cancel and failure leave the form unchanged) | Android's "Choose a contact" screen opened; picking a test contact filled the form; saved as a phone-only contact (+60129876543). The app holds no contacts permission |
| FR4.5 | One primary contact | `contact_repository_test`: *at most one primary* | Primary badge |
| FR4.6 | Elderly user sets a caregiver's Emergency and Safe-Zone alert preferences | Cloud: *the elderly user can turn off a caregiver's emergency alerts (FR4.6)*; Rules | Switches on the contact card |
| FR4.7 | Show active contacts | `contact_repository_test` | — |
| FR4.8 | Call a contact | VCVM: CALL_CONTACT opens the dialler | Dialler opened with the number |
| FR4.9 | Alerts only to eligible accounts | Cloud; Rules | — |
| FR4.10 | Read the contact name aloud | VCVM: READ_CONTACT_NAME | Read name |
| FR4.11 | At least one emergency contact at setup | `contact_repository_test`: *cannot remove the last emergency contact*; Flow | Safety setup |
| FR4.12 | Primary contact for emergency handling | EVM | — |
| FR4.13–4.16 | Invite, accept or reject, status, revoke | Cloud: *pending → accepted → revoked*, *invitation errors…*; Rules: *links start pending and only the caregiver can accept* | Invite, accept |
| FR4.17 | Register device and FCM token | `registered_device` used by Cloud tests | Token registered after allowing notifications |

## Module 5: Voice Assistance

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR5.1–5.2 | Read messages and notifications | VCVM: READ_MESSAGE (selected text) | — (chat messages are the AI subsystem's) |
| FR5.3 | Read contact names | VCVM: READ_CONTACT_NAME | — |
| FR5.4–5.5 | Spoken emergency and Safe-Zone feedback | EVM; `safe_zone_viewmodel_test`; `voice_assistance_test`: *one failed attempt is retried before voice is unavailable*; Flow: *voice failure shows the unavailable notice, which can be closed* | Malay speech works on the emulator (logcat: *TTS dispatch: ms-my…*); its English voice data fails to load (*Failed initializing controller*), so in English the "Voice is not available" card is shown. With the speech engine switched off, the card was also checked in Malay ("Suara tidak tersedia") |
| FR5.6–5.7 | Stop and replay | `voice_assistance_test`: *stop clears the queue; replay repeats…* | Speaking bar |
| FR5.8 | Speech rate | `voice_assistance_test`; VCVM: SET_SPEECH_RATE | Settings |
| FR5.9 | Safety speech first | `voice_assistance_test`: *a safety warning interrupts…* | — |
| FR5.10 | Scam warning before the content | `voice_assistance_test`; VCVM: SCAM_WARNING; `scam_detection_test`: *high risk: … SCAM_WARNING sent* | Scam check (High risk) |
| FR5.11 | Spoken reminders | VCVM: READ_REMINDER | — |
| FR5.12 | English or Bahasa Melayu speech | `voice_assistance_test`: *falls back to English when no Malay voice…*; Flow: BM UI | BM UI |
| FR5.13 | Automatic reading on or off | `voice_assistance_test` | Settings |

## AI subsystem integration

| FR | Requirement | Automated |
|---|---|---|
| FR6.1 | Receive action codes | Contract: *parses the JSON sent by the AI subsystem* |
| FR6.2 | Validate | Contract: validation group; VCVM: *unsupported actions are rejected* |
| FR6.3 | Map to modules | VCVM: one group per module |
| FR6.4 | Confirm critical actions | VCVM: TRIGGER_EMERGENCY (yes, no, 20 s timeout); Flow: *confirmed emergency* |
| FR6.5 | Return the result | VCVM: `reportedResults` checked; Contract: *results serialise…* |
| FR6.6 | Show or speak the result | VCVM: spoken results |
| FR6.7 | Language from the profile | Requests carry `languageCode` |
| FR6.8 | All agreed codes | Contract: *every agreed action code is supported* |

## Heng Siang Lun: Speech-to-Text Processing (UC-01)

Abbreviation: **STT** `speech_to_text_test.dart`.

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR01_1 | Check microphone permission when voice input is activated | STT: *microphone permission refused (M3) vs service missing (M6)* | Android asked for microphone access on the first tap |
| FR01_2 | Activate the microphone when permission is granted | STT: *recognised words are passed on (M1)* (listening starts) | "Listening… tap to stop" |
| FR01_3 | Capture the spoken command through the microphone | STT: *recognised words are passed on (M1)* | Listened until the timeout |
| FR01_4 | Send captured voice for speech recognition | STT: device recogniser with `en_US`; *Bahasa Melayu is recognised with the Malay locale* (`ms_MY`) | — |
| FR01_5 | Convert speech into recognised text | STT: *recognised words are passed on (M1)* | — (silent emulator microphone) |
| FR01_6 | Display the recognised text | STT: *saying "Call my daughter" opens the dialler* (words, then "Speech recognised successfully.") | — |
| FR01_7 | Forward valid text to Intent Recognition | STT: *saying "Call my daughter" opens the dialler* (recognised → CALL_CONTACT → dialler) | — |
| FR01_8 | Request microphone permission when not granted | STT: permission test; `user_profile_test`: *permission status is shown and can be requested (FR05_8)* | Permission prompt, and Profile → Microphone "Allow" |
| FR01_9 | Notify when speech cannot be recognised | STT: *each failure gives the matching retry message*; *Android recogniser errors are mapped* | "No speech was detected. Please try again." (M7) |
| FR01_10 | Let the user repeat the command | STT: *each failure gives the matching retry message* (listening starts again after each failure) | "Tap to speak" available again |
| FR01_11 | Do not forward empty or failed results | STT: *stopping with nothing heard means no speech (M7)*; failures never call the recogniser callback | Nothing was sent after the timeout |

## Heng Siang Lun: Intent Recognition and Command Routing (UC-02)

Abbreviations: **Intent** `ai_integration_contract_test.dart`, group *intent recognition*; **Repo** `intent_repository_test.dart`; **Accuracy** `intent_accuracy_test.dart`.

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR02_1 | Preprocess recognised text | Repo: *lower case, symbols removed, single spaces*; *links and phone numbers are picked out first*; *phrases match whole words only* | — |
| FR02_2 | Use profile preferences and intent rules | `DefaultIntentRules` (EN/BM phrases, weights, priorities); Intent: *a contact name on its own means calling them*; requests carry the profile language; favourite commands shown first (`user_profile_test`) | Favourite commands as quick buttons |
| FR02_3 | Analyse the text for the intended command | Intent: *English commands*; *Bahasa Melayu commands*; Accuracy: **98.8 % (79/80)** on prepared commands (first measurement 91.3 %); `intent_heldout_test`: **97.5 % (39/40)** on new commands | Typed and example commands |
| FR02_4 | Determine the intent | Intent: *emergency words outweigh a call ("call for help")*; Accuracy | "Remind me to drink water at 2:43 am" → CREATE_REMINDER |
| FR02_5 | Generate the action code | Intent: *English commands* / *Bahasa Melayu commands* (expected action codes); *the AI subsystem's own routes (Table 3.2)* | Integration details show the action code |
| FR02_6 | Extract the required parameters | Intent: contact name, reminder title and time; Flow: *voice commands: call, prefilled reminder, confirmed emergency* | Reminder form filled with "Drink water", 2:43 AM |
| FR02_7 | Decide whether confirmation is needed | VCVM: *asks first; "yes" activates the emergency* (TRIGGER_EMERGENCY needs confirmation) | — |
| FR02_8 | Determine the target module | Intent: *the AI subsystem's own routes (Table 3.2)* (chatbot, scam check, profile stay in the AI subsystem); VCVM: *typed phrases go through the AI subsystem first* | "I feel lonely" opened the chat; "Is this a scam" the scam check (tests) |
| FR02_9 | Route the action code and parameters | Contract: *parses the JSON sent by the AI subsystem*; VCVM: one group per safety module | Dialler opened from "Call my daughter" (earlier walkthrough) |
| FR02_10 | Show the result or feedback | VCVM: result messages; `_ResultCard` shows and speaks them | Result card in the voice assistant |
| FR02_11 | Record command processing | Repo: *every recognised command is recorded with its intent*; *unrecognised commands are recorded as unknown*; *logs belong to their user and are capped at 200*; integration logs (VCVM, `scam_detection_test`); synced to `users/{uid}/command_logs` and `integration_logs` | — |
| FR02_12 | Ask to repeat or clarify an unrecognised command | Intent: *the AI subsystem's own routes (Table 3.2)* ("What a lovely day" → ASK_REPEAT_COMMAND) | — |
| FR02_13 | Ask for missing or unclear parameters | Intent: *a call without a name still asks for one*; VCVM: *a missing name asks who to call*; *several matches ask which one, then call the choice*; *an unknown speed offers the three choices* | — |
| FR02_14 | Request confirmation before such commands | VCVM: *asks first; "yes" activates the emergency*; *"No" cancels: no emergency event (A3-1)*; *no answer within 20 seconds cancels the emergency request* | — |

The first measurement (91.3 %, 7 misses) led to two general matching changes, not to new phrases for the missed sentences: contractions are expanded, and multi-word phrases also match with up to two words in between. The held-out test was written after these changes and never used for tuning. Its one miss ("Tolong telefon anak perempuan saya" read as an emergency) fails safe because emergencies ask for confirmation.

## Heng Siang Lun: User Profile Management (UC-05)

Abbreviation: **Profile** `user_profile_test.dart`.

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR05_1 | Retrieve the stored profile and preferences | Profile: *profiles saved before these fields existed still load*; synced `user_profiles/{uid}` (`cloud_test`) | Settings opened with the saved values |
| FR05_2 | Display profile information and preference settings | `accessibility_test`: settings screen at three text sizes | Profile & Accessibility screen |
| FR05_3 | Let the user update permitted information and preferences | Profile: *name and age can be updated (FR5.3)*; *favourite commands: no duplicates, at most six* | Preferred name "Uncle Kow" saved |
| FR05_4 | Save valid updates only | Profile: *favourite commands: no duplicates, at most six*; invalid name or age rejected (`profileInvalid`) | — |
| FR05_5 | Confirm a successful update | Profile: *saving the profile confirms it (FR05_5)* ("Your profile has been updated successfully.") | — |
| FR05_6 | Make preferences available to other modules | Profile: *profile changes are saved and reach Voice Assistance live*; `chatbot_test`: *the preferred name personalises replies*; *replies are read aloud only when the profile says so*; `scam_detection_test`: *voice warning and caregiver offer follow the profile* | Home greeting "Hello, Uncle Kow" |
| FR05_7 | View and change accessibility settings | Profile: *the chosen text size applies to the whole app*; `accessibility_test` (high contrast and text sizes) | Extra-large text and high contrast across the app |
| FR05_8 | (Same text as FR05_7 in Chapter 4; covered here as the permission status on the same screen) | Profile: *permission status is shown and can be requested (FR05_8)* | Notifications / Location / Microphone shown as Allowed or Not allowed with "Allow" |

FR05_7 and FR05_8 have the same wording in Heng's Chapter 4; the report may want FR05_8 reworded (for example "view device permission status").

## Heng Siang Lun: Chatbot Assistance (UC-03)

Abbreviation: **Chat** `chatbot_test.dart`.

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR03_1 | Display the chatbot interface when Chatbot Assistance is opened | Chat: *home chat button → quick reply → reply with a call button* (greeting with the name, quick replies); `accessibility_test`: chat at three text sizes | "Chat with me" card opens the Well-being chat |
| FR03_2 | Receive and preprocess the message | Chat: *categorises the prepared samples* (messages go through the shared `TextPreprocessingService`, e.g. "I'm scared to go out") | Typed and quick-reply messages |
| FR03_3 | Retrieve profile information and chatbot preferences | Chat: *the preferred name personalises replies*; *replies are read aloud only when the profile says so* | Replies use "Ah Kow" / preferred name |
| FR03_4 | Analyse the message for emotional keywords | Chat: *categorises the prepared samples* (EN/BM keyword emotions) | "I am worried" recognised as worry |
| FR03_5 | Classify the message into a category | Chat: *categorises the prepared samples*: **100 % (30/30)** across the six categories | Worry reply |
| FR03_6 | Detect strong emotional distress | Chat: *strong distress offers a contact and the support lines (M3)*; *distress is checked before unsupported requests* | "I want to die" detected |
| FR03_7 | Retrieve a response template for the category | Chat: *categorises the prepared samples* (template per category); *the wording varies from turn to turn* | — |
| FR03_8 | Generate and personalise the response | Chat: *replies are personalised and tidy without a name (FR3.5)*; *confusion support tells the date in the user language*; *the preferred name personalises replies* | "It's okay to feel worried, Ah Kow…" |
| FR03_9 | Display the response | Chat: *home chat button → quick reply → reply with a call button*; *"I feel lonely" to the voice assistant opens the chat* | Reply bubble shown (and spoken when the profile allows) |
| FR03_10 | Store the conversation record | Chat: *stores a ChatbotRecord for each exchange (FR3.6)*; *clearing removes only that user's conversation*; synced to `users/{uid}/chatbot_records` | — |
| FR03_11 | Do not process empty or invalid messages (M2) | Chat: *empty messages are not processed (FR03_11)*; *sending nothing shows M2 (FR03_11)* ("Please enter a message before sending.") | — |
| FR03_12 | Supportive response on strong distress | Chat: *strong distress offers a contact and the support lines (M3)*; *a described emergency points to SOS*; *distress shows the support lines*; distress replies are always spoken | Supportive reply with Befrienders KL, Talian Kasih and 999 |
| FR03_13 | Suggest trusted caregiver or family support on distress (M3) | Chat: *calls the primary contact (M3)*; *distress shows the support lines* ("Call Mei Ling") | "Call Mei Ling" under the reply |
| FR03_14 | Safety or support message for requests the chatbot cannot handle (M4) | Chat: *no medical or money advice (M4)* | — |

Constraint C5 (no automatic contact with a caregiver) holds: the chat only offers a call button; nothing is sent or dialled without the user tapping it.

## Heng Siang Lun: Scam Inbox, Calling and Messaging Detection (UC-04)

| FR | Requirement | Automated | Emulator |
|---|---|---|---|
| FR04_1 | Identify the input type | `scam_detection_test`: *the input type is identified* | — |
| FR04_2, FR04_11 | Preprocess; read screenshot text (ML Kit, on the device) | *screenshot text is read and analysed (A1)*; *unreadable screenshot (M2)…* | Screenshot button (photo picker) |
| FR04_3 | Use trusted contacts | *a trusted sender lowers the risk but an OTP request still warns* | — |
| FR04_4–04_7 | Indicators, score, Low / Medium / High | *classifies the prepared samples*: **96.7 % (29/30)** (first measurement 93.3 %; links such as wa.me and t.me were not recognised, fixed in the text preprocessing). Remaining miss: a "friend of your son" loan request rated Medium instead of High | High risk with 8 reasons |
| FR04_8–04_9 | Warning and display (M1, M3, M4) | ViewModel group | Result card |
| FR04_10 | Store `ScamDetectionRecord` | *high risk: stored…*; synced to `users/{uid}/scam_detection_records` | Recent checks |
| FR04_12–04_13 | High risk → SCAM_WARNING to Voice Assistance when enabled | *high risk: … SCAM_WARNING sent*; *voice warning and caregiver offer follow the profile* | No TTS voice on this emulator image |
| FR04_14 | Caregiver support when enabled | *calls the primary contact* | "Ask Mei Ling for help" |
| E3 | Insufficient content (M6) | *insufficient content gives M6 and stores nothing* | — |
| Fig 4.5.8 | Risk score (0–100) and safety actions chosen by the user: explain aloud, tell linked family by message, block the sender, report to NSRC 997 | *safety actions: explain, block, report*; *a trusted contact cannot be blocked*; `messaging_test`: *"Tell my family" sends the check to linked caregivers* | — |
| Fig 4.5.8 | Real-time protection: received messages are checked as they arrive (warning on the bubble) | `messaging_test`: *received messages are checked as they arrive* | — |

## In-app messaging (shared ChatMessage, Figure 4.5.5 / 4.5.9)

| Behaviour | Automated |
|---|---|
| An accepted caregiver link becomes a conversation on both sides; a revoked one ends it | `messaging_test`: *an accepted link becomes a conversation…*; *a revoked link ends the conversation* |
| Send, store as `ChatMessage` (sender, receiver, text, sentAt, deliveryStatus, isRead) | *send → unread, spoken, stored as a ChatMessage → read* |
| New message read aloud when automatic reading is on; not for the conversation on screen; notification in the background | same test; *the conversation on screen is not announced again*; *automatic reading off: shown, not spoken* |
| READ_MESSAGE ("read my messages") reads the next unread message | same test |
| Opening a conversation marks received messages read (shown to the sender as "Read") | same test |
| Speech-to-Text fills the field for review before sending (Figure 4.5.9) | *home tile → conversation → dictate, review, send* |
| A received message can be checked for scams | same widget test (High risk) |
| On-device mode: Messages explains that an online account is needed | *messaging is unavailable in on-device mode* |
| Only the two people of an accepted link can send; both can read; only the receiver marks read; text never changes | `firestore-tests`: *messages: only the two people of an accepted link*; *a revoked link can still be read but not written to* |

## Scam check of chats and the automatic scam watch

Modelled on the scam detection in today's phone messaging apps (Google
Messages reads a conversation as a whole, because many scams start friendly
and ask for money later) and on Malaysia's own tools (PDRM Semak Mule for
account and phone numbers, NSRC 997). Scam kinds follow the NSRC / PDRM
categories: fake officer ("Macau scam"), bank or e-wallet, parcel,
investment, job, love, prize and "family emergency".

| Behaviour | Automated |
|---|---|
| A chat is checked as one conversation: scam chance (%), the kind of scam, the messages that raised the risk (at most three), numbers for Semak Mule | `scam_detection_test`: *friendly first, then money: trust-then-ask, kind and messages* |
| Friendly messages first and a request for money, a code or a click later adds "trust then ask"; asking more than once adds "repeated pressure" | Same test |
| An everyday family chat stays Low and names no scam kind | *an everyday family chat stays low* |
| A fake police / warrant / safe-account chat is named a "Macau scam" | *a Macau scam is named as a fake officer* |
| Only the 30 newest messages count; an empty chat is not checked | *only the newest messages count, and empty chats are not checked* |
| Check a chat by hand; with the scam watch on (1 hour), a new scam message gives a notification "Possible scam from …", is listed on the page and opens with its account number for Semak Mule; once turned off, no more warnings | `messaging_test`: *check a chat; the scam watch warns about a new scam message* |
| The scam page shows Check a chat and Automatic scam watch (no message box); a received message opened with "Check for scam" is checked straight away | `scam_detection_test`: *home tile → chats and the watch; a message → high risk* |

### Gemini AI

`External_services/Gemini/gemini.dart` calls the Gemini API with a JSON
response schema; `AiScamService` writes the prompt (Malaysian scam kinds,
plain reasons in English or Malay); `ScamDetectionRepository.withAi`
combines it with the rules. Checked chats are sent to Google; the page says
so.

| Behaviour | Automated | Live |
|---|---|---|
| A busy model is skipped for the next one | `ai_scam_test`: *a busy model is skipped for the next one* | First model answered "high demand" during development |
| No key, offline or an unexpected answer: no AI verdict | *no key, offline or nonsense: a GeminiException* | — |
| Gemini decides the chance, level, kind, reasons (in the app's language) and flagged messages | *Gemini decides the chance, level, kind, reasons and messages* | Love-scam chat: 98 %, High, Love, message 4 flagged; Malay family chat: 1 %, Low, reasons in Malay (6-15 s) |
| An OTP request is never Low, whatever Gemini says | *an OTP request is never Low, whatever Gemini says* | — |
| Without Gemini the rules decide alone | *without Gemini the rules decide alone* | — |
| The AI result is stored with the check | *the AI result is stored with the check* | — |

## Missed medication, daily check-in, live location during an emergency

All three reach caregivers as safety events (`missedMedication`,
`noCheckIn`, and the SOS / fall itself), so they use the same delivery,
push notification (`submitSafetyAlert`, with titles for the new types),
acknowledgement and resolution as an SOS. The event's `detail` (the
medicine, the check-in time) is copied to each delivery.

| Behaviour | Automated (`safety_followups_test`) |
|---|---|
| A medication not marked Taken 30 min after it rang alerts caregivers once (detail: its title); Taken later resolves the alert | *not Taken 30 minutes after it rang: caregivers are told once; Taken later resolves it* |
| A snooze moves the deadline; daily tasks and reminders older than 6 h are not alerted | *a snooze moves the deadline; other reminders and old ones are not alerted* |
| No check-in or app use by 10:00: "Are you OK?" notification once; 30 min later one caregiver alert (detail "10:00"); checking in resolves it and is shared with caregivers | *no sign by 10:00: asked "Are you OK?"; 30 min later caregivers are told; checking in resolves it* |
| Opening the app that morning counts; switched off, nothing happens | *opening the app that morning counts; switched off, nothing happens* |
| The check-in time can be changed; a day starts at 5 a.m. | *the check-in time can be changed* |
| During an SOS the location is shared at once and every 30 s, stops when resolved, and does not stop the Safe Zone's own sharing | *shared at once and every 30 s until resolved; the Safe Zone keeps its own sharing* |
| A caregiver with Safe-Zone or emergency alerts on can read the live location; with both off, not | `firestore-tests`: *live_locations* |

## SOS escalation, medical card, scam call warnings

| Behaviour | Automated |
|---|---|
| Not acknowledged: the caregiver's phone notifies again ("Still not acknowledged…"); the elderly user is told to call the next contact, then 999 (dialler opens at 999); once acknowledged, both stop | `cloud_test`: *an SOS reaches the caregiver, who acknowledges it (M1)* |
| Medical card saved per user; medicines from medication reminders when none typed; during an SOS it is on the lock screen with the primary contact, and removed when resolved | `safety_followups_test`: *Medical card* |
| Scam call warnings: Android asked once for the call screening role; trusted contacts, blocked senders and the texts (app language) sent to the phone; turned off and on without asking again | `scam_detection_test`: *turning on asks Android once, then sends contacts, blocked numbers and texts* |
| Refused by the user: stays off and says so | *refused by the user: stays off and says so* |
| Warned calls listed and cleared | *warned calls are listed and can be cleared* |
| While ringing: blocked, hidden, overseas or unknown numbers get a heads-up warning; the call always rings | `ScamCallScreeningService.kt` (needs a real phone call; not covered by the Flutter tests) |

## SMS, refills, "Are you OK?", health, weekly report, watching times

| Behaviour | Automated |
|---|---|
| SOS by SMS: the SMS app opens for every emergency contact with the message and map link | `safety_followups_test`: *the SMS app opens for every emergency contact, with the map link* |
| Medicine refill: counted down with each Taken; at 5 days left the user and caregivers are told once; a refill starts again | *counts down with each Taken; at 5 days left …* |
| "Are you OK?": the caregiver asks, the elderly user answers; "I'm OK" is today's check-in; "I need help" starts an SOS | `cloud_test`: *"Are you OK?": the caregiver asks, the elderly user answers* |
| Only the linked caregiver asks; only the elderly user answers, with "ok" or "help" | `firestore-tests`: *"Are you OK?": the linked caregiver asks, only the elderly user answers* |
| Health readings: normal / low / high / urgent ranges; saved, newest first; the last two weeks shared with caregivers | `safety_followups_test`: *Health readings* |
| Weekly report: sections from the summary and alerts; a real PDF is made | *sections from the summary and alerts; a real PDF is made* |
| Safe Zone watching times: no alert outside the hours or on other days; past midnight works | `safe_zone_viewmodel_test`: *outside the watching times, leaving raises no alert*; *a schedule can run past midnight* |
| The whole suite passes (291 tests), also in CI on every push | `.github/workflows/ci.yml` |

## Privacy, phone checks, backup caregivers, other safe places, briefing, time to leave, tour

| Behaviour | Automated |
|---|---|
| Registering needs the privacy tick box; consent is recorded; an existing account agrees once | `privacy_test`; Flow: *new elderly user…* |
| "Delete my account and data" needs the password and removes the account, its cloud records and links | `privacy_test`; `cloud_test`: account deletion; `firestore-tests`: *account deletion: only the elderly user deletes their safety alerts* |
| Low battery: told once until charged again; caregivers alerted; can be switched off | `safety_followups_test`: *low battery: told once until charged again…* |
| No movement: off by default; 6 still waking hours alert; moving resolves it; nights ignored | *no movement: off by default…* |
| Backup caregiver: alerted only when nobody answers in time, or when every caregiver is a backup; never twice | `cloud_test`: *a backup caregiver is alerted only when nobody answers in time…* |
| Only the elderly user marks a caregiver as backup | `firestore-tests`: *backup caregiver: only the elderly user decides who is a backup* |
| Other safe places count as inside; a drifting fix near one does not count; an exit needs leaving them all | `safe_zone_monitor_test`: *other safe places count as inside…*; *other safe places are stored with the zone* |
| A place is added where the user is (not from an unclear fix) and can be removed | `safe_zone_viewmodel_test`: *a place added where the user is keeps them safe there…* |
| Morning briefing: date, medicines by time, appointments, low stock; EN and BM; once each morning, not in the afternoon, not when off | `morning_briefing_test` (3 tests) |
| "Time to leave": scheduled before the appointment without Taken / Snooze; tapping only opens the app; off or deleting cancels it; never for medicines | `reminder_viewmodel_test`: *an appointment can remind the user when to leave…* |
| First-run tour: once, only for new accounts; five steps with Back / Next / Skip | `tutorial_test`; Flow skips it after registering |
| The whole suite passes (306 tests) and 20 security-rule tests | `flutter test`; `firestore-tests` |

## Feedback form

| Behaviour | Automated | Emulator |
|---|---|---|
| Complaints about the app or the assistant (EN / BM) and asking to give feedback are recognised; feelings, health and other requests are not | `feedback_test`: *ComplaintDetector* (3 tests) | — |
| Without Gemini, a complaint asks first, then opens the form filled in (topic AI Assistant, the words said) | *without Gemini: a complaint asks first...* | "your app sucks at AI chat": apology, Yes, form filled in |
| Distress is never taken for a complaint | *distress is never taken for a complaint* | — |
| With Gemini, its OPEN_FEEDBACK and topic are used | *with Gemini: its OPEN_FEEDBACK and topic are used* | — |
| Sent to Firestore with topic, rating, source and role; the chat only when ticked (last 6 lines); nothing to send is refused | *sent to Firestore with its details...*; *nothing to send is refused...* | Stored in `feedback` with rating 1, source aiChat |
| The form: filled in, a face, Send closes it | *the form: filled in from the chat, a face and Send* | — |
| Only the user's own feedback can be created; nobody reads, changes or deletes it in the app | `firestore-tests`: *feedback: each user sends their own...* | — |

## Health tab: steps, sleep, food and calories, Health Connect

| Behaviour | Automated | Emulator |
|---|---|---|
| Steps from the sensor's running total: first reading, a new day, a phone restart | `daily_health_test`: *StepCounting* (3 tests) | — |
| "Count my steps" asks for Physical activity; refused leaves it off; a phone without a step sensor says so | *steps: asks for permission...*; *a refused permission...*; *a phone without a step sensor says so* | Permission asked; the emulator has no step sensor and the tab says so |
| Food added, totalled for today, removed; nonsense not saved | *food: added, totalled for today, removed* | Nasi lemak (400 kcal) added from the quick choices |
| Sleep logged, shown as last night; future or over-a-day times refused | *sleep: logged, shown as last night, bad times refused* | 10:00 PM – 6:30 AM shown as 8 h 30 min |
| Health Connect: the higher step count, its sleep, meals and calories burned shown, read only; missing or refused | *Health Connect: connect, then ...*; *Health Connect missing or refused* | Connect opens Google's Health Connect setup; going back leaves it unconnected |
| Daily totals (no food names) in the well-being summary | *the well-being summary carries the daily totals* | — |
| The tab fits at 100 % and 200 % text | *the Health tab fits at 100 % / 200 % text* | Checked on Pixel 4 XL (Android 16) |

## Gemini AI Assistant

| Behaviour | Automated |
|---|---|
| Known actions only, non-empty parameters, at most 3; an empty answer falls back | `ai_assistant_test`: *keeps known actions…*; *an empty answer is an error…* |
| Malformed reminder details are dropped for the form to ask | *malformed reminder details are left for the form to ask* |
| Only names, relationships and reminder titles are sent (no numbers) | *only names, relationships and reminder titles are shared* |
| Two tasks in one sentence both wait for Yes; Yes calls the daughter and opens the reminder prefilled; logged as Gemini | *free speech with two tasks…* |
| Conversation gets Gemini's reply; distress keeps the prepared reply and support lines | *conversation gets Gemini's reply; the rules still guard distress* |
| Distress only Gemini noticed shows the support lines | *distress only Gemini noticed shows the support lines* |
| An SOS never waits for Gemini | *an SOS never waits for Gemini* |
| Busy or switched off: the rules answer | *Gemini busy or switched off: the on-device rules answer* |
| The last turns go with the next message ("call her") | *the conversation so far goes with the next message* |
| Advice refusals are kept | *ChatbotRepository.withAiReply keeps refusals of advice* |
| Real Gemini: six sentences in EN / BM understood correctly in 1.6–5.8 s | `tool/live_ai_assistant_check_test.dart` (manual, needs the keys) |

## Notifications (the Live Island was removed)

The in-app Dynamic Island style pill was removed: it could not appear
outside the app, and its position around the camera differed from phone to
phone. What it showed now comes as normal notifications.

| Behaviour | Automated | Phone |
|---|---|---|
| Safe-Zone exit gives a normal (pop-up) notification, also with the app open | `safe_zone_viewmodel_test`: *with the app open, the exit still gives a normal notification* | — |
| A new message gives a normal notification while the app is open, except for the conversation on screen | `messaging_test`: *a new message gives a normal notification while the app is open* | — |
| Caregiver alerts give a normal notification, also with the app open | — | — |
| The next reminder gets a silent countdown notification from 15 minutes before, posted by an exact alarm (also with the app closed), removed a minute after it rings; it follows the next reminder and is removed on sign-out | `reminder_viewmodel_test`: *the countdown notification follows the next reminder* | Pending |

## Profile photos and message notifications

| Behaviour | Automated | Emulator |
|---|---|---|
| Choose a photo from the phone's Photo Picker or take one with the camera; remove it. Reduced to a 256 px JPEG | `messaging_test`: *picked, shared with the linked caregiver, and removed* | Picked from the Photo Picker (no storage permission); shown at once and after a restart |
| Shown on the elderly home, chat list and chat header, the caregiver's linked card and alert page, a linked contact's card | Same test (the caregiver receives it) | Each side saw the other's photo |
| Only the owner can change it; only people linked by an accepted link (either way) can see it | `firestore-tests`: *profile photos: owner writes; only linked people (either way) read* | — |
| A message arriving while the app is open in the background shows a phone notification, for the elderly user and for the caregiver | `messaging_test`: *in the background: a notification that opens the chat* | "Message from Ah Kow" and "Message from Mei Ling" in the notification shade |
| Tapping the notification opens that conversation | Same test | Opened the chat directly |
| App fully closed (swiped away or stopped) | — | **No notification.** This needs a server push (FCM from a Cloud Function), which needs the Blaze plan. The message is waiting when the app is opened |

Found and fixed: a newly picked photo could be replaced a moment later by
the cloud's older "no photo" answer; the photo button was merged into the
profile card for TalkBack; a message notification opened the home screen
instead of the chat; the Live Island still announced a message whose chat
was already open.

## Voice-unavailable notice

| Behaviour | Automated | Emulator |
|---|---|---|
| A compact white card in the app's card style: amber speaker-off icon, short title, one line, close button (48 dp) | Flow: *voice failure shows the unavailable notice, which can be closed* | English: "Voice is not available · Everything is still shown on screen." Malay: "Suara tidak tersedia · Semua maklumat masih dipaparkan pada skrin." (wraps to two lines) |
| TalkBack reads the full explanation | Same test (semantics label) | — |
| Close hides it | Same test | Closed on the emulator |

## Chat photos and files

| Behaviour | Automated | Emulator |
|---|---|---|
| Message bar like familiar chat apps: attach, camera, and one button that is the microphone until text is typed, then Send | — | Checked |
| Send a photo (gallery or camera, reduced to 1280 px) or a file (up to 500 KB) | `messaging_test`: *a photo and a file reach the other person and open* | Photo and `clinic-letter.pdf` sent; shown as a photo and a file card |
| Larger than 500 KB is refused before sending | Same test | — |
| Previews say "📷 Photo" / "📎 file name" in lists, notifications and the island | Same test | — |
| Only text, a photo or a file (within the size limit) can be sent | `firestore-tests`: *messages: a photo or file alone is allowed, within the size limit* | — |

## Non-functional checks

| Area | Evidence |
|---|---|
| Accessibility | `accessibility_test.dart`: 19 screen states (sign-in, register, elderly and caregiver home, contacts, reminders, reminder form, Safe Zone, fall detection, calibration, voice assistant, settings, messages, chat, scam check and result, possible fall, emergency status) at 100 %, 150 % and 200 % text, checked for layout overflow, tap targets of at least 48 dp, TalkBack labels and WCAG text contrast, plus a check that home cards are separate TalkBack items. The redesigns were checked the same way; they caught a low-contrast chip label, a 3-pixel overflow at 200 % text and low-contrast hint text (all fixed) |
| UI design | Follows the team's Figma prototype ("Demo version"): navy headers, teal actions, Nunito and DM Sans fonts, bottom navigation for the elderly home, and the Live Island at the top of every screen. Colours darkened where needed for WCAG AA contrast, high-contrast mode with strong colours and outlines, large pill buttons, grouped cards. Checked on the emulator screen by screen after each redesign step |
| Usability | To be measured with older adults using [USABILITY_TEST_KIT.md](USABILITY_TEST_KIT.md) (8 tasks, System Usability Scale) |
| Security and privacy | `firestore-tests/rules.test.js` (11 tests at the time; 20 now): owner-only records, directory lookups only, link state changes, accepted-only caregiver access, caregiver-only acknowledgement, revocation, messages between linked people only |
| Offline operation | Cloud: *without Firebase the emergency still works on the device*; events recorded offline are republished without duplicates |
| Background operation | `background_monitoring_test.dart`, plus the background fall and Safe-Zone checks on the emulator. The app stops when it is swiped away from the recent-apps list. |
| Fall-detection accuracy (≥ 90 % detection, ≤ 10 % false alarms) | **To be measured on a real phone** with Fall detection → Calibration trials (20 falls and 40 normal activities per set), then exported as CSV |

## Emulator walkthrough

On 7 October 2026 every module was used end to end on the Android 16
emulator, starting from a fresh install, with the local Firebase emulators
and two accounts (Ah Kow, elderly; Mei Ling, caregiver).

| Module | Checked | Result |
|---|---|---|
| Language, sign-in, register | EN / BM choice, forgot password, show password, both roles | Pass |
| Contact Management | Safety setup, primary contact, Call opens the dialler with +60 12-345 6789, caregiver invitation | Pass |
| Smart Reminders | "Remind me to drink water at 2:43 am" fills the form; notification fired on time; Taken | Pass |
| Safe Zone | Centre from GPS (±5 m); moved 800 m away: "You have left Home" notification and status | Pass |
| Fall detection | Simulated fall opens the countdown; "I am OK" cancels; no answer starts the emergency | Pass |
| SOS | 2-second hold; emergency recorded with location; primary contact shown | Pass |
| Caregiver link and alerts | Invite, accept; caregiver sees SOS, fall and Safe-Zone alerts with Maps link; Acknowledge | Pass |
| Speech-to-Text | Microphone permission, listening, "No speech was detected" (silent emulator microphone) | Pass |
| Well-being chat | Worry reply; distress shows Call Mei Ling and the support lines | Pass |
| Scam check | Screenshot read on the device by ML Kit: High risk with reasons; Explain, Block, Report (dialler at 997) | Pass |
| Profile & Accessibility | Preferred name in the greeting, extra-large text, high contrast | Pass |
| Messaging | Caregiver sends; elderly home shows "2 new messages"; reply shows Sent | Pass |
| Bahasa Melayu | Whole app including dates ("3:01 PG") | Pass |

Not confirmed on the emulator, covered by automated tests: spoken output in
English (the emulator's English voice data does not load, so the app
correctly showed that voice is unavailable; Malay speech does work there)
and "read my messages" by voice.

### Design update (8 October 2026)

After the screens were rebuilt from the Figma prototype, they were checked
again on the emulator with fresh local accounts.

| Screen | Checked | Result |
|---|---|---|
| Language | Radio cards, Continue in the chosen language | Pass |
| Elderly home | Bottom navigation; Tap to speak and Well-being Chat side by side at 375 dp | Pass |
| Contacts, Reminders | In-list Add buttons; "Try saying" cards run the phrase | Pass |
| Safe Zone | Radar shows the position 118 m north-east inside a 200 m zone | Pass |
| Scam check | Risk banner, message preview, coloured actions; result scrolls into view | Pass |
| Caregiver | Invitation, accept, linked card, SOS alert, Safety alert page | Pass |
| Full module walkthrough | Fresh install; language, register, forgot password; Safe Zone set up and an 801 m exit (notification, red radar dot); simulated fall and countdown expiry; reminder created by voice fired on time with Taken; microphone listening; scam check; Malay; profile restored after clearing the app; caregiver received SOS, fall and Safe-Zone alerts and acknowledged one | Pass |
| Security rules | `firestore-tests/rules.test.js` against the running emulator | 11 / 11 pass |

Bugs found and fixed:

- TalkBack could not start SOS: hiding the inner labels had also hidden the
  hold gesture. It now offers double-tap-and-hold.
- TalkBack read the Safe Zone card with the "Chats" heading, and the
  greeting with the SOS or Messages button, as one item.
- The Well-being Chat button was announced as "Chat with me".
- The Tap to speak pill and the Well-being Chat button overlapped on narrow
  phones, and the pill covered the Add buttons on other tabs.
- The caregiver's linked card said "No safety alerts" above an alert.
- The emergency status screen said "No linked caregiver account received
  this alert" although the alert had been delivered: it watched the
  deliveries before the event reached Firestore and the rules refused the
  watch. It now says the alert is being sent and retries.
- After reinstalling, the profile (preferred name, text size) was not
  restored: the restore listed the whole `user_profiles` collection, which
  the rules refuse. It now reads `user_profiles/{uid}`.
- Buttons and theme texts were in the default font; the design fonts now
  apply everywhere. Register and forgot-password fields got icons.
- "Standard" was split across two lines in the text-size choice; dates were
  cut off on the reminder form; "Tekan untuk bercakap" was cut off in Malay.
- A voice reminder such as "drink water" was filed under Medication; it is
  now a daily task.
- Scrolled content slid under the status bar on both homes; resolved
  alerts still offered Acknowledge on the caregiver list.

Bugs found and fixed earlier:

- The floating "Chat with me" button covered home tiles, worst at large
  text; it is now a card in the home screen.
- The last button of a screen (Sign out) could sit under the gesture bar.
- A speech retry message from one screen reappeared on the next.
- TalkBack read the caregiver's Messages button as "1".
- A caregiver alert created after "I am OK" missed the "marked safe" state.
- A chip label on the reminder form had too little contrast (found by the
  accessibility test during the redesign).
