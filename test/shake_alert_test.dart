import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Emergency Repository/fall_detector.dart';
import 'package:smart_communication_app/Data_layer/service/Motion Sensor Service/motion_sensor.dart';

void main() {
  final start = DateTime(2026, 12, 4, 10);
  MotionSample reading(int ms, double y) =>
      MotionSample(0, y, 0, start.add(Duration(milliseconds: ms)));

  test('shaking the phone hard raises the fall alert', () {
    final detector = FallDetector();
    var alerts = 0;
    // Up and down about 4 times a second: 25 m/s² jolts, 3 m/s² between.
    for (var ms = 0; ms < 1400; ms += 20) {
      final jolt = ms % 250 < 40;
      if (detector.addAccelerometer(reading(ms, jolt ? 25 : 3))) alerts++;
    }
    expect(alerts, 1);
  });

  test('walking, and one bump, do not', () {
    final detector = FallDetector();
    for (var ms = 0; ms < 20000; ms += 20) {
      // Steps: 9.8 ± 4 m/s², about two a second.
      final y = 9.8 + (ms % 500 < 100 ? 4.5 : -2);
      expect(detector.addAccelerometer(reading(ms, y)), isFalse);
    }
    // The phone knocked on a table once, then picked up.
    expect(detector.addAccelerometer(reading(21000, 26)), isFalse);
    for (var ms = 21020; ms < 30000; ms += 20) {
      expect(
        detector.addAccelerometer(reading(ms, 11 + (ms % 300) / 100)),
        isFalse,
      );
    }
  });
}
