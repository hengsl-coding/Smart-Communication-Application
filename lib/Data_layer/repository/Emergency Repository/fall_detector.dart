import 'dart:math' as math;

import '../../service/Motion Sensor Service/motion_sensor.dart';

/// Standard gravity in m/s². A phone lying still reads about this
/// acceleration magnitude whatever its orientation.
const double standardGravity = 9.80665;

/// Magnitude √(x² + y² + z²) of a sensor reading (FR1.4).
double magnitudeOf(MotionSample sample) =>
    math.sqrt(sample.x * sample.x + sample.y * sample.y + sample.z * sample.z);

/// Thresholds of the possible-fall rule. Chapter 3 §3.1.1 requires them to
/// be calibrated from controlled simulated-fall and normal-activity trials;
/// these defaults are starting values for that calibration, taken from
/// common smartphone fall-detection studies.
class FallDetectionConfig {
  const FallDetectionConfig({
    this.impactThreshold = 24.5,
    this.rotationThreshold = 3.0,
    this.rotationWindow = const Duration(seconds: 1),
    this.settleDelay = const Duration(milliseconds: 500),
    this.stillnessTolerance = 1.5,
    this.stillnessDuration = const Duration(seconds: 2),
    this.observationTimeout = const Duration(seconds: 6),
    this.shakeThreshold = 20.0,
    this.shakePeaks = 4,
    this.shakeWindow = const Duration(milliseconds: 1500),
    this.shakePeakGap = const Duration(milliseconds: 120),
  });

  /// Condition 1: acceleration magnitude (m/s²) treated as an impact
  /// (24.5 m/s² ≈ 2.5 g).
  final double impactThreshold;

  /// Condition 2: rotation magnitude (rad/s) treated as significant.
  final double rotationThreshold;

  /// Rotation counts when it happens this close to the impact (before the
  /// impact while falling, or just after it while tumbling).
  final Duration rotationWindow;

  /// Bounce time after the impact that is not checked for stillness.
  final Duration settleDelay;

  /// Condition 3: |A − g| (m/s²) below this counts as reduced movement.
  final double stillnessTolerance;

  /// Reduced movement must last this long.
  final Duration stillnessDuration;

  /// Gives up when the conditions are not all met this long after impact.
  final Duration observationTimeout;

  /// Shake rule: acceleration magnitude (m/s²) counted as one hard jolt
  /// (20 m/s² ≈ 2 g; walking stays below about 15).
  final double shakeThreshold;

  /// This many separate jolts within [shakeWindow] is a hard shake.
  final int shakePeaks;
  final Duration shakeWindow;

  /// Jolts closer together than this are the same jolt.
  final Duration shakePeakGap;
}

/// Threshold-based possible-fall detector (Chapter 3 §3.1.1, FR1.3 – FR1.5).
///
/// A **hard shake** of the phone (several strong jolts within a moment,
/// [FallDetectionConfig.shakePeaks] within [FallDetectionConfig.shakeWindow])
/// is reported at once: the phone being thrown about, as in a tumble, and
/// an easy way for the user to ask for help.
///
/// Otherwise a possible fall is reported only when all three conditions are
/// met:
///  1. an impact: acceleration magnitude ≥ [FallDetectionConfig.impactThreshold];
///  2. significant rotation within [FallDetectionConfig.rotationWindow] of it;
///  3. reduced movement for [FallDetectionConfig.stillnessDuration] afterwards.
///
/// The result is a *possible* fall, never a confirmed medical fall. The
/// detector is pure Dart and processes each reading in constant time, so it
/// runs on the device without visible delay and can be unit tested with
/// recorded readings.
class FallDetector {
  FallDetector([this.config = const FallDetectionConfig()]);

  final FallDetectionConfig config;

  /// Recent strong rotations, kept for [FallDetectionConfig.rotationWindow].
  final List<DateTime> _recentRotations = [];

  DateTime? _impactAt;
  bool _rotationSeen = false;
  DateTime? _stillSince;

  /// Recent strong jolts, for the shake rule.
  final List<DateTime> _jolts = [];
  bool _aboveShake = false;

  /// `true` while an impact is being checked for rotation and stillness.
  bool get isObserving => _impactAt != null;

  /// Clears any impact being observed (e.g. after a fall was handled).
  void reset() {
    _jolts.clear();
    _aboveShake = false;
    _recentRotations.clear();
    _impactAt = null;
    _rotationSeen = false;
    _stillSince = null;
  }

  void addGyroscope(MotionSample sample) {
    if (magnitudeOf(sample) < config.rotationThreshold) return;
    final impactAt = _impactAt;
    if (impactAt != null) {
      if (_isNear(sample.timestamp, impactAt)) _rotationSeen = true;
      return;
    }
    _recentRotations
      ..add(sample.timestamp)
      ..removeWhere(
        (t) => sample.timestamp.difference(t) > config.rotationWindow,
      );
  }

  /// Returns `true` when this reading completes a possible fall. The
  /// detector then resets itself.
  bool addAccelerometer(MotionSample sample) {
    final now = sample.timestamp;
    final magnitude = magnitudeOf(sample);
    if (_isHardShake(now, magnitude)) {
      reset();
      return true;
    }
    final impactAt = _impactAt;

    if (impactAt == null) {
      if (magnitude >= config.impactThreshold) _startObserving(now);
      return false;
    }

    final sinceImpact = now.difference(impactAt);
    if (sinceImpact > config.observationTimeout) {
      // Not a fall (e.g. the phone was shaken or put down hard and picked
      // up again). A new impact can start a fresh observation.
      reset();
      if (magnitude >= config.impactThreshold) _startObserving(now);
      return false;
    }
    if (sinceImpact < config.settleDelay) return false;

    if ((magnitude - standardGravity).abs() >= config.stillnessTolerance) {
      _stillSince = null;
      return false;
    }
    final stillSince = _stillSince ??= now;
    if (_rotationSeen &&
        now.difference(stillSince) >= config.stillnessDuration) {
      reset();
      return true;
    }
    return false;
  }

  /// Counts a jolt each time the magnitude rises above the shake
  /// threshold; `true` once there are enough of them close together.
  bool _isHardShake(DateTime now, double magnitude) {
    final above = magnitude >= config.shakeThreshold;
    final rising = above && !_aboveShake;
    _aboveShake = above;
    if (!rising) return false;
    final last = _jolts.lastOrNull;
    if (last != null && now.difference(last) < config.shakePeakGap) {
      return false;
    }
    _jolts
      ..add(now)
      ..removeWhere((t) => now.difference(t) > config.shakeWindow);
    return _jolts.length >= config.shakePeaks;
  }

  void _startObserving(DateTime at) {
    _impactAt = at;
    _rotationSeen = _recentRotations.any((t) => _isNear(t, at));
    _recentRotations.clear();
    _stillSince = null;
  }

  bool _isNear(DateTime a, DateTime b) =>
      a.difference(b).abs() <= config.rotationWindow;
}
