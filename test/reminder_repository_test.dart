import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';

import 'fakes.dart';
import 'test_helpers.dart';

const content = NotificationContent(
  title: 'Blood pressure pill',
  body: 'Medication',
  doneActionLabel: 'Taken',
  snoozeActionLabel: 'Snooze 10 min',
);

void main() {
  late FakeLocalNotificationsExternal notifications;
  late ReminderRepository repository;
  final future = DateTime(2030, 1, 7, 8, 30);

  setUp(() async {
    notifications = FakeLocalNotificationsExternal();
    repository = ReminderRepository(
      await createTestDatabase(),
      NotificationService(notifications),
    );
  });

  test(
    'saving schedules a notification with Taken and Snooze actions',
    () async {
      final reminder = buildReminder(
        start: future,
        recurrence: ReminderRecurrence.daily,
        notificationId: 3,
      );
      await repository.saveReminder(reminder, content);

      final scheduled = notifications.scheduled[reminder.mainNotificationId]!;
      expect(scheduled.at, future);
      expect(scheduled.repeat, NotificationRepeat.daily);
      expect(scheduled.actionLabels, ['Taken', 'Snooze 10 min']);
      expect(jsonDecode(scheduled.payload), {'reminderId': 'r1'});
      expect(await repository.getReminders('elder-1'), hasLength(1));
    },
  );

  test('another account on this phone: only its own reminders ring', () async {
    final mine = buildReminder(
      start: future,
      recurrence: ReminderRecurrence.daily,
      notificationId: 3,
    );
    final theirs = buildReminder(
      id: 'r2',
      elderlyUserId: 'elder-2',
      start: future,
      recurrence: ReminderRecurrence.daily,
      notificationId: 9,
    );
    await repository.saveReminder(mine, content);
    await repository.saveReminder(theirs, content);

    // elder-1 signs in: elder-2's reminder no longer rings here.
    await repository.cancelOtherUsers('elder-1');
    expect(notifications.scheduled.containsKey(theirs.mainNotificationId), isFalse);
    expect(notifications.scheduled.containsKey(mine.mainNotificationId), isTrue);

    // Signed out: none ring.
    await repository.cancelOtherUsers(null);
    expect(notifications.scheduled.containsKey(mine.mainNotificationId), isFalse);
  });

  test('editing replaces the notification; deleting cancels it', () async {
    final reminder = buildReminder(start: future);
    await repository.saveReminder(reminder, content);

    final later = future.add(const Duration(hours: 2));
    await repository.saveReminder(
      reminder.copyWith(startDateTime: later),
      content,
    );
    expect(notifications.scheduled[reminder.mainNotificationId]!.at, later);
    expect(await repository.getReminders('elder-1'), hasLength(1));

    await repository.deleteReminder(reminder);
    expect(notifications.scheduled, isEmpty);
    expect(await repository.getReminders('elder-1'), isEmpty);
  });

  test(
    'inactive or past one-time reminders are stored but not scheduled',
    () async {
      await repository.saveReminder(
        buildReminder(id: 'off', start: future, isActive: false),
        content,
      );
      await repository.saveReminder(
        buildReminder(id: 'past', start: DateTime(2020), notificationId: 2),
        content,
      );
      expect(notifications.scheduled, isEmpty);
      expect(await repository.getReminders('elder-1'), hasLength(2));
    },
  );

  test('a scheduling failure stores nothing', () async {
    notifications.failSchedule = true;
    await expectLater(
      repository.saveReminder(buildReminder(start: future), content),
      throwsA(
        isA<ReminderException>().having(
          (e) => e.error,
          'error',
          ReminderError.scheduleFailed,
        ),
      ),
    );
    expect(await repository.getReminders('elder-1'), isEmpty);
  });

  test('snooze schedules a one-off notification for that occurrence', () async {
    final reminder = buildReminder(start: future, snoozeMinutes: 15);
    await repository.saveReminder(reminder, content);
    final now = future.add(const Duration(minutes: 2));

    final occurrence = await repository.snooze(
      reminder,
      future,
      content,
      now: now,
    );

    expect(occurrence.status, OccurrenceStatus.snoozed);
    expect(occurrence.snoozedUntil, now.add(const Duration(minutes: 15)));
    final snoozed = notifications.scheduled[reminder.snoozeNotificationId]!;
    expect(snoozed.at, occurrence.snoozedUntil);
    expect(snoozed.repeat, NotificationRepeat.none);

    final tap = ReminderRepository.decodeTap(
      NotificationTap(payload: snoozed.payload),
    )!;
    expect(tap.reminderId, 'r1');
    expect(tap.scheduledAt, future);
  });

  test('marking done records Taken once and cancels the snooze', () async {
    final reminder = buildReminder(start: future);
    await repository.saveReminder(reminder, content);
    await repository.snooze(reminder, future, content, now: future);
    await repository.recordDone(reminder, future, now: future);
    await repository.recordDone(reminder, future, now: future);

    expect(
      notifications.scheduled.containsKey(reminder.snoozeNotificationId),
      isFalse,
    );
    final occurrences = await repository.watchOccurrences('elder-1').first;
    expect(occurrences.single.status, OccurrenceStatus.taken);
  });

  test('appointments and tasks are recorded as Completed', () async {
    final reminder = buildReminder(
      start: future,
      category: ReminderCategory.appointment,
    );
    final occurrence = await repository.recordDone(
      reminder,
      future,
      now: future,
    );
    expect(occurrence.status, OccurrenceStatus.completed);
  });

  test('allocates increasing notification ids', () async {
    expect(await repository.allocateNotificationId(), 1);
    expect(await repository.allocateNotificationId(), 2);
  });
}
