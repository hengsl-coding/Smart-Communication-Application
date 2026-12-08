import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';

/// The phrases used in the presentation demo (see
/// `docs/presentation_test_script.md`). Every one must be understood by the
/// on-device recogniser, so the demo works even when Gemini cannot be
/// reached. (With Gemini, free speech is understood too.)
const List<(String, String)> presentationPhrases = [
  // Calling and contacts
  ('Call my son', 'CALL_CONTACT'),
  ('Please call Mei Ling', 'CALL_CONTACT'),
  ('Telefon anak saya', 'CALL_CONTACT'),
  ('Open my contacts', 'OPEN_CONTACTS'),
  ('Send a message to my son saying I am home', 'SEND_MESSAGE'),
  ('Read my messages', 'READ_MESSAGE'),
  // Reminders
  ('Remind me to take my medicine at 8 pm', 'CREATE_REMINDER'),
  ('Ingatkan saya makan ubat pukul 9 malam', 'CREATE_REMINDER'),
  ('What is my next reminder', 'READ_REMINDER'),
  ('I have taken my medicine', 'MARK_REMINDER_DONE'),
  ('Show my reminders', 'OPEN_REMINDERS'),
  ('What is my plan for today', 'READ_DAILY_PLAN'),
  // Health
  ('My blood pressure is 130 over 85', 'LOG_HEALTH_READING'),
  ('My blood sugar is 6.5', 'LOG_HEALTH_READING'),
  ('I slept 7 hours last night', 'LOG_SLEEP'),
  ('How is my health today', 'READ_HEALTH_SUMMARY'),
  ('Open my health page', 'OPEN_HEALTH'),
  ('I am feeling fine today', 'DAILY_CHECK_IN'),
  // Safety
  ('Am I in my safe zone', 'CHECK_SAFE_ZONE'),
  ('Help me, I fell down', 'TRIGGER_EMERGENCY'),
  ('Tolong saya kecemasan', 'TRIGGER_EMERGENCY'),
  ('I am okay, cancel the emergency', 'CANCEL_EMERGENCY'),
  // Voice
  ('Please speak slower', 'SET_SPEECH_RATE'),
  ('Say that again', 'REPLAY_SPEECH'),
  ('Stop talking', 'STOP_SPEAKING'),
  ('Turn on Hi Po', 'WAKE_WORD_ON'),
  // Chatbot and scam check
  ('I feel lonely today', 'OPEN_CHATBOT'),
  ('Saya rasa sunyi', 'OPEN_CHATBOT'),
  ('Is this message a scam', 'CHECK_SCAM_MESSAGE'),
  ('Open my profile', 'OPEN_PROFILE_SETTING'),
];

void main() {
  final recognizer = IntentRecognizer();

  test('every presentation phrase is understood on the phone', () {
    final misses = <String>[];
    for (final (text, expected) in presentationPhrases) {
      final actual = recognizer.recognise(text).actionCode;
      if (actual != expected) misses.add('"$text" → $actual ($expected)');
    }
    for (final miss in misses) {
      debugPrint('MISS $miss');
    }
    expect(misses, isEmpty);
  });

  test('the details are picked out of what is said', () {
    expect(
      recognizer.recognise('Call my son').parameters['contactName'],
      contains('son'),
    );
    final reminder = recognizer.recognise(
      'Remind me to take my medicine at 8 pm',
    );
    expect(reminder.parameters['time'], '20:00');
    final pressure = recognizer.recognise('My blood pressure is 130 over 85');
    expect(pressure.parameters.values, containsAll(['130', '85']));
  });
}
