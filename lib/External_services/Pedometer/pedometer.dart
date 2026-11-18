import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

/// Gateway to the phone's own step counter (Android's step sensor, through
/// the pedometer plugin). The sensor counts steps all the time, also when
/// the app is closed; the count starts again from 0 when the phone
/// restarts.
class PedometerExternal {
  /// The sensor's running total of steps since the phone was switched on.
  Stream<int> stepCounts() => Pedometer.stepCountStream.map((e) => e.steps);

  /// "Physical activity" permission, needed to read the step sensor.
  Future<bool> hasPermission() async {
    try {
      return await Permission.activityRecognition.isGranted;
    } catch (e) {
      debugPrint('Step permission unavailable: $e');
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      return (await Permission.activityRecognition.request()).isGranted;
    } catch (e) {
      debugPrint('Step permission request failed: $e');
      return false;
    }
  }
}
