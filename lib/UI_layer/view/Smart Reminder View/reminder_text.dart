import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';

/// Localised wording, icons and colours for reminders.
abstract final class ReminderText {
  static String time(BuildContext context, DateTime dateTime) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(dateTime),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  static String date(BuildContext context, DateTime dateTime) =>
      DateFormat.yMMMEd(_locale(context)).format(dateTime);

  /// "Today, 8:00 PM", "Tomorrow, 8:00 PM" or "Mon, 12 Oct 2026 8:00 PM".
  static String when(BuildContext context, DateTime dateTime) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final clock = time(context, dateTime);
    return switch (day.difference(today).inDays) {
      0 => l10n.todayAt(clock),
      1 => l10n.tomorrowAt(clock),
      _ => '${date(context, dateTime)} $clock',
    };
  }

  static String schedule(BuildContext context, Reminder reminder) {
    final l10n = context.l10n;
    final start = reminder.startDateTime;
    final clock = time(context, start);
    return switch (reminder.recurrence) {
      ReminderRecurrence.once => l10n.scheduleOnce(date(context, start), clock),
      ReminderRecurrence.daily => l10n.scheduleDaily(clock),
      ReminderRecurrence.weekly => l10n.scheduleWeekly(
        DateFormat.EEEE(_locale(context)).format(start),
        clock,
      ),
    };
  }

  /// Spoken form, e.g. "Medication reminder: Blood pressure pill, at
  /// 8:00 PM. 1 tablet after breakfast".
  static String speech(BuildContext context, Reminder reminder, DateTime at) {
    final l10n = context.l10n;
    final sentence = l10n.reminderSpeech(
      reminder.category.label(l10n),
      reminder.title,
      time(context, at),
    );
    final details = reminder.details?.trim();
    return details == null || details.isEmpty ? sentence : '$sentence $details';
  }

  static String status(BuildContext context, ReminderSlot slot) {
    final l10n = context.l10n;
    return switch (slot.status) {
      OccurrenceStatus.pending => l10n.statusPending,
      OccurrenceStatus.taken => l10n.statusTaken,
      OccurrenceStatus.completed => l10n.statusCompleted,
      OccurrenceStatus.snoozed => l10n.statusSnoozedUntil(
        time(context, slot.occurrence?.snoozedUntil ?? slot.scheduledAt),
      ),
    };
  }

  /// "2 h 45 min late" (or "40 min late").
  static String late(BuildContext context, Duration late) {
    final l10n = context.l10n;
    final hours = late.inHours;
    final minutes = late.inMinutes % 60;
    return l10n.reminderLate(
      hours == 0
          ? l10n.minutesLabel(minutes)
          : minutes == 0
          ? l10n.hoursLabel(hours)
          : '${l10n.hoursLabel(hours)} ${l10n.minutesLabel(minutes)}',
    );
  }

  /// "Taken" for medicine, "OK, I'm going" for an appointment, "Done"
  /// for a daily task.
  static String doneLabel(BuildContext context, Reminder reminder) =>
      switch (reminder.category) {
        ReminderCategory.medication => context.l10n.takenButton,
        ReminderCategory.appointment => context.l10n.appointmentGoingButton,
        ReminderCategory.dailyTask => context.l10n.completedButton,
      };

  /// "Snooze 10 min", or "Remind me in 10 min" for an appointment.
  static String snoozeLabel(BuildContext context, Reminder reminder) =>
      reminder.category == ReminderCategory.appointment
      ? context.l10n.appointmentLaterButton(reminder.snoozeMinutes)
      : context.l10n.snoozeButton(reminder.snoozeMinutes);

  static IconData icon(ReminderCategory category) => switch (category) {
    ReminderCategory.medication => Icons.medication,
    ReminderCategory.appointment => Icons.event,
    ReminderCategory.dailyTask => Icons.task_alt,
  };

  static Color color(ReminderCategory category) => switch (category) {
    ReminderCategory.medication => const Color(0xFFAD1457),
    ReminderCategory.appointment => const Color(0xFF1565C0),
    ReminderCategory.dailyTask => const Color(0xFF2E7D32),
  };

  static String _locale(BuildContext context) =>
      Localizations.localeOf(context).toLanguageTag();
}
