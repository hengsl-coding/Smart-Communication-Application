import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import 'package:smart_communication_app/Data_layer/service/Live Update Service/live_update.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/form_validators.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting());
  late FakeLocalNotificationsExternal notifications;
  late NotificationService notificationService;
  late ReminderRepository repository;
  late DateTime now;
  late ReminderViewModel viewModel;

  // Daily 09:00 medication reminder that started on 1 Jan 2030.
  final daily = buildReminder(
    start: DateTime(2030, 1, 1, 9),
    recurrence: ReminderRecurrence.daily,
  );

  setUp(() async {
    notifications = FakeLocalNotificationsExternal();
    notificationService = NotificationService(notifications);
    await notificationService.initialise();
    repository = ReminderRepository(
      await createTestDatabase(),
      notificationService,
    );
    now = DateTime(2030, 1, 10, 9, 30);
    viewModel = ReminderViewModel(
      repository,
      notificationService,
      () => lookupAppLocalizations(const Locale('en')),
      clock: () => now,
    );
  });

  tearDown(() => viewModel.dispose());

  Future<void> attachWith(List<Reminder> reminders) async {
    for (final r in reminders) {
      await repository.saveReminder(r, viewModel.notificationContentFor(r));
    }
    viewModel.attachUser('elder-1');
    await settle();
  }

  test('a rung but unanswered reminder is due; next is tomorrow', () async {
    await attachWith([daily]);

    final due = viewModel.dueNow.single;
    expect(due.scheduledAt, DateTime(2030, 1, 10, 9));
    expect(due.status, OccurrenceStatus.pending);
    expect(viewModel.nextUpcoming!.scheduledAt, DateTime(2030, 1, 11, 9));
  });

  test('Taken removes it from Due now', () async {
    await attachWith([daily]);
    expect(await viewModel.markDone(viewModel.dueNow.single), isNull);
    await settle();
    expect(viewModel.dueNow, isEmpty);
    expect(viewModel.latestSlotOf(daily)!.status, OccurrenceStatus.taken);
  });

  test('a snoozed reminder returns to Due now when the snooze ends', () async {
    await attachWith([daily]);
    await viewModel.snooze(viewModel.dueNow.single);
    await settle();
    expect(viewModel.dueNow, isEmpty);

    now = now.add(const Duration(minutes: 11));
    expect(viewModel.dueNow.single.status, OccurrenceStatus.snoozed);
  });

  test('reminders older than the due window are not shown as due', () async {
    now = DateTime(2030, 1, 10, 22);
    await attachWith([daily]);
    expect(viewModel.dueNow, isEmpty);
  });

  test('the countdown notification follows the next reminder', () async {
    final live = FakeLiveUpdatesExternal();
    viewModel.dispose();
    viewModel = ReminderViewModel(
      repository,
      notificationService,
      () => lookupAppLocalizations(const Locale('en')),
      clock: () => now,
      liveUpdates: LiveUpdateService(live),
    );
    await attachWith([daily]);
    // Tomorrow 09:00, shown from 08:45 (Android posts it then by itself).
    final (title, text, startAt, dueAt) = live.shown.single;
    expect(title, daily.title);
    expect(text, 'Medication');
    expect(dueAt, DateTime(2030, 1, 11, 9));
    expect(startAt, DateTime(2030, 1, 11, 8, 45));

    // Unchanged: not posted again.
    viewModel.notifyListeners();
    await settle();
    expect(live.shown, hasLength(1));

    // Signing out removes it.
    viewModel.attachUser(null);
    await settle();
    expect(live.cancels, greaterThan(0));
  });

  test('notification text uses the medication wording', () {
    final content = viewModel.notificationContentFor(
      buildReminder(start: daily.startDateTime, details: '1 tablet'),
    );
    expect(content.body, 'Medication • 1 tablet');
    expect(content.doneActionLabel, 'Taken');
    expect(content.snoozeActionLabel, 'Snooze 10 min');
  });

  test('tapping a notification opens that reminder', () async {
    await attachWith([daily]);
    notifications.tap(
      NotificationTap(payload: notifications.scheduled.values.single.payload),
    );
    await settle();

    final alert = viewModel.takePendingAlert()!;
    expect(alert.reminder.reminderId, daily.reminderId);
    expect(alert.scheduledAt, DateTime(2030, 1, 10, 9));
    expect(viewModel.takePendingAlert(), isNull);
  });

  test('the Taken button on a notification records it directly', () async {
    await attachWith([daily]);
    notifications.tap(
      NotificationTap(
        payload: notifications.scheduled.values.single.payload,
        actionId: NotificationService.doneActionId,
      ),
    );
    await settle();
    expect(viewModel.pendingAlert, isNull);
    expect(viewModel.dueNow, isEmpty);
  });

  group('ReminderFormViewModel', () {
    ReminderFormViewModel form({Reminder? existing}) => ReminderFormViewModel(
      reminderRepository: repository,
      contentFor: viewModel.notificationContentFor,
      elderlyUserId: 'elder-1',
      defaultReadAloud: true,
      existing: existing,
      clock: () => now,
    );

    test('requires a title and a future time for one-time reminders', () {
      final vm = form()
        ..setRecurrence(ReminderRecurrence.once)
        ..setDate(DateTime(2030, 1, 10))
        ..setTime(8, 0);
      expect(vm.titleError, FieldError.required);
      expect(vm.dateTimeError, FieldError.pastDateTime);

      vm.setRecurrence(ReminderRecurrence.daily);
      expect(vm.dateTimeError, isNull);
    });

    test('saving stores and schedules the reminder', () async {
      final vm = form()
        ..title = 'Doctor visit'
        ..setCategory(ReminderCategory.appointment)
        ..setRecurrence(ReminderRecurrence.once)
        ..setDate(DateTime(2030, 2, 1))
        ..setTime(10, 15);
      expect(await vm.save(), isTrue);

      final saved = (await repository.getReminders('elder-1')).single;
      expect(saved.title, 'Doctor visit');
      expect(saved.startDateTime, DateTime(2030, 2, 1, 10, 15));
      expect(
        notifications.scheduled[saved.mainNotificationId]!.actionLabels.first,
        'Done',
      );
    });

    test('an appointment can remind the user when to leave; turning it off '
        'or deleting cancels it', () async {
      final vm = form()
        ..title = 'Clinic'
        ..setCategory(ReminderCategory.appointment)
        ..setRecurrence(ReminderRecurrence.once)
        ..setDate(DateTime(2030, 2, 1))
        ..setTime(10, 30)
        ..setLeaveMinutes(45);
      expect(await vm.save(), isTrue);

      final saved = (await repository.getReminders('elder-1')).single;
      expect(saved.leaveMinutesBefore, 45);
      final leave = notifications.scheduled[saved.leaveNotificationId]!;
      expect(leave.at, DateTime(2030, 2, 1, 9, 45));
      expect(leave.title, 'Time to leave for Clinic');
      expect(leave.body, startsWith('Your appointment is at 10:30'));
      expect(leave.actionLabels, isEmpty, reason: 'no Taken / Snooze');
      // Tapping it only opens the app.
      expect(
        ReminderRepository.decodeTap(
          NotificationTap(payload: leave.payload, actionId: null),
        ),
        isNull,
      );

      // Off again: cancelled.
      final edit = form(existing: saved)..setLeaveMinutes(null);
      expect(await edit.save(), isTrue);
      expect(notifications.scheduled[saved.leaveNotificationId], isNull);
      expect(
        (await repository.getReminders('elder-1')).single.leaveMinutesBefore,
        isNull,
      );

      // Medicines never get one, and deleting cancels it.
      final pill = form()
        ..title = 'Metformin'
        ..setLeaveMinutes(30);
      expect(await pill.save(), isTrue);
      final pillSaved = (await repository.getReminders('elder-1'))
          .firstWhere((r) => r.title == 'Metformin');
      expect(pillSaved.leaveMinutesBefore, isNull);

      final again = form(existing: saved)..setLeaveMinutes(15);
      expect(await again.save(), isTrue);
      final withLeave = (await repository.getReminders('elder-1'))
          .firstWhere((r) => r.title == 'Clinic');
      expect(notifications.scheduled[withLeave.leaveNotificationId], isNotNull);
      await repository.deleteReminder(withLeave);
      expect(notifications.scheduled[withLeave.leaveNotificationId], isNull);
    });

    test('editing keeps the reminder id and notification id', () async {
      await repository.saveReminder(
        daily,
        viewModel.notificationContentFor(daily),
      );
      final vm = form(existing: daily)..setTime(20, 0);
      expect(await vm.save(), isTrue);

      final saved = (await repository.getReminders('elder-1')).single;
      expect(saved.reminderId, daily.reminderId);
      expect(saved.notificationId, daily.notificationId);
      expect(saved.startDateTime.hour, 20);
    });
  });
}
