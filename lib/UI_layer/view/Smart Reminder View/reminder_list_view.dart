import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/voice_tip_card.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import 'reminder_form_view.dart';
import 'reminder_text.dart';
import 'widgets/medicine_stock_line.dart';
import 'widgets/due_reminder_card.dart';
import 'widgets/reminder_card.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/skeleton.dart';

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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      body: viewModel.isLoading
          ? SkeletonList(label: l10n.loadingLabel)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
              children: [
                if (!viewModel.notificationsEnabled)
                  const _NotificationsOffBanner(),
                if (due.isNotEmpty) ...[
                  SectionHeader(
                    l10n.dueNowTitle,
                    icon: Icons.notifications_active_rounded,
                  ),
                  for (final slot in due) DueReminderCard(slot: slot),
                  const SizedBox(height: 16),
                ],
                if (reminders.isEmpty)
                  FeatureBanner(
                    colors: AppTheme.reminders,
                    icon: Icons.medication_rounded,
                    text: l10n.noReminders,
                  ),
                for (final category in ReminderCategory.values)
                  ..._section(context, viewModel, category, reminders),
                const SizedBox(height: 16),
                // Design: a full-width teal button at the end of the list.
                if (userId != null)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                    ),
                    onPressed: () =>
                        openReminderForm(context, elderlyUserId: userId),
                    icon: const Icon(Icons.add_alarm_rounded),
                    label: Text(l10n.addReminder),
                  ),
                const SizedBox(height: 12),
                VoiceTipCard(phrase: l10n.exampleCreateReminder),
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
      SectionHeader(category.label(l10n), icon: ReminderText.icon(category)),
      for (final reminder in reminders) ...[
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
        // Tablets left, for refills.
        if (reminder.isMedication) MedicineStockLine(reminder: reminder),
      ],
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
