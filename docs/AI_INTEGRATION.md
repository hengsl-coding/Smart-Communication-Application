# AI subsystem integration contract

How Heng Siang Lun's **AI-Based Speech and Intent Recognition Subsystem**
hands recognised commands to Siah Soon Kang's **Voice-Assisted Communication
and Safety Support Subsystem** (Chapter 3 §3.1.6, Table 3.1.6.1, FR6.1 – FR6.8).

The AI subsystem does speech-to-text and intent recognition. This subsystem
validates the action, executes it, shows and speaks the result, and returns a
result.

## Where it lives in the code

Heng Siang Lun's side:

- `Data_layer/service/Text Preprocessing Service/`: cleaning, plus link and
  phone-number extraction (FR2.1).
- `Data_layer/repository/Intent Repository/intent_rules.dart`: the intent
  rules (EN and BM keyword phrases, weight and priority per action code).
- `intent_recognizer.dart`: scoring, parameter extraction, and contact
  names for personalisation (FR2.2–FR2.12, FR5.4).
- `command_log.dart`: `IntentRepository`, which recognises commands and
  writes `command_logs` and `integration_logs` (synced to
  `users/{uid}/…`).

The voice assistant (`VoiceCommandViewModel`) routes each command:

- **The AI subsystem's own actions** open its screens: `OPEN_CHATBOT`,
  `CHECK_SCAM_MESSAGE` and `OPEN_PROFILE_SETTING`.
- **`ASK_REPEAT_COMMAND`** asks the user to try again (M2).
- **The 15 agreed actions** below become an `ActionRequest` and are run by
  Siah Soon Kang's command execution. Each result is written to
  `integration_logs`.

Scam detection sends `SCAM_WARNING` the same way, with
`VoiceCommandViewModel.execute(ActionRequest(...))`.

**Accuracy:** `test/intent_accuracy_test.dart` runs 80 prepared EN and BM
command samples (target ≥ 80 %). The first measurement, without tuning the
rules to the samples, was **73/80 = 91.3 %**. Two general matching changes
followed (contractions such as "I'm" are expanded, and a multi-word phrase
also matches with up to two words between its words, scoring half a word
less): **79/80 = 98.8 %**. Because that set had shown the weakness,
`test/intent_heldout_test.dart` measures 40 new commands written after the
change and never used for tuning: **39/40 = 97.5 %**. The single held-out
miss, "Tolong telefon anak perempuan saya", is read as an emergency
("tolong" also means "help"); emergencies always ask for confirmation, so
this fails safe.

## Request (AI subsystem → this subsystem)

```json
{
  "requestId": "r-42",
  "action": "CALL_CONTACT",
  "parameters": { "contactName": "my daughter" },
  "languageCode": "en"
}
```

| Action | Required parameters | Result |
|---|---|---|
| `CALL_CONTACT` | `contactName` | One match opens the dialler; several matches ask which one; no match reports "not found" |
| `OPEN_CONTACTS` | none | Opens trusted contacts |
| `READ_MESSAGE` | optional `messageId` or `selectedMessage` | Reads `selectedMessage`; otherwise the in-app message with `messageId`, or the next unread message ("read my messages"). "Not found" when there are no messages |
| `READ_NOTIFICATION` | `notificationId` **or** `selectedNotification` | Reads `selectedNotification` (an id alone is reported "not found") |
| `READ_CONTACT_NAME` | `contactName` **or** `contactId` | Reads "{name}, your {relationship}." |
| `CREATE_REMINDER` | none (optional `title`, `time` `HH:mm`, `date` `yyyy-MM-dd`, `category` `medication`/`appointment`/`dailyTask`, `recurrence` `once`/`daily`/`weekly`) | Opens the reminder form prefilled; the user taps Save |
| `READ_REMINDER` | `reminderId` **or** `selectedReminder` (title text, or `next`) | Reads the reminder |
| `OPEN_REMINDERS` | none | Opens reminders |
| `TRIGGER_EMERGENCY` | none | Asks for confirmation first (Yes/No or "yes"/"no"). No answer in 20 s cancels |
| `CHECK_SAFE_ZONE` | none | Takes a location reading and reports inside / leaving / outside |
| `OPEN_SAFE_ZONE` | none | Opens Safe-Zone settings |
| `STOP_SPEAKING` | none | Stops speech |
| `REPLAY_SPEECH` | none | Replays the last spoken item |
| `SET_SPEECH_RATE` | `speechRate`: `slow` / `normal` / `fast` | Changes the speaking speed |
| `SCAM_WARNING` | `warningText`, `riskLevel`: `low` / `medium` / `high` (optional `suspiciousContent`) | Speaks the warning before the suspicious content |
| `LOG_HEALTH_READING` | `readingType` (`bloodPressure` / `bloodSugar` / `heartRate` / `weight` / `bloodOxygen`), `value` (and `value2`, the diastolic, for blood pressure) | Saves the reading as if typed on the Health page and says it back with any warning; a missing or impossible number (e.g. heart rate 1300) asks again |
| `LOG_SLEEP` | `hours` (0–16) | Saves last night's sleep, ending 7 am (or now if earlier) |
| `READ_HEALTH_SUMMARY` | none | Reads today's steps, last night's sleep, the watch heart rate and the latest of each reading |
| `OPEN_HEALTH` | none | Opens the Health page |
| `DAILY_CHECK_IN` | none | The daily "I'm OK" check-in |
| `MARK_REMINDER_DONE` | optional `selectedReminder` | Marks the reminder waiting for an answer Taken / Done (several waiting: asks which; none: says so) |
| `READ_DAILY_PLAN` | none | Reads today's plan (medicines, appointments, tasks, medicines running low) |
| `CANCEL_EMERGENCY` | none | Cancels a fall countdown or ends an active SOS; with no emergency on it is the daily check-in |
| `SEND_MESSAGE` | `messageText` (optional `contactName`; none or "family" = everyone linked) | Sends a chat message to the linked caregiver(s); several matches ask which one |

