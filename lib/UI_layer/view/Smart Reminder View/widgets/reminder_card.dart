import 'package:flutter/material.dart';

import '../../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../reminder_text.dart';

/// One reminder in the Reminders list: schedule, next time, on/off switch
/// and Read aloud / Edit / Delete actions.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.nextTrigger,
    required this.onActiveChanged,
    required this.onReadAloud,
    required this.onEdit,
    required this.onDelete,
  });

  final Reminder reminder;
  final DateTime? nextTrigger;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onReadAloud;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final color = ReminderText.color(reminder.category);
    final next = nextTrigger;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(
                    ReminderText.icon(reminder.category),
                    color: color,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(reminder.title, style: textTheme.titleMedium),
                ),
                Semantics(
                  label: l10n.reminderActiveLabel,
                  child: Switch(
                    value: reminder.isActive,
                    onChanged: onActiveChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (reminder.details != null)
              Text(reminder.details!, style: textTheme.bodyMedium),
            Text(
              ReminderText.schedule(context, reminder),
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              !reminder.isActive
                  ? l10n.reminderOffBadge
                  : next == null
                  ? l10n.reminderFinished
                  : l10n.nextAt(ReminderText.when(context, next)),
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: reminder.isActive ? color : null,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onReadAloud,
                  icon: const Icon(Icons.volume_up),
                  label: Text(l10n.readAloudButton),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                  label: Text(l10n.editButton),
                ),
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.deleteButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
