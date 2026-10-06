import 'package:flutter/material.dart';

import '../../../../l10n/l10n_extensions.dart';
import '../../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../reminder_actions.dart';
import '../reminder_text.dart';

/// The next upcoming active reminder, shown on the home screen (FR3.14).
class NextReminderCard extends StatelessWidget {
  const NextReminderCard({super.key, required this.slot, required this.onTap});

  final ReminderSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reminder = slot.reminder;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        onTap: onTap,
        leading: Icon(
          ReminderText.icon(reminder.category),
          color: ReminderText.color(reminder.category),
          size: 40,
        ),
        title: Text(l10n.nextReminderTitle, style: textTheme.bodyMedium),
        subtitle: Text(
          '${reminder.title}\n${ReminderText.when(context, slot.scheduledAt)}',
          style: textTheme.titleMedium,
        ),
        isThreeLine: true,
        trailing: IconButton(
          iconSize: 32,
          tooltip: l10n.readAloudButton,
          icon: const Icon(Icons.volume_up),
          onPressed: () => ReminderActions.readAloud(context, slot),
        ),
      ),
    );
  }
}
