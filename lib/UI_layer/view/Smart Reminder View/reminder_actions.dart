import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import '../Daily Health View/health_tab.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/haptics.dart';
import 'reminder_text.dart';

/// Reminder actions shared by the home screen, the list and the alert.
abstract final class ReminderActions {
  /// Marks the occurrence Taken / Done. Returns `true` on success. A meal
  /// then offers a photo of the food for its calories ([askPhoto]).
  static Future<bool> markDone(
    BuildContext context,
    ReminderSlot slot, {
    bool askPhoto = true,
  }) async {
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
    if (askPhoto && canAskMealPhoto(context, slot)) {
      final take = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: const Icon(Icons.photo_camera_rounded, size: 40),
          title: Text(l10n.mealPhotoAsk),
          content: Text(l10n.mealPhotoAskBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l10n.mealPhotoLater),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialog, true),
              icon: const Icon(Icons.photo_camera_rounded),
              label: Text(l10n.mealPhotoButton),
            ),
          ],
        ),
      );
      if (take == true && context.mounted) {
        await takeFoodPhoto(context, fromCamera: true);
      }
    }
    return true;
  }

  /// Whether [slot] is a meal that can ask for a photo (Gemini is set up).
  static bool canAskMealPhoto(BuildContext context, ReminderSlot slot) =>
      slot.reminder.mealPhoto &&
      (context.read<DailyHealthViewModel?>()?.canEstimateFood ?? false);

  /// "Take a photo of my meal": the calories go to the Health tab, and the
  /// meal is marked Done once they are saved.
  static Future<bool> mealPhoto(BuildContext context, ReminderSlot slot) async {
    final saved = await takeFoodPhoto(context, fromCamera: true);
    if (!saved || !context.mounted) return false;
    return markDone(context, slot, askPhoto: false);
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
