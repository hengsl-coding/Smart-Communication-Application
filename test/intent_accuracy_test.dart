import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';

/// Accuracy test for intent recognition (Heng Siang Lun, Chapter 3 §3.1.6:
/// at least 80% of prepared command samples correctly classified).
///
/// The samples are everyday phrasings in English and Bahasa Melayu written
/// separately from the rule phrases, so the result is not just the rules
/// matching themselves. The per-action table is printed for the report.
const List<(String, String)> samples = [
  // Communication
  ('Call my son', 'CALL_CONTACT'),
  ('Please phone Mei Ling', 'CALL_CONTACT'),
  ('Can you ring my wife', 'CALL_CONTACT'),
  ('I want to call my daughter now', 'CALL_CONTACT'),
  ('Hubungi anak lelaki saya', 'CALL_CONTACT'),
  ('Telefon isteri saya', 'CALL_CONTACT'),
  ('Panggil Ali', 'CALL_CONTACT'),
  ('Show me my contact list', 'OPEN_CONTACTS'),
  ('Open contacts', 'OPEN_CONTACTS'),
  ('Buka senarai kenalan saya', 'OPEN_CONTACTS'),
  ('Read contact name Mei Ling', 'READ_CONTACT_NAME'),
  ('Baca nama kenalan Ali', 'READ_CONTACT_NAME'),
  // Messages and notifications
  ('Read my new messages', 'READ_MESSAGE'),
  ('Please read the message', 'READ_MESSAGE'),
  ('Baca mesej saya', 'READ_MESSAGE'),
  ('Read my notifications', 'READ_NOTIFICATION'),
  ('Baca pemberitahuan', 'READ_NOTIFICATION'),
  // Reminders
  ('Remind me to see the doctor at 10 am', 'CREATE_REMINDER'),
  ('Set a reminder for my blood pressure pill', 'CREATE_REMINDER'),
  ('Ingatkan saya jumpa doktor pukul 9 pagi', 'CREATE_REMINDER'),
  ('Tambah peringatan ubat', 'CREATE_REMINDER'),
  ('What is my next reminder', 'READ_REMINDER'),
  ('When is my medicine', 'READ_REMINDER'),
  ('Apa peringatan saya hari ini', 'READ_REMINDER'),
  ('Bila ubat saya', 'READ_REMINDER'),
  ('Open my reminders', 'OPEN_REMINDERS'),
  ('Show the medicine list', 'OPEN_REMINDERS'),
  ('Buka peringatan', 'OPEN_REMINDERS'),
  // Emergency
  ('Help', 'TRIGGER_EMERGENCY'),
  ('I fell down please help', 'TRIGGER_EMERGENCY'),
  ('Emergency', 'TRIGGER_EMERGENCY'),
  ('Call an ambulance', 'TRIGGER_EMERGENCY'),
  ('Tolong', 'TRIGGER_EMERGENCY'),
  ('Saya jatuh', 'TRIGGER_EMERGENCY'),
  ('Kecemasan tolong saya', 'TRIGGER_EMERGENCY'),
  // Safe Zone
  ('Am I still at home', 'CHECK_SAFE_ZONE'),
  ('Where am I now', 'CHECK_SAFE_ZONE'),
  ('Check my safe zone', 'CHECK_SAFE_ZONE'),
  ('Saya di mana sekarang', 'CHECK_SAFE_ZONE'),
  ('Change my safe zone', 'OPEN_SAFE_ZONE'),
  ('Buka zon selamat', 'OPEN_SAFE_ZONE'),
  // Voice assistance
  ('Stop talking', 'STOP_SPEAKING'),
  ('Please be quiet', 'STOP_SPEAKING'),
  ('Berhenti', 'STOP_SPEAKING'),
  ('Say that again', 'REPLAY_SPEECH'),
  ('Can you repeat', 'REPLAY_SPEECH'),
  ('Ulang sekali lagi', 'REPLAY_SPEECH'),
  ('You are talking too fast', 'SET_SPEECH_RATE'),
  ('Speak faster please', 'SET_SPEECH_RATE'),
  ('Cakap perlahan sikit', 'SET_SPEECH_RATE'),
  ('Normal speed', 'SET_SPEECH_RATE'),
  // Scam check
  ('Is this message a scam', 'CHECK_SCAM_MESSAGE'),
  ('Check this suspicious message', 'CHECK_SCAM_MESSAGE'),
  ('I think this is fraud', 'CHECK_SCAM_MESSAGE'),
  ('Mesej ini penipuan ke', 'CHECK_SCAM_MESSAGE'),
  ('Semak mesej ini', 'CHECK_SCAM_MESSAGE'),
  // Chatbot
  ('I feel lonely today', 'OPEN_CHATBOT'),
  ('I want to talk to someone', 'OPEN_CHATBOT'),
  ("I'm sad", 'OPEN_CHATBOT'),
  ('Saya sunyi', 'OPEN_CHATBOT'),
  ('Nak berbual', 'OPEN_CHATBOT'),
  // Profile
  ('Make the text bigger', 'OPEN_PROFILE_SETTING'),
  ('Open settings', 'OPEN_PROFILE_SETTING'),
  ('Change language', 'OPEN_PROFILE_SETTING'),
  ('Buka profil saya', 'OPEN_PROFILE_SETTING'),
  ('Tukar bahasa', 'OPEN_PROFILE_SETTING'),
  // Not supported: must not be guessed
  ('What is the weather today', 'ASK_REPEAT_COMMAND'),
  ('Play some music', 'ASK_REPEAT_COMMAND'),
  ('Good morning', 'ASK_REPEAT_COMMAND'),
  ('Apa khabar', 'ASK_REPEAT_COMMAND'),
  // Harder phrasings
  ('My chest hurts call for help', 'TRIGGER_EMERGENCY'),
  ('Could you give my son a call', 'CALL_CONTACT'),
  ('Read out my next medicine reminder', 'READ_REMINDER'),
  ('Did I leave my safe zone', 'CHECK_SAFE_ZONE'),
  ('Someone asked me for my bank OTP is it a scam', 'CHECK_SCAM_MESSAGE'),
  ('I am feeling a bit lonely', 'OPEN_CHATBOT'),
  ('Speak more slowly', 'SET_SPEECH_RATE'),
  ('Please remind me to drink water at 3 pm', 'CREATE_REMINDER'),
  ('Ingatkan saya ambil ubat pukul 8 malam', 'CREATE_REMINDER'),
  ('Tolong hubungi anak saya', 'TRIGGER_EMERGENCY'),
];

void main() {
  test('intent recognition accuracy on ${samples.length} samples is at '
      'least 80%', () {
    final recognizer = IntentRecognizer();
    final perAction = <String, (int, int)>{};
    final misses = <String>[];
    var correct = 0;
    for (final (text, expected) in samples) {
      final actual = recognizer.recognise(text).actionCode;
      final ok = actual == expected;
      if (ok) correct++;
      if (!ok) misses.add('"$text" → $actual (expected $expected)');
      final (c, t) = perAction[expected] ?? (0, 0);
      perAction[expected] = (c + (ok ? 1 : 0), t + 1);
    }
    final accuracy = correct / samples.length;
    debugPrint(
      'Intent accuracy: $correct/${samples.length} = '
      '${(accuracy * 100).toStringAsFixed(1)}%',
    );
    for (final MapEntry(key: action, value: (c, t)) in perAction.entries) {
      debugPrint('  $action: $c/$t');
    }
    for (final miss in misses) {
      debugPrint('  MISS $miss');
    }
    expect(accuracy, greaterThanOrEqualTo(0.8));
  });
}
