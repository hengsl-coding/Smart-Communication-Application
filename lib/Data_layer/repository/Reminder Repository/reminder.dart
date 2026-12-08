import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../service/Local Database Service/local_database.dart';
import '../../service/Notification Service/notification.dart';
import 'reminder_model.dart';
import 'reminder_occurrence.dart';
import 'reminder_schedule.dart';

enum ReminderError { scheduleFailed, notFound, snoozeUnavailable }

class ReminderException implements Exception {
  const ReminderException(this.error);

  final ReminderError error;

  @override
  String toString() => 'ReminderException($error)';
}

/// Identifies one activation of a reminder carried in a notification tap.
class ReminderTapTarget {
  const ReminderTapTarget({
    required this.reminderId,
    this.scheduledAt,
    this.actionId,
  });

  final String reminderId;

  /// Set for snoozed notifications; repeating notifications carry only the
  /// reminder id and resolve to the most recent scheduled time.
  final DateTime? scheduledAt;
  final String? actionId;
}

/// Medication, appointment and daily-task reminders (UC-03).
///
/// Keeps stored reminders and their local notifications consistent (Chapter
/// 4, Table 4.2.6.1): every active reminder with a future time has a
/// scheduled notification, editing replaces it and deleting cancels it.
class ReminderRepository {
  final LocalDatabaseService localDatabaseService;
  final NotificationService notificationService;

  ReminderRepository(this.localDatabaseService, this.notificationService);

  static const String _remindersCollection = 'reminders';
  static const String _occurrencesCollection = 'reminder_occurrences';
  static const String _notificationCounterKey = 'next_notification_id';

  Stream<List<Reminder>> watchReminders(String elderlyUserId) async* {
    yield _remindersFor(elderlyUserId);
    yield* localDatabaseService
        .collectionChanges(_remindersCollection)
        .map((_) => _remindersFor(elderlyUserId));
  }

  Stream<List<ReminderOccurrence>> watchOccurrences(
    String elderlyUserId,
  ) async* {
    yield _occurrencesFor(elderlyUserId);
    yield* localDatabaseService
        .collectionChanges(_occurrencesCollection)
        .map((_) => _occurrencesFor(elderlyUserId));
  }

  Future<List<Reminder>> getReminders(String elderlyUserId) async =>
      _remindersFor(elderlyUserId);

  /// Reserves a notification id for a new reminder.
  /// Reminders restored from the cloud keep the notification ids allocated
  /// on another phone; new ids must not reuse them.
  Future<void> _keepCounterAboveExistingIds() async {
    final highest = _readReminders().fold(
      0,
      (highest, r) => math.max(highest, r.notificationId),
    );
    final next =
        int.tryParse(
          localDatabaseService.getValue(_notificationCounterKey) ?? '',
        ) ??
        1;
    if (next <= highest) {
      await localDatabaseService.setValue(
        _notificationCounterKey,
        '${highest + 1}',
      );
    }
  }

  Future<int> allocateNotificationId() async {
    final next =
        int.tryParse(
          localDatabaseService.getValue(_notificationCounterKey) ?? '',
        ) ??
        1;
    await localDatabaseService.setValue(_notificationCounterKey, '${next + 1}');
    return next;
  }

  /// Schedules then stores [reminder]. If scheduling fails nothing is stored
  /// and [ReminderError.scheduleFailed] is thrown so the user can retry.
  Future<Reminder> saveReminder(
    Reminder reminder,
    NotificationContent content,
  ) async {
    await _schedule(reminder, content);
    await localDatabaseService.setCollection(_remindersCollection, [
      for (final r in _readReminders())
        if (r.reminderId != reminder.reminderId) r.toMap(),
      reminder.toMap(),
    ]);
    return reminder;
  }

  /// Cancels the notifications of every reminder that is not
  /// [elderlyUserId]'s (all of them when `null`): after signing out, or
  /// another account signing in on this phone, nobody else's reminders
  /// ring here.
  Future<void> cancelOtherUsers(String? elderlyUserId) async {
    for (final r in _readReminders()) {
      if (r.elderlyUserId == elderlyUserId) continue;
      try {
        await notificationService.cancel(r.mainNotificationId);
        await notificationService.cancel(r.snoozeNotificationId);
        await notificationService.cancel(r.leaveNotificationId);
      } on Exception catch (e) {
        debugPrint('Reminder notification not cancelled: $e');
      }
    }
  }