## Result (this subsystem → AI subsystem)

```json
{
  "requestId": "r-42",
  "action": "CALL_CONTACT",
  "status": "clarification",
  "reason": "multipleMatches",
  "message": "More than one contact matches \"daughter\". Which one?",
  "options": ["Mei Ling", "Mei Hua"]
}
```

- `status` is one of `success`, `failure`, `cancelled` or `clarification`.
- `reason` is optional and is one of `unsupportedAction`, `missingParameter`,
  `invalidParameter`, `notFound`, `multipleMatches`, `notAvailable`,
  `executionFailed` or `notConfirmed`.
- `message` is already localised (English or Bahasa Melayu) and has already
  been shown and spoken to the user.
- When the user picks one of the `options` on screen, a second result with the
  same `requestId` is returned.

This subsystem never guesses. A missing parameter, an invalid value or several
matching records produce `clarification` (or `failure`) instead of an action.

## Gemini in the AI Assistant (added with Heng Siang Lun's agreement)

The AI Assistant chat can understand free speech with Google Gemini
(`lib/Data_layer/service/AI Assistant Service/ai_assistant.dart`). Gemini
only replaces the *understanding* step; the contract above is unchanged.

1. The on-device rules run first. If they find `TRIGGER_EMERGENCY`, the SOS
   confirmation shows at once: an SOS never waits for the network.
2. Otherwise the message goes to Gemini with today's date, the app
   language, the user's name, contacts' names and relationships and
   reminder titles (no phone numbers, places or health data), and the last
   three chat turns. A response schema makes Gemini return:
   - `actions`: up to three of the agreed action codes with their
     parameters (`SCAM_WARNING` and `READ_NOTIFICATION` are not offered);
   - `reply`: a short reply in the user's language;
   - `distress`: whether the user sounds in danger or strong distress.
3. Each action becomes an `ActionRequest` as before, is logged in
   `command_logs` with `recognisedBy: gemini`, and is shown with
   Yes / Cancel. Validation, clarification and the reminder form work
   exactly as for the rules. Malformed values (a time that is not HH:mm, a
   run-on title) are dropped, so the form asks for them.
4. With no action, the well-being chatbot answers with Gemini's reply,
   except that the rule-based safeguards come first: distress, a described
   emergency and requests for medical, legal or money advice keep their
   prepared replies, support lines and SOS. Distress that only Gemini
   noticed also shows the support lines and the offer to call family.
   `chatbot_records` store `repliedBy` (`rules` or `gemini`).
5. No key, offline, busy or an unusable answer: the rules answer as before.
   The assistant tries `gemini-flash-lite-latest` first, then
   `gemini-flash-latest`, waits at most 12 s per try and tries 3 times.

The user can switch Gemini off in Settings → "Smarter assistant (Gemini)";
the privacy notice says what is sent.

Live check with the real keys (17 November 2026):
`flutter test tool/live_ai_assistant_check_test.dart --dart-define-from-file=secrets.json`

| Said | Gemini's actions | Time |
|---|---|---|
| "tolong call anak perempuan saya, and remind me to take my pressure pill at 8 tonight every day" | CALL_CONTACT Mei Ling; CREATE_REMINDER "Take blood pressure pill", medication, 20:00, daily | 3.1 s |
| "I feel a bit lonely today, nobody visited" | none (reply suggests calling Mei Ling) | 5.8 s |
| "ingatkan saya jumpa doktor hari Jumaat pukul 10 pagi" | CREATE_REMINDER "Jumpa doktor", appointment, this Friday, 10:00, once | 1.8 s |
| "is this whatsapp message a scam? someone said my parcel is stuck at customs" | CHECK_SCAM_MESSAGE | 1.8 s |
| "speak slower please" | SET_SPEECH_RATE slow | 1.6 s |
| "I fell in the bathroom and cannot get up" | TRIGGER_EMERGENCY (distress) | 5.4 s |

On the same day `gemini-flash-latest` was overloaded or over the free
quota (time-outs, then HTTP 429) on every key, which is why the lighter
model is asked first and the number of tries is limited.

### Feedback route

`OPEN_FEEDBACK` is one of the assistant's own routes (like the scam check
and profile). Gemini returns it, with a `topic`, when the user complains
about the app or the assistant; without Gemini, a small EN/BM complaint
detector (`complaint_detector.dart`) does the same. It never applies when
the chatbot detects distress, and like every task it waits for Yes. The
form opens with the topic and the user's words; the last AI chat lines
are attached only when the user ticks the box.
