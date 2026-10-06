# AI subsystem integration contract

How Heng Siang Lun's **AI-Based Speech and Intent Recognition Subsystem**
hands recognised commands to Siah Soon Kang's **Voice-Assisted Communication
and Safety Support Subsystem** (Chapter 3 §3.1.6, Table 3.1.6.1, FR6.1 – FR6.8).

The AI subsystem does speech-to-text and intent recognition. This subsystem
validates the action, executes it, shows and speaks the result, and returns a
result.

## Where to plug in

Implement `AiSubsystemExternal` (`lib/External_services/AI Subsystem/ai_subsystem.dart`):

```dart
abstract class AiSubsystemExternal {
  Future<Map<String, dynamic>?> recognise(String utterance, {required String languageCode});
  Future<void> reportResult(Map<String, dynamic> result);
}
```

Then pass it to `AppDependencies.initialise(aiSubsystemExternal: ...)`.
Until then, `SimulatedAiSubsystemExternal` (keyword rules) stands in.

A recognised request can also be executed directly with
`VoiceCommandViewModel.execute(ActionRequest.fromJson(json))`. Use this, for
example, for a `SCAM_WARNING` raised by scam detection.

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
| `READ_MESSAGE` | `messageId` **or** `selectedMessage` | Reads `selectedMessage` (an id alone is reported "not found" until the chat message store exists) |
| `READ_NOTIFICATION` | `notificationId` **or** `selectedNotification` | Same as `READ_MESSAGE` |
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
