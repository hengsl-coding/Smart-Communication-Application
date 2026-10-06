import '../../../External_services/Motion Sensors/ms.dart';

export '../../../External_services/Motion Sensors/ms.dart' show MotionSample;

/// Accelerometer and gyroscope readings for fall detection (FR1.3).
///
/// Android 9+ stops sensor events to apps in the background, so like the
/// Safe Zone, fall monitoring runs while the app is open (Chapter 3
/// §3.1.1 allows this limitation for the prototype).
class MotionSensorService {
  final MotionSensorsExternal motionSensorsExternal;

  MotionSensorService(this.motionSensorsExternal);

  Stream<MotionSample> accelerometer() => motionSensorsExternal.accelerometer();

  Stream<MotionSample> gyroscope() => motionSensorsExternal.gyroscope();
}
