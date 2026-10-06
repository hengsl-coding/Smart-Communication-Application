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
