import 'reminder_model.dart';

/// Calculates when a reminder rings. Daily and weekly reminders ring at the
/// start time's hour and minute, from the start date onwards.
abstract final class ReminderSchedule {
  /// The first time strictly after [now], or `null` if it never rings again.
  static DateTime? nextAfter(Reminder reminder, DateTime now) {
    final start = reminder.startDateTime;
    final step = _stepDays(reminder.recurrence);
    if (step == null || now.isBefore(start)) {
      return start.isAfter(now) ? start : null;
    }
    final k = _periodsSinceStart(start, now, step);
    final candidate = _shift(start, k * step);
    return candidate.isAfter(now) ? candidate : _shift(start, (k + 1) * step);
  }

  /// The most recent time at or before [now], or `null` if it has not rung.
  static DateTime? latestAtOrBefore(Reminder reminder, DateTime now) {
    final start = reminder.startDateTime;
    if (start.isAfter(now)) return null;
    final step = _stepDays(reminder.recurrence);
    if (step == null) return start;
    final k = _periodsSinceStart(start, now, step);
    final candidate = _shift(start, k * step);
    return candidate.isAfter(now) ? _shift(start, (k - 1) * step) : candidate;
  }

  /// When the reminder rings on [day] (any time that day), or `null` if it
  /// does not ring then. Used by the calendar.
  static DateTime? on(Reminder reminder, DateTime day) {
    final start = reminder.startDateTime;
    final date = DateTime(day.year, day.month, day.day);
    final startDay = DateTime(start.year, start.month, start.day);
    if (date.isBefore(startDay)) return null;
    final step = _stepDays(reminder.recurrence);
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final rings = step == null ? days == 0 : days % step == 0;
    return rings ? _shift(start, days) : null;
  }

  static int? _stepDays(ReminderRecurrence recurrence) => switch (recurrence) {
    ReminderRecurrence.once => null,
    ReminderRecurrence.daily => 1,
    ReminderRecurrence.weekly => 7,
  };

  static int _periodsSinceStart(DateTime start, DateTime now, int step) {
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return days ~/ step;
  }

  static DateTime _shift(DateTime start, int days) => DateTime(
    start.year,
    start.month,
    start.day + days,
    start.hour,
    start.minute,
  );
}
