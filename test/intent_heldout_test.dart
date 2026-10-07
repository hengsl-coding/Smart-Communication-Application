import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';

/// Held-out check for intent recognition: 40 commands written after the
/// recogniser was last changed (gapped matching and contractions, October
/// 2026) and never used to tune it. Together with `intent_accuracy_test`
/// it shows how well the rules generalise to new phrasings.
const List<(String, String)> heldOut = [
  // Calling and contacts
  ('Can you call my grandson for me', 'CALL_CONTACT'),
  ('I need to phone my sister', 'CALL_CONTACT'),
  ('Please dial Mei Ling', 'CALL_CONTACT'),
  ('Tolong telefon anak perempuan saya', 'CALL_CONTACT'),
  ('Open my contact list please', 'OPEN_CONTACTS'),
  ('Who are my contacts', 'OPEN_CONTACTS'),
  ('Tunjuk kenalan saya', 'OPEN_CONTACTS'),
  // Reminders
  ('Remind me to see the doctor tomorrow at 10 am', 'CREATE_REMINDER'),
  ('Set a reminder to take my pills at 9 pm', 'CREATE_REMINDER'),
  ('Ingatkan saya minum air pukul 4 petang', 'CREATE_REMINDER'),
  ('What is my next reminder', 'READ_REMINDER'),
  ('Read my reminder for today', 'READ_REMINDER'),
  ('Show all my reminders', 'OPEN_REMINDERS'),
  ('Buka peringatan saya', 'OPEN_REMINDERS'),
  // Safe Zone
  ('Am I inside my safe zone now', 'CHECK_SAFE_ZONE'),
  ('Check my safe zone', 'CHECK_SAFE_ZONE'),
  ('Open the safe zone settings', 'OPEN_SAFE_ZONE'),
  ('Adakah saya dalam zon selamat', 'CHECK_SAFE_ZONE'),
  // Emergency
  ('Help me please I fell down', 'TRIGGER_EMERGENCY'),
  ('This is an emergency', 'TRIGGER_EMERGENCY'),
  ('Tolong saya kecemasan', 'TRIGGER_EMERGENCY'),
  // Voice
  ('Please talk slower', 'SET_SPEECH_RATE'),
  ('Can you speak faster', 'SET_SPEECH_RATE'),
  ('Say that again', 'REPLAY_SPEECH'),
  ('Stop talking', 'STOP_SPEAKING'),
  ('Ulang semula', 'REPLAY_SPEECH'),
  // Messages and notifications
  ('Read me my messages', 'READ_MESSAGE'),
  ('Any new message for me', 'READ_MESSAGE'),
  ('Baca mesej baharu', 'READ_MESSAGE'),
  ('Read the latest notification', 'READ_NOTIFICATION'),
  // Chatbot
  ("I'm feeling lonely today", 'OPEN_CHATBOT'),
  ('I want to talk to someone', 'OPEN_CHATBOT'),
  ('Saya rasa sunyi', 'OPEN_CHATBOT'),
  // Scam check
  ('Is this message a scam', 'CHECK_SCAM_MESSAGE'),
  ('Check if this is fraud', 'CHECK_SCAM_MESSAGE'),
  ('Adakah ini penipuan', 'CHECK_SCAM_MESSAGE'),
  // Profile
  ('Open my profile', 'OPEN_PROFILE_SETTING'),
  ('Change my settings', 'OPEN_PROFILE_SETTING'),
  ('Buka profil saya', 'OPEN_PROFILE_SETTING'),
  ('Read the contact name Ali', 'READ_CONTACT_NAME'),
];

void main() {
  test('held-out intent accuracy on ${heldOut.length} new commands', () {
    final recognizer = IntentRecognizer();
    final misses = <String>[];
    for (final (text, expected) in heldOut) {
      final actual = recognizer.recognise(text).actionCode;
      if (actual != expected) {
        misses.add('"$text" → $actual (expected $expected)');
      }
    }
    final correct = heldOut.length - misses.length;
    final accuracy = correct / heldOut.length;
    debugPrint(
      'Held-out intent accuracy: $correct/${heldOut.length} = '
      '${(accuracy * 100).toStringAsFixed(1)}%',
    );
    for (final miss in misses) {
      debugPrint('  MISS $miss');
    }
    expect(accuracy, greaterThanOrEqualTo(0.8));
  });
}
