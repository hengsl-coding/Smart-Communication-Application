import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Emergency Repository/fall_detector.dart';
import 'package:smart_communication_app/External_services/Motion Sensors/ms.dart';

void main() {
  final start = DateTime(2030, 1, 1, 9);
  DateTime at(int ms) => start.add(Duration(milliseconds: ms));

  late FallDetector detector;
  setUp(() => detector = FallDetector());

  /// Feeds still readings (phone lying flat) from [fromMs] to [toMs] and
  /// returns whether any of them completed a possible fall.
  bool lieStill(int fromMs, int toMs) {
    var detected = false;
    for (var ms = fromMs; ms <= toMs; ms += 100) {
      detected |= detector.addAccelerometer(MotionSample(0, 0, 9.8, at(ms)));
    }
    return detected;
  }

  bool impact(int ms) =>
      detector.addAccelerometer(MotionSample(20, 25, 5, at(ms)));

  void rotate(int ms) => detector.addGyroscope(MotionSample(4, 2, 0, at(ms)));

  test('magnitude combines the three axes', () {
    expect(magnitudeOf(MotionSample(3, 4, 12, start)), 13);
  });

  test('impact, rotation and stillness together are a possible fall', () {
    rotate(-200);
    expect(impact(0), isFalse);
    expect(detector.isObserving, isTrue);
    expect(lieStill(500, 2400), isFalse, reason: 'not still for 2 s yet');
    expect(lieStill(2500, 2600), isTrue);
    expect(detector.isObserving, isFalse);
  });

  test('rotation just after the impact also counts', () {
    impact(0);
    rotate(400);
    expect(lieStill(500, 2600), isTrue);
  });

  test('an impact without rotation is not a fall (phone put down hard)', () {
    impact(0);
    expect(lieStill(500, 6000), isFalse);
  });

  test('rotation long before the impact does not count', () {
    rotate(-3000);
    impact(0);
    expect(lieStill(500, 6000), isFalse);
  });

  test('moving again after the impact is not a fall (phone dropped and '
      'picked up)', () {
    rotate(-200);
    impact(0);
    var detected = false;
    for (var ms = 500; ms <= 6500; ms += 100) {
      // Walking: the magnitude keeps swinging around gravity.
      final y = ms % 400 == 0 ? 14.0 : 6.0;
      detected |= detector.addAccelerometer(MotionSample(0, y, 0, at(ms)));
    }
    expect(detected, isFalse);
    expect(detector.isObserving, isFalse, reason: 'observation timed out');
  });

  test('normal movement below the impact threshold is ignored', () {
    rotate(0);
    detector.addAccelerometer(MotionSample(5, 18, 3, at(100)));
    expect(detector.isObserving, isFalse);
    expect(lieStill(200, 4000), isFalse);
  });

  test('the bounce right after the impact is not checked for stillness', () {
    rotate(-100);
    impact(0);
    detector.addAccelerometer(MotionSample(0, 30, 0, at(200)));
    expect(lieStill(500, 2600), isTrue);
  });

  test('thresholds can be calibrated', () {
    detector = FallDetector(
      const FallDetectionConfig(impactThreshold: 40, rotationThreshold: 1),
    );
    rotate(-100);
    expect(impact(0), isFalse);
    expect(detector.isObserving, isFalse, reason: '3.4 g is below 40 m/s²');
  });
}
