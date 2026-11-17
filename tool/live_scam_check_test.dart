// Live check of the Gemini scam check (not part of the test suite):
//   flutter test tool/live_scam_check_test.dart --dart-define-from-file=secrets.json
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/service/AI Scam Service/ai_scam.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';

void main() {
  test('real Gemini scam check', () async {
    final ai = AiScamService(GeminiExternal());
    for (final (label, msgs) in [
      ('parcel scam', ['Your parcel is held at KLIA customs. Pay RM 4.50 at bit.ly/my-pos to release it within 24 hours.']),
      ('OTP scam', ['Hi uncle this is your bank officer', 'Please share the 6-digit TAC we just sent to stop the RM 3,000 transfer']),
      ('family chat', ['Pa, I will visit you on Sunday with the kids', 'Have you eaten lunch?']),
    ]) {
      final watch = Stopwatch()..start();
      final v = await ai.check(messages: msgs, languageCode: 'en');
      // ignore: avoid_print
      print('[${watch.elapsedMilliseconds} ms] $label -> ${v == null ? 'FELL BACK TO RULES' : '${v.riskLevel} ${v.probability}% ${v.scamType}'}');
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
