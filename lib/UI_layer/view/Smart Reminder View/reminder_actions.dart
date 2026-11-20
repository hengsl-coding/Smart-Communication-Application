import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/haptics.dart';
import 'reminder_text.dart';

/// Reminder actions shared by the home screen, the list and the alert.
abstract final class ReminderActions {
  /// Marks the occurrence Taken / Done. Returns `true` on success.
  static Future<bool> markDone(BuildContext context, ReminderSlot slot) async {
    Haptics.confirm();
    final l10n = context.l10n;
    final error = await context.read<ReminderViewModel>().markDone(slot);
    if (!context.mounted) return error == null;
    if (error != null) {
      showAppSnackBar(context, error.message(l10n), isError: true);
      return false;
    }
    showAppSnackBar(
      context,
      slot.reminder.isMedication ? l10n.markedTaken : l10n.markedDone,
    );
    return true;
  }

  /// Snoozes the occurrence. Returns `true` on success.
  static Future<bool> snooze(BuildContext context, ReminderSlot slot) async {
    final l10n = context.l10n;
    final error = await context.read<ReminderViewModel>().snooze(slot);
    if (!context.mounted) return error == null;
    if (error != null) {
      showAppSnackBar(context, error.message(l10n), isError: true);
      return false;
    }
    showAppSnackBar(context, l10n.reminderSnoozed);
    return true;
  }

  static void readAloud(BuildContext context, ReminderSlot slot) {
    context.read<VoiceAssistanceViewModel>().speak(
      ReminderText.speech(context, slot.reminder, slot.scheduledAt),
      priority: SpeechPriority.reminder,
    );
  }
}
