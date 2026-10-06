import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import 'reminder_actions.dart';
import 'reminder_text.dart';

Future<void> openReminderAlert(BuildContext context, ReminderSlot slot) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReminderAlertView(
          reminderId: slot.reminder.reminderId,
          scheduledAt: slot.scheduledAt,
        ),
      ),
    );

/// Full-screen view of one reminder activation, opened from a notification
/// or the "Due now" list (FR3.7 – FR3.10, FR3.13).
class ReminderAlertView extends StatefulWidget {
  const ReminderAlertView({
    super.key,
    required this.reminderId,
    required this.scheduledAt,
  });

  final String reminderId;
  final DateTime scheduledAt;

  @override
  State<ReminderAlertView> createState() => _ReminderAlertViewState();
}

class _ReminderAlertViewState extends State<ReminderAlertView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final slot = context.read<ReminderViewModel>().slotFor(
        widget.reminderId,
        widget.scheduledAt,
      );
      if (slot != null && slot.reminder.readAloud && !slot.status.isDone) {
        ReminderActions.readAloud(context, slot);
      }
    });
  }

  Future<void> _run(Future<bool> Function() action) async {
    final ok = await action();
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slot = context.watch<ReminderViewModel>().slotFor(
      widget.reminderId,
      widget.scheduledAt,
    );
    final voice = context.watch<VoiceAssistanceViewModel>();
    final textTheme = Theme.of(context).textTheme;

    if (slot == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.reminderNotFound)),
      );
    }

    final reminder = slot.reminder;
    final color = ReminderText.color(reminder.category);
    final isDone = slot.status.isDone;

    return Scaffold(
      appBar: AppBar(title: Text(reminder.category.label(l10n))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(ReminderText.icon(reminder.category), size: 96, color: color),
            const SizedBox(height: 16),
            Text(
              reminder.title,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            if (reminder.details != null) ...[
              const SizedBox(height: 8),
              Text(
                reminder.details!,
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              ReminderText.when(context, slot.scheduledAt),
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (slot.status != OccurrenceStatus.pending) ...[
              const SizedBox(height: 8),
              Text(
                ReminderText.status(context, slot),
                style: textTheme.bodyLarge?.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 32),
            if (!isDone) ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.safeGreen,
                  minimumSize: const Size.fromHeight(72),
                ),
                onPressed: () =>
                    _run(() => ReminderActions.markDone(context, slot)),
                icon: const Icon(Icons.check, size: 32),
                label: Text(ReminderText.doneLabel(context, reminder)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: () =>
                    _run(() => ReminderActions.snooze(context, slot)),
                icon: const Icon(Icons.snooze),
                label: Text(l10n.snoozeButton(reminder.snoozeMinutes)),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: voice.isSpeaking
                  ? voice.replay
                  : () => ReminderActions.readAloud(context, slot),
              icon: Icon(voice.isSpeaking ? Icons.replay : Icons.volume_up),
              label: Text(
                voice.isSpeaking ? l10n.replayButton : l10n.readAloudButton,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.closeButton),
            ),
          ],
        ),
      ),
    );
  }
}

extension on OccurrenceStatus {
  bool get isDone =>
      this == OccurrenceStatus.taken || this == OccurrenceStatus.completed;
}
