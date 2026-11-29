import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../Data_layer/service/Battery Service/battery.dart';
import '../../../l10n/app_localizations.dart';

/// Watches the elderly user's phone itself, because a flat battery or a
/// phone nobody has moved all day can hide that something is wrong:
/// - low battery: at [lowBatteryAt] % and not charging, the user is asked
///   to charge it and caregivers are alerted, once until it is charged
///   again (on unless switched off);
/// - no movement: the motion sensor is sampled for a few seconds every
///   [sampleEvery]; no movement for [stillFor] during waking hours alerts
///   caregivers, and moving again resolves it (off unless switched on, as
///   a phone left on a table looks the same).
/// Both reach caregivers as safety events, like an SOS.
class PhoneWatchViewModel extends ChangeNotifier {
  PhoneWatchViewModel({
    required this._settings,
    required this._safetyEvents,
    required this._strings,
    this._battery,
    this._motion,
    this._notifications,
    this._clock = DateTime.now,
  });

  final SettingsRepository _settings;
  final SafetyEventRepository _safetyEvents;
  final AppLocalizations Function() _strings;
  final BatteryService? _battery;
  final MotionSensorService? _motion;
  final NotificationService? _notifications;
  final DateTime Function() _clock;

  static const int lowBatteryAt = 15;

  /// Charged above this again: a new low battery warns again.
  static const int rechargedAt = 30;
  static const Duration sampleEvery = Duration(minutes: 10);
  static const Duration sampleFor = Duration(seconds: 4);
  static const Duration stillFor = Duration(hours: 6);
  static const int wakingFromHour = 8;
  static const int wakingToHour = 21;

  /// Change in acceleration (m/s²) that counts as the phone being moved.
  static const double movedAbove = 0.6;

  String? _userId;
  Timer? _timer;
  DateTime? _lastMovedAt;

  /// When the motion sensor last gave usable readings. Without recent
  /// ones the phone's stillness is unknown, so nothing is concluded.
  DateTime? _lastSensedAt;

  /// Readings older than this do not show the phone was still.
  static const Duration sensedWithin = Duration(minutes: 30);
  int? _batteryLevel;

  int? get batteryLevel => _batteryLevel;
  DateTime? get lastMovedAt => _lastMovedAt;