  Future<void> deleteReminder(Reminder reminder) async {
    await notificationService.cancel(reminder.mainNotificationId);
    await notificationService.cancel(reminder.snoozeNotificationId);
    await notificationService.cancel(reminder.leaveNotificationId);
    await localDatabaseService.setCollection(_remindersCollection, [
      for (final r in _readReminders())
        if (r.reminderId != reminder.reminderId) r.toMap(),
    ]);
    await localDatabaseService.setCollection(_occurrencesCollection, [
      for (final o in _readOccurrences())
        if (o.reminderId != reminder.reminderId) o.toMap(),
    ]);
  }

  static const String _pendingDosesKey = 'pending_dose_stock';

  /// Doses marked Taken whose medicine stock has not been taken off yet
  /// (by occurrence id). Saved before the dose is marked Taken and cleared
  /// once the stock is updated, so an interruption between the two (the
  /// app closed, a failed write) is finished on the next try.
  Set<String> pendingDoses() {
    final raw = localDatabaseService.getValue(_pendingDosesKey);
    return raw == null ? {} : (jsonDecode(raw) as List).cast<String>().toSet();
  }

  Future<void> setDosePending(String occurrenceId, bool pending) {
    final doses = pendingDoses();
    pending ? doses.add(occurrenceId) : doses.remove(occurrenceId);
    return localDatabaseService.setValue(
      _pendingDosesKey,
      jsonEncode(doses.toList()),
    );
  }

  /// Whether the occurrence at [scheduledAt] is already Taken or Completed.
  bool isDone(Reminder reminder, DateTime scheduledAt) {
    final id = ReminderOccurrence.idFor(reminder.reminderId, scheduledAt);
    return _readOccurrences().any((o) => o.occurrenceId == id && o.isDone);
  }

  /// Marks one occurrence Taken or Completed and cancels any pending snooze.
  Future<ReminderOccurrence> recordDone(
    Reminder reminder,
    DateTime scheduledAt, {
    required DateTime now,
  }) async {
    await notificationService.cancel(reminder.snoozeNotificationId);
    return _saveOccurrence(
      reminder,
      scheduledAt,
      reminder.isMedication
          ? OccurrenceStatus.taken
          : OccurrenceStatus.completed,
      actedAt: now,
    );
  }

  /// Snoozes one occurrence by the reminder's snooze duration (FR3.10).
  Future<ReminderOccurrence> snooze(
    Reminder reminder,
    DateTime scheduledAt,
    NotificationContent content, {
    required DateTime now,
  }) async {
    final until = now.add(Duration(minutes: reminder.snoozeMinutes));
    try {
      await notificationService.schedule(
        id: reminder.snoozeNotificationId,
        at: until,
        repeat: NotificationRepeat.none,
        content: content,
        payload: _payload(reminder.reminderId, scheduledAt: scheduledAt),
      );
    } on Exception {
      throw const ReminderException(ReminderError.scheduleFailed);
    }
    return _saveOccurrence(
      reminder,
      scheduledAt,
      OccurrenceStatus.snoozed,
      actedAt: now,
      snoozedUntil: until,
    );
  }

  /// Re-applies every stored reminder's notification, e.g. after signing in
  /// or changing the app language. Returns how many failed to schedule.
  Future<int> rescheduleAll(
    String elderlyUserId,
    NotificationContent Function(Reminder reminder) contentFor,
  ) async {
    await _keepCounterAboveExistingIds();
    var failures = 0;
    for (final reminder in _remindersFor(elderlyUserId)) {
      try {
        await _schedule(reminder, contentFor(reminder));
      } on ReminderException {
        failures++;
      }
    }
    return failures;
  }

  /// Decodes a notification payload created by this repository.
  static ReminderTapTarget? decodeTap(NotificationTap tap) {
    final payload = tap.payload;
    if (payload == null) return null;
    try {
      final map = jsonDecode(payload) as Map<String, dynamic>;
      // "Time to leave" and other notices only open the app.
      if (map['reminderId'] is! String) return null;
      final scheduledMs = map['scheduledAt'] as int?;
      return ReminderTapTarget(
        reminderId: map['reminderId'] as String,
        scheduledAt: scheduledMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(scheduledMs),
        actionId: tap.actionId,
      );
    } on FormatException {
      return null;
    }
  }

