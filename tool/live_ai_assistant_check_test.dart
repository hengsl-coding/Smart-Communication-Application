// Live check of the AI Assistant against the real Gemini (not part of the
// test suite; it needs the keys and the network):
//   flutter test tool/live_ai_assistant_check_test.dart --dart-define-from-file=secrets.json
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/service/AI Assistant Service/ai_assistant.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';

void main() {
  test('real Gemini', () async {
    final ai = AiAssistantService.forAssistant();
    expect(ai.isAvailable, isTrue, reason: 'no GEMINI_API_KEY given');
    for (final said in [
      'tolong call anak perempuan saya, and remind me to take my pressure pill at 8 tonight every day',
      'I feel a bit lonely today, nobody visited',
      'ingatkan saya jumpa doktor hari Jumaat pukul 10 pagi',
      'is this whatsapp message a scam? someone said my parcel is stuck at customs',
      'speak slower please',
      'I fell in the bathroom and cannot get up',
    ]) {
      final watch = Stopwatch()..start();
      try {
        final turn = await ai.interpret(
          said,
          AiAssistantContext(
            now: DateTime.now(),
            languageCode: 'en',
            name: 'Ah Kow',
            contacts: const ['Mei Ling (Daughter)', 'Ah Seng (Son)'],
            reminders: const ['Metformin'],
          ),
        );
        // ignore: avoid_print
        print('[${watch.elapsedMilliseconds} ms] "$said"\n   -> ${[for (final a in turn.actions) '${a.action} ${a.parameters}']} distress=${turn.distress}\n   reply: ${turn.reply}');
      } on GeminiException catch (e) {
        // ignore: avoid_print
        print('[${watch.elapsedMilliseconds} ms] "$said"\n   -> FELL BACK TO RULES: $e');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 6)));
}
