import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_schedule.dart';

import 'test_helpers.dart';

void main() {
  final start = DateTime(2030, 1, 7, 8, 30); // Monday 08:30

  group('once', () {
    final reminder = buildReminder(start: start);

    test('rings only at its start time', () {
      expect(ReminderSchedule.nextAfter(reminder, DateTime(2030, 1, 7)), start);
      expect(
        ReminderSchedule.nextAfter(reminder, DateTime(2030, 1, 7, 9)),
        isNull,
      );
      expect(
        ReminderSchedule.latestAtOrBefore(reminder, DateTime(2030, 1, 7, 8)),
        isNull,
      );
      expect(ReminderSchedule.latestAtOrBefore(reminder, start), start);
    });
  });

  group('daily', () {
    final reminder = buildReminder(
      start: start,
      recurrence: ReminderRecurrence.daily,
    );

    test('next is later today, then tomorrow', () {
      expect(
        ReminderSchedule.nextAfter(reminder, DateTime(2030, 1, 9, 7)),
        DateTime(2030, 1, 9, 8, 30),
      );
      expect(
        ReminderSchedule.nextAfter(reminder, DateTime(2030, 1, 9, 8, 30)),
        DateTime(2030, 1, 10, 8, 30),
      );
    });

    test('latest is today if passed, otherwise yesterday', () {
      expect(
        ReminderSchedule.latestAtOrBefore(reminder, DateTime(2030, 1, 9, 9)),
        DateTime(2030, 1, 9, 8, 30),
      );
      expect(
        ReminderSchedule.latestAtOrBefore(reminder, DateTime(2030, 1, 9, 8)),
        DateTime(2030, 1, 8, 8, 30),
      );
    });

    test('nothing before the start date', () {
      expect(
        ReminderSchedule.nextAfter(reminder, DateTime(2029, 12, 1)),
        start,
      );
      expect(
        ReminderSchedule.latestAtOrBefore(reminder, DateTime(2029, 12, 1)),
        isNull,
      );
    });

    test('handles month and year boundaries', () {
      final lateNight = buildReminder(
        start: DateTime(2030, 12, 31, 23, 0),
        recurrence: ReminderRecurrence.daily,
      );
      expect(
        ReminderSchedule.nextAfter(lateNight, DateTime(2030, 12, 31, 23, 30)),
        DateTime(2031, 1, 1, 23, 0),
      );
    });
  });

  group('weekly', () {
    final reminder = buildReminder(
      start: start,
      recurrence: ReminderRecurrence.weekly,
    );

    test('repeats on the same weekday', () {
      expect(
        ReminderSchedule.nextAfter(reminder, DateTime(2030, 1, 9)),
        DateTime(2030, 1, 14, 8, 30),
      );
      expect(
        ReminderSchedule.latestAtOrBefore(reminder, DateTime(2030, 1, 20)),
        DateTime(2030, 1, 14, 8, 30),
      );
    });
  });

  group('on a calendar day', () {
    test('once: only its own day, at its time', () {
      final once = buildReminder(start: start);
      expect(ReminderSchedule.on(once, DateTime(2030, 1, 7)), start);
      expect(ReminderSchedule.on(once, DateTime(2030, 1, 8)), isNull);
      expect(ReminderSchedule.on(once, DateTime(2030, 1, 6)), isNull);
    });

    test('daily: every day from its first day', () {
      final daily = buildReminder(
        start: start,
        recurrence: ReminderRecurrence.daily,
      );
      expect(ReminderSchedule.on(daily, DateTime(2030, 1, 6)), isNull);
      expect(
        ReminderSchedule.on(daily, DateTime(2030, 3, 1, 23)),
        DateTime(2030, 3, 1, 8, 30),
      );
    });

    test('weekly: the same weekday only', () {
      final weekly = buildReminder(
        start: start,
        recurrence: ReminderRecurrence.weekly,
      );
      expect(
        ReminderSchedule.on(weekly, DateTime(2030, 1, 21)),
        DateTime(2030, 1, 21, 8, 30),
      );
      expect(ReminderSchedule.on(weekly, DateTime(2030, 1, 22)), isNull);
      expect(ReminderSchedule.on(weekly, DateTime(2029, 12, 31)), isNull);
    });
  });
}