  bool get lowBatteryAlertOn =>
      _userId != null && _settings.isLowBatteryAlertEnabled(_userId!);
  bool get noMovementAlertOn =>
      _userId != null && _settings.isNoMovementAlertEnabled(_userId!);

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _timer?.cancel();
    _timer = null;
    _userId = elderlyUserId;
    _lastSensedAt = null;
    // Opening the app: the phone was just picked up.
    _lastMovedAt = elderlyUserId == null ? null : _clock();
    notifyListeners();
    if (elderlyUserId == null) return;
    _timer = Timer.periodic(sampleEvery, (_) => unawaited(_checkSafely()));
    unawaited(_checkSafely());
  }

  Future<void> setLowBatteryAlert(bool on) async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setLowBatteryAlertEnabled(userId, on);
    notifyListeners();
  }

  Future<void> setNoMovementAlert(bool on) async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setNoMovementAlertEnabled(userId, on);
    _lastMovedAt = _clock();
    notifyListeners();
  }

  /// The phone was used (opening the app counts as moving it).
  void noteMoved() {
    if (_userId == null) return;
    _lastMovedAt = _clock();
    unawaited(_checkStill());
  }

  /// A background round: a failure (e.g. an alert not saved) is logged
  /// and the next round, ten minutes later, tries again.
  Future<void> _checkSafely() async {
    try {
      await checkNow();
    } catch (e) {
      debugPrint('Phone check failed, retried next round: $e');
    }
  }

  /// One round: battery, then a short motion sample.
  Future<void> checkNow() async {
    await _checkBattery();
    await _sampleMotion();
    await _checkStill();
  }

  Future<void> _checkBattery() async {
    final userId = _userId;
    final battery = _battery;
    if (userId == null || battery == null) return;
    final level = await battery.level();
    if (level == null) return;
    _batteryLevel = level;
    final charging = await battery.isCharging();
    if (charging || level >= rechargedAt) {
      // Charged again: the next low battery warns again.
      if (_settings.lowBatteryWarned(userId) ||
          _batteryKey(userId).isNotEmpty) {
        await _resolve(_safetyEvents.eventWithKey(_batteryKey(userId)));
        await _settings.setLowBatteryKey(userId, '');
        await _settings.setLowBatteryWarned(userId, false);
      }
      return;
    }
    if (level > lowBatteryAt ||
        !lowBatteryAlertOn ||
        _settings.lowBatteryWarned(userId)) {
      return;
    }
    // This low-battery episode's alert: one key, kept until recharged, so
    // a failed save is retried on the next check without doubling it.
    var key = _batteryKey(userId);
    final now = _clock();
    if (key.isEmpty) {
      key = '$userId-lowBattery-${now.millisecondsSinceEpoch}';
      await _settings.setLowBatteryKey(userId, key);
    }
    await _safetyEvents.recordEvent(
      SafetyEvent(
        eventId: key,
        elderlyUserId: userId,
        eventType: SafetyEventType.lowBattery,
        triggerSource: 'battery',
        triggeredAt: now,
        idempotencyKey: key,
        detail: '$level%',
      ),
    );
    final l10n = _strings();
    try {
      await _notifications?.showSafetyAlert(
        id: NotificationService.lowBatteryId,
        title: l10n.lowBatteryTitle(level),
        body: l10n.lowBatteryBody,
      );
    } catch (e) {
      debugPrint('Low battery notification failed: $e');
    }
    // Only now: the caregivers' alert is saved.
    await _settings.setLowBatteryWarned(userId, true);
  }

  String _batteryKey(String userId) => _settings.lowBatteryKey(userId) ?? '';

  /// A few seconds of the accelerometer: moved when the readings change.
  Future<void> _sampleMotion() async {
    final motion = _motion;
    if (_userId == null || motion == null || !noMovementAlertOn) return;
    final magnitudes = <double>[];
    StreamSubscription<Object?>? sub;
    try {
      sub = motion.accelerometer().listen(
        (s) => magnitudes.add(math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)),
        onError: (Object _) {},
      );
      await Future<void>.delayed(sampleFor);
    } finally {
      await sub?.cancel();
    }
    recordSample(magnitudes);
  }

  /// One accelerometer sample (also used by tests): usable readings show
  /// the sensor works; a clear change means the phone was moved.
  @visibleForTesting
  void recordSample(List<double> magnitudes) {
    if (magnitudes.length < 2) return;
    _lastSensedAt = _clock();
    final spread = magnitudes.reduce(math.max) - magnitudes.reduce(math.min);
    if (spread > movedAbove) _lastMovedAt = _clock();
  }

  /// Waking time (from [wakingFromHour] to [wakingToHour]) between [from]
  /// and [to]: sleeping hours never count as being still.
  static Duration wakingTimeBetween(DateTime from, DateTime to) {
    var total = Duration.zero;
    var day = DateTime(from.year, from.month, from.day);
    while (day.isBefore(to)) {
      final start = DateTime(day.year, day.month, day.day, wakingFromHour);
      final end = DateTime(day.year, day.month, day.day, wakingToHour);
      final a = start.isAfter(from) ? start : from;
      final b = end.isBefore(to) ? end : to;
      if (b.isAfter(a)) total += b.difference(a);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return total;
  }

  String _stillKey(String userId, DateTime since) =>
      '$userId-noMovement-${since.millisecondsSinceEpoch}';

  Future<void> _checkStill() async {
    final userId = _userId;
    final since = _lastMovedAt;
    if (userId == null || since == null) return;
    // Resolve an earlier alert once it has moved again.
    for (final key in _settings.noMovementKeys(userId)) {
      if (key != _stillKey(userId, since)) {
        await _resolve(_safetyEvents.eventWithKey(key));
      }
    }
    if (!noMovementAlertOn) return;
    final now = _clock();
    final waking = now.hour >= wakingFromHour && now.hour < wakingToHour;
    // Only waking hours count (asleep from 10 pm to 8 am is not "still"),
    // and only while the sensor is actually giving readings.
    final sensed = _lastSensedAt;
    if (!waking ||
        wakingTimeBetween(since, now) < stillFor ||
        sensed == null ||
        now.difference(sensed) > sensedWithin) {
      return;
    }
    final key = _stillKey(userId, since);
    if (_safetyEvents.eventWithKey(key) != null) return;
    await _safetyEvents.recordEvent(
      SafetyEvent(
        eventId: '$userId-noMovement-${now.microsecondsSinceEpoch}',
        elderlyUserId: userId,
        eventType: SafetyEventType.noMovement,
        triggerSource: 'motion_sensor',
        triggeredAt: now,
        idempotencyKey: key,
        detail: '${wakingTimeBetween(since, now).inHours}',
      ),
    );
    await _settings.addNoMovementKey(userId, key);
  }

  Future<void> _resolve(SafetyEvent? event) async {
    if (event == null || event.eventStatus == SafetyEventStatus.resolved) {
      return;
    }
    await _safetyEvents.resolveEvent(event.eventId, _clock());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
