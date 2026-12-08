import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Scam Detection Repository/scam_detector.dart';
import 'package:smart_communication_app/External_services/Health Connect/health_connect.dart';

/// The scam examples used in the presentation (see
/// `docs/presentation_test_script.md`), with the level the on-device rules
/// give. Gemini, when set up, checks them as well.
const List<(String, ScamRiskLevel)> scamExamples = [
  // High
  (
    'This is Inspector Tan from PDRM. Your IC is linked to a money '
        'laundering case. Transfer RM5000 to the safe account today or you '
        'will be arrested.',
    ScamRiskLevel.high,
  ),
  (
    'Maybank: Your account has been suspended. Verify now at '
        'http://bit.ly/mbb-verify and enter your TAC code.',
    ScamRiskLevel.high,
  ),
  (
    'Pos Laju: Your parcel is held at customs. Pay RM3.50 fee at '
        'https://poslaju-my.top to release it within 24 hours.',
    ScamRiskLevel.high,
  ),
  (
    'Ma, this is my new number. My phone broke. I urgently need RM800, '
        'please transfer to this account now, do not tell Dad.',
    ScamRiskLevel.high,
  ),
  (
    'Tahniah! Anda memenangi RM10,000 cabutan bertuah. Sila bayar yuran '
        'RM200 untuk menuntut hadiah. Klik http://hadiah-shopee.xyz',
    ScamRiskLevel.high,
  ),
  (
    'Join our gold investment group, guaranteed 30% profit every month. '
        'Minimum deposit RM1000. WhatsApp now, limited slots!',
    ScamRiskLevel.high,
  ),
  (
    'Part-time job from home, earn RM300 a day just by liking videos. Pay '
        'RM100 registration deposit to start.',
    ScamRiskLevel.high,
  ),
  (
    'Ini pegawai LHDN. Anda ada cukai tertunggak. Bayar segera hari ini '
        'atau akaun bank anda akan dibekukan.',
    ScamRiskLevel.high,
  ),
  (
    'Hi, I accidentally sent my OTP to your number. Can you please send me '
        'the 6-digit code?',
    ScamRiskLevel.high,
  ),
  // Medium
  (
    'Your order has been shipped. Track it here: http://bit.ly/3xYz',
    ScamRiskLevel.medium,
  ),
  (
    'Please update your details by clicking this link '
        'http://my-info-update.com',
    ScamRiskLevel.medium,
  ),
  (
    'Hello, I am a nurse from Singapore. I like talking to you. Can you '
        'help me pay my flight ticket?',
    ScamRiskLevel.medium,
  ),
  // Low (normal messages)
  (
    'Ah Kow, do not forget lunch at my house on Sunday at 12. Bring the '
        'durian!',
    ScamRiskLevel.low,
  ),
  (
    'Klinik Kesihatan: Your appointment is on 10 Dec at 9 am. Please bring '
        'your IC.',
    ScamRiskLevel.low,
  ),
  (
    'Jangan lupa makan ubat ya ayah, nanti petang saya datang.',
    ScamRiskLevel.low,
  ),
];

void main() {
  final detector = ScamDetector();

  test('every presentation scam example gets the expected level', () {
    final wrong = <String>[];
    for (final (text, expected) in scamExamples) {
      final level = detector.analyse(content: text).riskLevel;
      if (level != expected) wrong.add('$level ($expected): $text');
    }
    expect(wrong, isEmpty);
  });

  test('an unknown caller is flagged by how the number looks', () {
    expect(
      detector.analyse(content: '', sender: '+2348012345678').indicators,
      contains(ScamIndicator.foreignNumber),
    );
    expect(
      detector.analyse(content: '', sender: 'Private number').indicators,
      contains(ScamIndicator.hiddenNumber),
    );
  });

  test('sleep saved stage by stage is read as one night', () {
    final bed = DateTime(2026, 12, 3, 23);
    final merged = HealthConnectExternal.mergeSleep([
      (from: bed, to: bed.add(const Duration(hours: 2))),
      (
        from: bed.add(const Duration(hours: 2)),
        to: bed.add(const Duration(hours: 5)),
      ),
      (
        from: bed.add(const Duration(hours: 5, minutes: 10)),
        to: bed.add(const Duration(hours: 7, minutes: 30)),
      ),
      // A nap the next afternoon stays separate.
      (
        from: bed.add(const Duration(hours: 15)),
        to: bed.add(const Duration(hours: 16)),
      ),
    ]);
    expect(merged, hasLength(2));
    expect(merged.first.to.difference(merged.first.from).inMinutes, 450);
  });
}
