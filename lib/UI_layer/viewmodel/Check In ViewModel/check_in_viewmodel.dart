import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

/// Daily check-in for the signed-in elderly user, as in elderly check-in
/// services: once a day they tap "I'm OK", or simply use the app, by a
/// time they choose (default 10:00).
///
/// - Checked in or app used since [dayStartHour] that day: nothing happens.
/// - At the chosen time without either: a notification asks "Are you OK?".
/// - [grace] later, still nothing: linked caregivers get a "has not
///   checked in today" alert (a safety event, like an SOS), resolved by
///   itself when the user checks in or opens the app.
///
/// The last check-in and the chosen time are shared with caregivers in the
/// well-being summary. Checks run while the app is running (with the
/// background monitoring service, also when it is not on screen).
class CheckInViewModel extends ChangeNotifier {
  CheckInViewModel({
    required this._settings,
    required this._safetyEvents,
    required this._shareCheckIn,
    required this._strings,
    this._notifications,
    this._clock = DateTime.now,
  });

  final SettingsRepository _settings;
  final SafetyEventRepository _safetyEvents;

  /// Publishes the last check-in and the check-in hour (`null` when off)
  /// to caregivers (the well-being summary).
  final void Function(DateTime? lastCheckInAt, int? checkInHour) _shareCheckIn;
  final AppLocalizations Function() _strings;
  final NotificationService? _notifications;
  final DateTime Function() _clock;

  /// A check-in day starts at 5 a.m., so a late night counts for the day
  /// before.
  static const int dayStartHour = 5;

  /// Caregivers are alerted this long after the check-in time.
  static const Duration grace = Duration(minutes: 30);

  /// The times the user can choose.
  static const List<int> hours = [7, 8, 9, 10, 11, 12, 13, 14];

  String? _userId;
  DateTime? _lastCheckIn;
  DateTime? _lastActive;
  Timer? _ticker;
  bool _evaluating = false;

  String? get userId => _userId;
  bool get isEnabled => _userId != null && _settings.isCheckInEnabled(_userId!);
  int get checkInHour => _userId == null ? 10 : _settings.checkInHour(_userId!);
  DateTime? get lastCheckIn => _lastCheckIn;

  /// The start of the current check-in day.
  DateTime _dayStart(DateTime now) {
    final start = DateTime(now.year, now.month, now.day, dayStartHour);
    return now.isBefore(start)
        ? start.subtract(const Duration(days: 1))
        : start;
  }

  /// Pressed "I'm OK" today.
  bool get checkedInToday {
    final last = _lastCheckIn;
    return last != null && !last.isBefore(_dayStart(_clock()));
  }

  /// Pressed "I'm OK" or used the app today.
  /// The card was closed with its X today: hidden until tomorrow. Only
  /// the card: the check-in itself (the question at the check-in time and
  /// the caregiver alert) is unchanged.
  bool get cardHiddenToday {
    final userId = _userId;
    return userId != null &&
        _settings.checkInCardHiddenOn(userId) == _day(_dayStart(_clock()));
  }

  Future<void> hideCardForToday() async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setCheckInCardHiddenOn(userId, _day(_dayStart(_clock())));
    notifyListeners();
  }

  bool get seenToday {
    final start = _dayStart(_clock());
    final active = _lastActive;
    return checkedInToday || (active != null && !active.isBefore(start));
  }

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _ticker?.cancel();
    _ticker = null;
    _userId = elderlyUserId;
    _lastCheckIn = elderlyUserId == null
        ? null
        : _settings.lastCheckIn(elderlyUserId);
    // Signing in or opening the app is using it.
    _lastActive = elderlyUserId == null ? null : _clock();
    notifyListeners();
    if (elderlyUserId == null) return;
    _share();
    _ticker = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(_evaluate()),
    );
    unawaited(_evaluate());
  }

  /// "I'm OK".
  Future<void> checkIn() async {
    final userId = _userId;
    if (userId == null) return;
    final now = _clock();
    _lastCheckIn = now;
    _lastActive = now;
    await _settings.setLastCheckIn(userId, now);
    _share();
    notifyListeners();
    await _evaluate();
  }

  /// The user opened or is using the app.
  void noteActivity() {
    if (_userId == null) return;
    _lastActive = _clock();
    unawaited(_evaluate());
  }

  Future<void> setEnabled(bool enabled) async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setCheckInEnabled(userId, enabled);
    _share();
    notifyListeners();
    await _evaluate();
  }

  Future<void> setCheckInHour(int hour) async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setCheckInHour(userId, hour);
    _share();
    notifyListeners();
    await _evaluate();
  }

  void _share() => _shareCheckIn(_lastCheckIn, isEnabled ? checkInHour : null);

  /// Runs the minute's check now (tests).
  @visibleForTesting
  Future<void> evaluateNow() => _evaluate();

  static String _day(DateTime start) =>
      '${start.year}-${start.month.toString().padLeft(2, '0')}-'
      '${start.day.toString().padLeft(2, '0')}';

  String _eventKey(String userId, DateTime start) =>
      '$userId-noCheckIn-${_day(start)}';

  /// Prompts, alerts or resolves, depending on the time and the user.
  Future<void> _evaluate() async {
    final userId = _userId;
    if (userId == null || _evaluating) return;
    _evaluating = true;
    try {
      final now = _clock();
      final start = _dayStart(now);
      final key = _eventKey(userId, start);
      final alert = _safetyEvents.eventWithKey(key);
      if (seenToday || !isEnabled) {
        if (seenToday) {
          await _notifications?.cancel(NotificationService.checkInPromptId);
        }
        // The user is fine now: every open "has not checked in" alert is
        // resolved, also one from an earlier day (missed on Monday, "I'm
        // OK" on Tuesday morning).
        for (final open in _safetyEvents.openEvents(
          userId,
          SafetyEventType.noCheckIn,
        )) {
          await _safetyEvents.resolveEvent(open.eventId, now);
        }
        return;
      }
      final deadline = DateTime(
        start.year,
        start.month,
        start.day,
        checkInHour,
      );
      if (now.isBefore(deadline)) return;
      final l10n = _strings();
      final time = '${checkInHour.toString().padLeft(2, '0')}:00';
      if (_settings.checkInPromptedOn(userId) != _day(start)) {
        // Marked as asked only once it was shown: a failed notification
        // is tried again on the next check (the caregiver alert keeps its
        // own deadline).
        try {
          await _notifications?.showSafetyAlert(
            id: NotificationService.checkInPromptId,
            title: l10n.checkInPromptTitle,
            body: l10n.checkInPromptBody,
          );
          await _settings.setCheckInPromptedOn(userId, _day(start));
        } catch (e) {
          debugPrint('Check-in prompt failed: $e');
        }
      }
      if (now.isBefore(deadline.add(grace)) || alert != null) return;
      await _safetyEvents.recordEvent(
        SafetyEvent(
          eventId: key,
          elderlyUserId: userId,
          eventType: SafetyEventType.noCheckIn,
          triggerSource: 'daily_check_in',
          triggeredAt: now,
          idempotencyKey: key,
          detail: time,
        ),
      );
    } finally {
      _evaluating = false;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
