import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../reminder_actions.dart';
import '../reminder_alert_view.dart';
import '../reminder_text.dart';

/// A reminder that has rung and still needs an answer, with large
/// Taken / Done, Snooze and Read aloud buttons.
class DueReminderCard extends StatelessWidget {
  const DueReminderCard({super.key, required this.slot});

  final ReminderSlot slot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reminder = slot.reminder;
    final color = ReminderText.color(reminder.category);
    final textTheme = Theme.of(context).textTheme;
    final reminders = context.watch<ReminderViewModel>();
    final canSnooze = reminders.canSnooze(slot);

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color, width: 3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openReminderAlert(context, slot),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    ReminderText.icon(reminder.category),
                    color: color,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(reminder.title, style: textTheme.titleMedium),
                  ),
                  IconButton(
                    iconSize: 32,
                    tooltip: l10n.readAloudButton,
                    icon: const Icon(Icons.volume_up),
                    onPressed: () => ReminderActions.readAloud(context, slot),
                  ),
                ],
              ),
              Text(
                slot.status == OccurrenceStatus.snoozed
                    ? ReminderText.status(context, slot)
                    : ReminderText.time(context, slot.scheduledAt),
                style: textTheme.bodyLarge,
              ),
              if (reminders.lateBy(slot) >= ReminderViewModel.snoozeAllowedFor)
                Text(
                  ReminderText.late(context, reminders.lateBy(slot)),
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppTheme.sosRed,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              if (reminder.details != null)
                Text(reminder.details!, style: textTheme.bodyMedium),
              const SizedBox(height: 12),
              if (ReminderActions.canAskMealPhoto(context, slot)) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.orangeDark,
                  ),
                  onPressed: () => ReminderActions.mealPhoto(context, slot),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: Text(l10n.mealPhotoButton),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.safeGreen,
                      ),
                      onPressed: () => ReminderActions.markDone(context, slot),
                      icon: const Icon(Icons.check),
                      label: Text(ReminderText.doneLabel(context, reminder)),
                    ),
                  ),
                  if (canSnooze) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => ReminderActions.snooze(context, slot),
                        icon: const Icon(Icons.snooze),
                        label: Text(
                          l10n.minutesLabel(reminder.snoozeMinutes),
                          semanticsLabel: ReminderText.snoozeLabel(
                            context,
                            reminder,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
