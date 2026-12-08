import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import 'reminder_actions.dart';
import 'reminder_text.dart';
import '../Shared Widgets/feature_widgets.dart';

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
  late final ReminderViewModel _reminders;

  @override
  void dispose() {
    // Opened over the lock screen by an alarm: back behind it now.
    _reminders.alertClosed();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _reminders = context.read<ReminderViewModel>();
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
    final reminders = context.watch<ReminderViewModel>();
    final slot = reminders.slotFor(widget.reminderId, widget.scheduledAt);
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
    final canSnooze = reminders.canSnooze(slot);

    return Scaffold(
      appBar: AppBar(title: Text(reminder.category.label(l10n))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Coloured card with the reminder, in its category colour.
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              child: Column(
                children: [
                  IconBadge(
                    icon: ReminderText.icon(reminder.category),
                    color: color,
                    size: 96,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    reminder.title,
                    style: textTheme.headlineMedium,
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
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.schedule_rounded),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            ReminderText.when(context, slot.scheduledAt),
                            style: textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (slot.status != OccurrenceStatus.pending) ...[
              const SizedBox(height: 8),
              Text(
                ReminderText.status(context, slot),
                style: textTheme.bodyLarge?.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
            ],
            // Well past its time: how late it is (and no Snooze below).
            if (!isDone &&
                reminders.lateBy(slot) >=
                    ReminderViewModel.snoozeAllowedFor) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  ReminderText.late(context, reminders.lateBy(slot)),
                  style: textTheme.titleMedium?.copyWith(
                    color: AppTheme.sosRed,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 32),
            if (!isDone) ...[
              // A meal: the photo first; it is marked Done once saved.
              if (ReminderActions.canAskMealPhoto(context, slot)) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.orangeDark,
                    minimumSize: const Size.fromHeight(72),
                  ),
                  onPressed: () =>
                      _run(() => ReminderActions.mealPhoto(context, slot)),
                  icon: const Icon(Icons.photo_camera_rounded, size: 32),
                  label: Text(l10n.mealPhotoButton),
                ),
                const SizedBox(height: 12),
              ],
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
              if (canSnooze) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(64),
                  ),
                  onPressed: () =>
                      _run(() => ReminderActions.snooze(context, slot)),
                  icon: const Icon(Icons.snooze),
                  label: Text(ReminderText.snoozeLabel(context, reminder)),
                ),
                const SizedBox(height: 12),
              ],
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