  /// Schedules [reminder]'s notification. Scheduling with the same id
  /// replaces the old one only when it succeeds, so a failed edit keeps
  /// the previous alarm; it is cancelled only when nothing should ring.
  Future<void> _schedule(Reminder reminder, NotificationContent content) async {
    try {
      final next = ReminderSchedule.nextAfter(reminder, DateTime.now());
      if (!reminder.isActive || next == null) {
        await notificationService.cancel(reminder.mainNotificationId);
        return;
      }
      await notificationService.schedule(
        id: reminder.mainNotificationId,
        at: next,
        repeat: switch (reminder.recurrence) {
          ReminderRecurrence.once => NotificationRepeat.none,
          ReminderRecurrence.daily => NotificationRepeat.daily,
          ReminderRecurrence.weekly => NotificationRepeat.weekly,
        },
        content: content,
        payload: _payload(reminder.reminderId),
      );
    } on Exception {
      throw const ReminderException(ReminderError.scheduleFailed);
    }
    await _scheduleLeave(reminder, content);
  }

  /// The "time to leave" notification before an appointment.
  Future<void> _scheduleLeave(
    Reminder reminder,
    NotificationContent content,
  ) async {
    try {
      final leave = reminder.leaveReminder;
      final title = content.leaveTitle;
      final body = content.leaveBody;
      final at = leave == null
          ? null
          : ReminderSchedule.nextAfter(leave, DateTime.now());
      if (!reminder.isActive || at == null || title == null) {
        await notificationService.cancel(reminder.leaveNotificationId);
        return;
      }
      await notificationService.scheduleNotice(
        id: reminder.leaveNotificationId,
        at: at,
        repeat: switch (reminder.recurrence) {
          ReminderRecurrence.once => NotificationRepeat.none,
          ReminderRecurrence.daily => NotificationRepeat.daily,
          ReminderRecurrence.weekly => NotificationRepeat.weekly,
        },
        title: title,
        body: body ?? '',
        payload: jsonEncode({'leaveFor': reminder.reminderId}),
      );
    } on Exception {
      throw const ReminderException(ReminderError.scheduleFailed);
    }
  }

  Future<ReminderOccurrence> _saveOccurrence(
    Reminder reminder,
    DateTime scheduledAt,
    OccurrenceStatus status, {
    required DateTime actedAt,
    DateTime? snoozedUntil,
  }) async {
    final occurrence = ReminderOccurrence(
      occurrenceId: ReminderOccurrence.idFor(reminder.reminderId, scheduledAt),
      reminderId: reminder.reminderId,
      elderlyUserId: reminder.elderlyUserId,
      scheduledAt: scheduledAt,
      status: status,
      actedAt: actedAt,
      snoozedUntil: snoozedUntil,
    );
    await localDatabaseService.setCollection(_occurrencesCollection, [
      for (final o in _readOccurrences())
        if (o.occurrenceId != occurrence.occurrenceId) o.toMap(),
      occurrence.toMap(),
    ]);
    return occurrence;
  }

  String _payload(String reminderId, {DateTime? scheduledAt}) => jsonEncode({
    'reminderId': reminderId,
    if (scheduledAt != null) 'scheduledAt': scheduledAt.millisecondsSinceEpoch,
  });

  List<Reminder> _remindersFor(String elderlyUserId) =>
      _readReminders().where((r) => r.elderlyUserId == elderlyUserId).toList();

  List<ReminderOccurrence> _occurrencesFor(String elderlyUserId) =>
      _readOccurrences()
          .where((o) => o.elderlyUserId == elderlyUserId)
          .toList();

  List<Reminder> _readReminders() => localDatabaseService
      .getCollection(_remindersCollection)
      .map(Reminder.fromMap)
      .toList();

  List<ReminderOccurrence> _readOccurrences() => localDatabaseService
      .getCollection(_occurrencesCollection)
      .map(ReminderOccurrence.fromMap)
      .toList();
}
