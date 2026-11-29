import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Daily Health Repository/daily_health_model.dart';
import '../../../Data_layer/repository/Daily Health Repository/watch_data.dart';
import '../../../Data_layer/repository/Health Repository/health_reading.dart';
import '../../../Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../Data_layer/repository/Wellbeing Repository/wellbeing.dart';

/// Keeps the signed-in elderly user's well-being summary up to date for the
/// caregivers they share it with: after a well-being chat, a reminder done
/// or snoozed, and when they use the app. Nothing is published while
/// sharing is off for every caregiver, and the summary is removed when the
/// last one is switched off.
class WellbeingSharingViewModel {
  WellbeingSharingViewModel({
    required this._repository,
    required this._chatbot,
    required this._reminders,
    required this._isSharing,
    this._clock = DateTime.now,
    this._delay = const Duration(seconds: 3),
  });

  /// `null` in on-device mode.
  final WellbeingRepository? _repository;
  final ChatbotRepository _chatbot;
  final ReminderRepository _reminders;

  /// Whether sharing is on for at least one accepted caregiver.
  final bool Function() _isSharing;
  final DateTime Function() _clock;

  /// Changes are collected for this long and published together.
  final Duration _delay;

  /// App use is published at most this often.
  static const Duration activeInterval = Duration(minutes: 10);

  String? _userId;
  DateTime? _lastActiveAt;
  DateTime? _lastCheckInAt;
  int? _checkInHour;
  List<HealthReading> _health = const [];
  List<DailyActivity> _activity = const [];
  List<ScreenTimeEntry> _screenTime = const [];
  SharedWatch? _watch;
  DateTime? _publishedActiveAt;
  List<ChatbotRecord> _chats = const [];
  List<Reminder> _reminderList = const [];
  List<ReminderOccurrence> _occurrences = const [];
  final List<StreamSubscription<void>> _subscriptions = [];
  Timer? _timer;

  /// The publish being written now, so removing the summary waits for it
  /// (otherwise the publish could put it back).
  Future<void>? _publishing;

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _stop();
    _userId = elderlyUserId;
    if (elderlyUserId == null || _repository == null) return;
    // The first value of each stream is what is already stored; later ones
    // are the user's own actions, which also count as using the app.
    _subscriptions
      ..add(
        _chatbot.watchHistory(elderlyUserId).skip(1).listen((records) {
          _chats = records;
          _changed();
        }),
      )
      ..add(
        _reminders.watchReminders(elderlyUserId).listen((list) {
          _reminderList = list;
          _schedule();
        }),
      )
      ..add(
        _reminders.watchOccurrences(elderlyUserId).skip(1).listen((list) {
          _occurrences = list;
          _changed();
        }),
      );
    _chats = _chatbot.historyFor(elderlyUserId);
    unawaited(
      _reminders.watchOccurrences(elderlyUserId).first.then((list) {
        _occurrences = list;
      }),
    );
    markActive();
  }

  /// The user opened or is using the app.
  void markActive() {
    final now = _clock();
    _lastActiveAt = now;
    final last = _publishedActiveAt;
    if (last == null || now.difference(last) >= activeInterval) _schedule();
  }

  /// The daily check-in: when the user last pressed "I'm OK" and the hour
  /// they check in by (`null` when it is off). Published with the summary.
  void updateCheckIn({DateTime? lastCheckInAt, int? checkInHour}) {
    final changed =
        lastCheckInAt != _lastCheckInAt || checkInHour != _checkInHour;
    _lastCheckInAt = lastCheckInAt;
    _checkInHour = checkInHour;
    if (changed) _schedule();
  }

  /// Steps, sleep and calories of the last week, published with the
  /// summary.
  void updateActivity(List<DailyActivity> week) {
    _activity = week;
    _schedule();
  }

  /// The linked smart watch's latest readings (heart rate, blood oxygen,
  /// sleep), published with the summary; `null` when there are none.
  void updateWatch(SharedWatch? watch) {
    _watch = watch;
    _schedule();
  }

  /// Screen time of the last week, published with the summary.
  void updateScreenTime(List<ScreenTimeEntry> week) {
    _screenTime = week;
    _schedule();
  }

  /// The summary as it stands now, for the elderly user's own report.
  /// `null` before an elderly user is signed in.
  WellbeingSummary? currentSummary() {
    final userId = _userId;
    if (userId == null) return null;
    return _build(userId);
  }

  WellbeingSummary _build(String userId) => WellbeingSummary.build(
    elderlyUserId: userId,
    now: _clock(),
    lastActiveAt: _lastActiveAt,
    lastCheckInAt: _lastCheckInAt,
    checkInHour: _checkInHour,
    healthReadings: _health,
    activity: _activity,
    screenTime: _screenTime,
    watch: _watch,
    chatbotRecords: _chats,
    reminders: _reminderList,
    occurrences: _occurrences,
  );

  /// Recent health readings, published with the summary.
  void updateHealth(List<HealthReading> recent) {
    _health = recent;
    _schedule();
  }

  /// A chat or reminder action: new information, and app use.
  void _changed() {
    _lastActiveAt = _clock();
    _schedule();
  }

  /// Sharing was switched on or off for a caregiver. Off for the last one:
  /// the stored summary is removed, also one published before the app was
  /// last opened, and only after a publish still being written.
  void sharingChanged() {
    if (_isSharing()) {
      _schedule();
      return;
    }
    _timer?.cancel();
    final userId = _userId;
    final repository = _repository;
    if (userId == null || repository == null) return;
    final pending = _publishing;
    unawaited(
      _safely(() async {
        if (pending != null) await pending;
        // Turned back on meanwhile: keep it.
        if (_isSharing() && _userId == userId) return;
        await repository.remove(userId);
      }),
    );
  }

  void _schedule() {
    if (_userId == null || _repository == null || !_isSharing()) return;
    _timer?.cancel();
    _timer = Timer(_delay, () => unawaited(_publish()));
  }

  Future<void> _publish() async {
    final userId = _userId;
    final repository = _repository;
    if (userId == null || repository == null || !_isSharing()) return;
    final summary = _build(userId);
    final write = _safely(() => repository.publish(summary));
    _publishing = write;
    await write;
    if (identical(_publishing, write)) _publishing = null;
    _publishedActiveAt = _lastActiveAt;
  }

  Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      // Firestore retries queued writes; a later change publishes again.
      debugPrint('Well-being summary not shared: $e');
    }
  }

  void _stop() {
    _timer?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
    _chats = const [];
    _reminderList = const [];
    _occurrences = const [];
    _lastActiveAt = null;
    _publishedActiveAt = null;
    // Everything about the previous account, so none of it reaches the
    // next one's summary or report before their own figures arrive.
    _lastCheckInAt = null;
    _checkInHour = null;
    _health = const [];
    _activity = const [];
    _screenTime = const [];
    _watch = null;
  }

  void dispose() => _stop();
}
