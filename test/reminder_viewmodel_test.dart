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

  test('a time already past when the reminder was made is not due', () async {
    // A daily 6 am task (e.g. a mis-heard "6.00pm") added at noon today.
    final made = DateTime(2030, 1, 10, 12);
    now = made.add(const Duration(minutes: 1));
    final sixAm = buildReminder(
      start: DateTime(2030, 1, 10, 6),
      recurrence: ReminderRecurrence.daily,
    );
    await attachWith([
      Reminder.fromMap({
        ...sixAm.toMap(),
        'createdAt': made.toIso8601String(),
        'updatedAt': made.toIso8601String(),
      }),
    ]);
    expect(viewModel.dueNow, isEmpty);
    expect(viewModel.nextUpcoming!.scheduledAt, DateTime(2030, 1, 11, 6));
  });

  test('notification buttons suit the kind of reminder', () async {
    final appointment = buildReminder(
      id: 'appt',
      title: 'See doctor',
      category: ReminderCategory.appointment,
      start: DateTime(2030, 1, 10, 18),
      notificationId: 2,
    );
    await attachWith([daily, appointment]);
    expect(notifications.scheduled[daily.mainNotificationId]!.actionLabels, [
      'Taken',
      'Snooze 10 min',
    ]);
    expect(
      notifications.scheduled[appointment.mainNotificationId]!.actionLabels,
      ["OK, I'm going", 'Remind me in 10 min'],
    );
  });

  test('more than 30 minutes late: no Snooze, and how late it is', () async {
    await attachWith([daily]);
    expect(viewModel.canSnooze(viewModel.dueNow.single), isFalse);
    now = DateTime(2030, 1, 10, 9, 29);
    expect(viewModel.canSnooze(viewModel.dueNow.single), isTrue);
    // 11:45: a missed dose, not something to put off.
    now = DateTime(2030, 1, 10, 11, 45);
    final slot = viewModel.dueNow.single;
    expect(viewModel.canSnooze(slot), isFalse);
    expect(viewModel.lateBy(slot), const Duration(hours: 2, minutes: 45));
    // "Snooze" on an old notification does nothing; it still waits.
    expect(await viewModel.snooze(slot), ReminderError.snoozeUnavailable);
    await settle();
    expect(viewModel.dueNow.single.status, OccurrenceStatus.pending);
  });

  test('Taken removes it from Due now', () async {
    await attachWith([daily]);
    expect(await viewModel.markDone(viewModel.dueNow.single), isNull);
    await settle();
    expect(viewModel.dueNow, isEmpty);
    expect(viewModel.latestSlotOf(daily)!.status, OccurrenceStatus.taken);
  });

  test('a snoozed reminder returns to Due now when the snooze ends', () async {
    now = DateTime(2030, 1, 10, 9, 29);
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

  test(
    'expired notification Snooze opens the reminder without snoozing',
    () async {
      now = DateTime(2030, 1, 10, 11, 45);
      await attachWith([daily]);
      notifications.tap(
        NotificationTap(
          payload: notifications.scheduled[daily.mainNotificationId]!.payload,
          actionId: NotificationService.snoozeActionId,
        ),
      );
      await settle();
      expect(
        viewModel.takePendingAlert()?.scheduledAt,
        DateTime(2030, 1, 10, 9),
      );
      expect(
        notifications.scheduled,
        isNot(contains(daily.snoozeNotificationId)),
      );
    },
  );

  test('Snooze cannot reopen an already taken occurrence', () async {
    now = DateTime(2030, 1, 10, 9, 10);
    await attachWith([daily]);
    final slot = viewModel.dueNow.single;
    await viewModel.markDone(slot);
    await settle();

    expect(await viewModel.snooze(slot), ReminderError.snoozeUnavailable);
    expect(viewModel.latestSlotOf(daily)!.status, OccurrenceStatus.taken);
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

  test('appointments on the calendar; everything else in the daily routine, '
      'with today\'s progress', () async {
    final doctor = buildReminder(
      id: 'doctor',
      title: 'See Dr Lim',
      category: ReminderCategory.appointment,
      start: DateTime(2030, 1, 15, 10),
      notificationId: 2,
    );
    final breakfast = buildReminder(
      id: 'breakfast',
      title: 'Breakfast',
      category: ReminderCategory.dailyTask,
      start: DateTime(2030, 1, 1, 8),
      recurrence: ReminderRecurrence.daily,
      notificationId: 3,
    ).copyWith(mealPhoto: true);
    final sleep = buildReminder(
      id: 'sleep',
      title: 'Sleep time',
      category: ReminderCategory.dailyTask,
      start: DateTime(2030, 1, 1, 22),
      recurrence: ReminderRecurrence.daily,
      notificationId: 4,
    );
    await attachWith([doctor, sleep, daily, breakfast]);

    // "Coming up" (top of Reminders, and the home screen): the doctor in 5
    // days; not within 3 days, and never a routine task.
    expect(
      viewModel.upcomingAppointments().single.scheduledAt,
      DateTime(2030, 1, 15, 10),
    );
    expect(viewModel.upcomingAppointments(days: 3), isEmpty);
    now = DateTime(2030, 1, 15, 11);
    expect(viewModel.upcomingAppointments(), isEmpty, reason: 'it is over');
    now = DateTime(2030, 1, 10, 9, 30);

    // The calendar shows the doctor only, on its day.
    expect(
      viewModel.appointmentsOn(DateTime(2030, 1, 15)).single.reminder.title,
      'See Dr Lim',
    );
    expect(viewModel.appointmentsOn(DateTime(2030, 1, 10)), isEmpty);

    // The routine is by time of day: breakfast 8, medicine 9, sleep 22.
    expect(
      [for (final r in viewModel.routine) r.title],
      ['Breakfast', 'Blood pressure pill', 'Sleep time'],
    );
    expect(viewModel.routineProgress, (done: 0, total: 3));
    await viewModel.markDone(viewModel.todaySlotOf(breakfast)!);
    await settle();
    expect(viewModel.routineProgress, (done: 1, total: 3));

    // The meal survives storage and its notification asks for a photo.
    final stored = (await repository.getReminders('elder-1'))
        .singleWhere((r) => r.reminderId == 'breakfast');
    expect(stored.mealPhoto, isTrue);
    expect(
      viewModel.notificationContentFor(stored).body,
      'Daily task • Open to take a photo of your meal',
    );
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
        "OK, I'm going",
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

    RoutinePreset presetOf(RoutineKind kind) =>
        ReminderFormViewModel.routinePresets.firstWhere((p) => p.kind == kind);

    test('medicine and appointments ring like an alarm; it can be changed, '
        'and snoozing keeps it', () async {
      // Medicine: an alarm by default, scheduled as one.
      final medicine = form()
        ..applyPreset(presetOf(RoutineKind.medicine), 'Take medicine');
      expect(medicine.alarm, isTrue);
      expect(await medicine.save(), isTrue);
      final saved = (await repository.getReminders('elder-1')).single;
      expect(saved.alarm, isTrue);
      expect(notifications.scheduled[saved.mainNotificationId]!.alarm, isTrue);

      // A walk is a quiet notification, unless turned on.
      final walk = form()
        ..applyPreset(presetOf(RoutineKind.walk), 'Go for a walk');
      expect(walk.alarm, isFalse);
      walk.setAlarm(true);
      expect(walk.alarm, isTrue);
      // The user's choice stays when the kind changes.
      walk.applyPreset(presetOf(RoutineKind.sleep), 'Sleep time');
      expect(walk.alarm, isTrue);

      // An appointment rings like an alarm; turned off, it does not.
      final doctor = form()
        ..title = 'See Dr Lim'
        ..setCategory(ReminderCategory.appointment)
        ..setRecurrence(ReminderRecurrence.once)
        ..setDate(DateTime(2030, 2, 1))
        ..setTime(10, 0);
      expect(doctor.alarm, isTrue);
      doctor.setAlarm(false);
      expect(await doctor.save(), isTrue);
      final appointment = (await repository.getReminders('elder-1'))
          .singleWhere((r) => r.title == 'See Dr Lim');
      expect(
        notifications.scheduled[appointment.mainNotificationId]!.alarm,
        isFalse,
      );

      // A snoozed alarm rings like an alarm again.
      await attachWith(const []);
      now = DateTime(2030, 1, 11, 8, 1);
      final slot = viewModel.slotFor(
        saved.reminderId,
        DateTime(2030, 1, 11, 8),
      );
      await viewModel.snooze(slot!);
      expect(
        notifications.scheduled[saved.snoozeNotificationId]!.alarm,
        isTrue,
      );

      // Saved before this setting: by kind.
      final old = saved.toMap()..remove('alarm');
      expect(Reminder.fromMap(old).alarm, isTrue);
      final oldTask = (old..['category'] = 'dailyTask');
      expect(Reminder.fromMap(oldTask).alarm, isFalse);
    });

    test('what the task is decides how it behaves', () async {
      // 09:30 now. Food follows the next meal: lunch at 12:30 today, and it
      // asks for a photo of the meal.
      final food = form()..applyPreset(presetOf(RoutineKind.food), 'Lunch');
      expect(food.nextMeal(), Meal.lunch);
      expect(food.title, 'Lunch');
      expect(food.category, ReminderCategory.dailyTask);
      expect(food.recurrence, ReminderRecurrence.daily);
      expect(food.mealPhoto, isTrue);
      expect(food.startDateTime, DateTime(2030, 1, 10, 12, 30));
      expect(await food.save(), isTrue);
      expect(
        (await repository.getReminders('elder-1')).single.mealPhoto,
        isTrue,
      );

      // After dinner time the next meal is breakfast.
      now = DateTime(2030, 1, 10, 20);
      expect(form().nextMeal(), Meal.breakfast);
      now = DateTime(2030, 1, 10, 9, 30);

      // Medicine is a medication (Taken, refills, missed alerts), renamed
      // or not, and never asks for a meal photo.
      final medicine = form()
        ..applyPreset(presetOf(RoutineKind.medicine), 'Take medicine')
        ..setTitle('Blood pressure pill');
      expect(medicine.category, ReminderCategory.medication);
      expect(medicine.preset?.kind, RoutineKind.medicine);
      expect(medicine.mealPhoto, isFalse);

      // Food changed to a walk: no photo any more.
      final changed = form()
        ..applyPreset(presetOf(RoutineKind.food), 'Lunch')
        ..applyPreset(presetOf(RoutineKind.walk), 'Go for a walk');
      expect(changed.mealPhoto, isFalse);
      expect(changed.startDateTime, DateTime(2030, 1, 10, 17));

      // Other keeps the time and leaves the name to the user.
      final other = form()
        ..setTime(15, 0)
        ..applyPreset(presetOf(RoutineKind.other), null);
      expect(other.category, ReminderCategory.dailyTask);
      expect(other.hour, 15);
      expect(other.title, '');
    });

    test('editing shows what the task is and only changes its kind', () async {
      final lunch = buildReminder(
        title: 'Lunch',
        category: ReminderCategory.dailyTask,
        start: DateTime(2030, 1, 1, 12, 30),
        recurrence: ReminderRecurrence.daily,
      ).copyWith(mealPhoto: true);
      final vm = form(existing: lunch);
      expect(vm.preset?.kind, RoutineKind.food);
      vm.applyPreset(presetOf(RoutineKind.medicine), 'Take medicine');
      expect(vm.category, ReminderCategory.medication);
      expect(vm.title, 'Lunch', reason: 'the name stays when editing');
      expect(vm.hour, 12);
      expect(form(existing: daily).preset?.kind, RoutineKind.medicine);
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
