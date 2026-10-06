import 'package:sensors_plus/sensors_plus.dart';

/// One accelerometer (m/s²) or gyroscope (rad/s) reading.
class MotionSample {
  const MotionSample(this.x, this.y, this.z, this.timestamp);

  final double x;
  final double y;
  final double z;
  final DateTime timestamp;
}

/// Gateway to the phone's accelerometer and gyroscope (sensors_plus).
/// Readings are processed on the device only and never stored or sent.
class MotionSensorsExternal {
  /// About 50 readings per second, enough to catch a short impact peak.
  static const Duration samplingPeriod = SensorInterval.gameInterval;

  Stream<MotionSample> accelerometer() =>
      accelerometerEventStream(samplingPeriod: samplingPeriod)
          .map((e) => MotionSample(e.x, e.y, e.z, DateTime.now()));

  Stream<MotionSample> gyroscope() =>
      gyroscopeEventStream(samplingPeriod: samplingPeriod)
          .map((e) => MotionSample(e.x, e.y, e.z, DateTime.now()));
}
