import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import 'reminder_form_view.dart';
import 'reminder_text.dart';
import 'widgets/due_reminder_card.dart';
import 'widgets/reminder_card.dart';

/// Reminders grouped by Medication, Appointment and Daily Task (Figure 4.5.5).
class ReminderListView extends StatelessWidget {
  const ReminderListView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ReminderViewModel>();
    final userId = viewModel.elderlyUserId;
    final reminders = viewModel.reminders;
    final due = viewModel.dueNow;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      floatingActionButton: userId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => openReminderForm(context, elderlyUserId: userId),
              icon: const Icon(Icons.add_alarm),
              label: Text(
                l10n.addReminder,
                style: const TextStyle(fontSize: 18),
              ),
            ),
      body: viewModel.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (!viewModel.notificationsEnabled)
                  const _NotificationsOffBanner(),
                if (due.isNotEmpty) ...[
                  Text(l10n.dueNowTitle, style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  for (final slot in due) DueReminderCard(slot: slot),
                  const SizedBox(height: 16),
                ],
                if (reminders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Text(
                      l10n.noReminders,
                      style: textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final category in ReminderCategory.values)
                  ..._section(context, viewModel, category, reminders),
              ],
            ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    ReminderViewModel viewModel,
    ReminderCategory category,
    List<Reminder> all,
  ) {
    final reminders = all.where((r) => r.category == category).toList();
    if (reminders.isEmpty) return const [];
    final l10n = context.l10n;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Row(
          children: [
            Icon(
              ReminderText.icon(category),
              color: ReminderText.color(category),
            ),
            const SizedBox(width: 8),
            Text(
              category.label(l10n),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
      for (final reminder in reminders)
        ReminderCard(
          reminder: reminder,
          nextTrigger: viewModel.nextTriggerOf(reminder),
          onActiveChanged: (active) =>
              _setActive(context, viewModel, reminder, active),
          onReadAloud: () {
            final at =
                viewModel.nextTriggerOf(reminder) ?? reminder.startDateTime;
            context.read<VoiceAssistanceViewModel>().speak(
              ReminderText.speech(context, reminder, at),
              priority: SpeechPriority.reminder,
            );
          },
          onEdit: () => openReminderForm(
            context,
            elderlyUserId: reminder.elderlyUserId,
            existing: reminder,
          ),
          onDelete: () => _delete(context, viewModel, reminder),
        ),
    ];
  }

  Future<void> _setActive(
    BuildContext context,
    ReminderViewModel viewModel,
    Reminder reminder,
    bool active,
  ) async {
    final l10n = context.l10n;
    final error = await viewModel.setActive(reminder, active);
    if (error != null && context.mounted) {
      showAppSnackBar(context, error.message(l10n), isError: true);
    }
  }

  Future<void> _delete(
    BuildContext context,
    ReminderViewModel viewModel,
    Reminder reminder,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteReminderTitle),
        content: Text(l10n.deleteReminderBody(reminder.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await viewModel.delete(reminder);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      error?.message(l10n) ?? l10n.reminderDeleted,
      isError: error != null,
    );
  }
}

class _NotificationsOffBanner extends StatelessWidget {
  const _NotificationsOffBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_off, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.notificationsOffBanner,
                    style: TextStyle(
                      color: scheme.onErrorContainer,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context
                  .read<ReminderViewModel>()
                  .requestNotificationPermission(),
              child: Text(l10n.allowNotificationsButton),
            ),
          ],
        ),
      ),
    );
  }
}
