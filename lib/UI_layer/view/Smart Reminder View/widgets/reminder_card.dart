import 'package:flutter/material.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../reminder_text.dart';
import '../../Shared Widgets/feature_widgets.dart';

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
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(
                  icon: ReminderText.icon(reminder.category),
                  color: reminder.isActive ? color : Colors.grey.shade600,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    reminder.title,
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: AppTheme.navy,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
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
            const SizedBox(height: 8),
            // Next time as a pill, in the category colour.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: reminder.isActive
                    ? color.withValues(alpha: 0.1)
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    reminder.isActive
                        ? Icons.schedule_rounded
                        : Icons.notifications_off_rounded,
                    size: 20,
                    color: reminder.isActive ? color : AppTheme.mutedText,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      !reminder.isActive
                          ? l10n.reminderOffBadge
                          : next == null
                          ? l10n.reminderFinished
                          : l10n.nextAt(ReminderText.when(context, next)),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: reminder.isActive ? color : AppTheme.mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Design: three tinted buttons in a row (stacked when the text
            // is very large).
            Flex(
              direction: largeText ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: largeText
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                _grow(
                  largeText,
                  _TintedAction(
                    icon: Icons.volume_up_rounded,
                    label: l10n.readAloudButton,
                    color: AppTheme.navy,
                    background: AppTheme.indigoSurface,
                    onPressed: onReadAloud,
                  ),
                ),
                const SizedBox(width: 8, height: 8),
                _grow(
                  largeText,
                  _TintedAction(
                    icon: Icons.edit_rounded,
                    label: l10n.editButton,
                    color: const Color(0xFFB45309),
                    background: AppTheme.orangeSurface,
                    onPressed: onEdit,
                  ),
                ),
                const SizedBox(width: 8, height: 8),
                _grow(
                  largeText,
                  _TintedAction(
                    icon: Icons.delete_outline_rounded,
                    label: l10n.deleteButton,
                    color: AppTheme.sosRed,
                    background: AppTheme.sosSurface,
                    onPressed: onDelete,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TintedAction extends StatelessWidget {
  const _TintedAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Material(
      color: background,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [Expanded] in a row, as-is when stacked.
Widget _grow(bool stacked, Widget child) =>
    stacked ? child : Expanded(child: child);
