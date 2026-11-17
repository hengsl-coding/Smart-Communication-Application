import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_dependencies.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import 'reminder_text.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Opens the create/edit form. Resolves to `true` when a reminder was saved.
Future<bool> openReminderForm(
  BuildContext context, {
  required String elderlyUserId,
  Reminder? existing,
  ReminderDraft? draft,
}) async {
  final dependencies = context.read<AppDependencies>();
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => dependencies.createReminderFormViewModel(
          elderlyUserId: elderlyUserId,
          existing: existing,
          draft: draft,
        ),
        child: const ReminderFormView(),
      ),
    ),
  );
  return saved ?? false;
}

class ReminderFormView extends StatefulWidget {
  const ReminderFormView({super.key});

  @override
  State<ReminderFormView> createState() => _ReminderFormViewState();
}

class _ReminderFormViewState extends State<ReminderFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _details;
  bool _showDateTimeError = false;

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<ReminderFormViewModel>();
    _title = TextEditingController(text: viewModel.title);
    _details = TextEditingController(text: viewModel.details);
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickDate(ReminderFormViewModel viewModel) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: viewModel.date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) viewModel.setDate(picked);
  }

  Future<void> _pickTime(ReminderFormViewModel viewModel) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: viewModel.hour, minute: viewModel.minute),
    );
    if (picked != null) viewModel.setTime(picked.hour, picked.minute);
  }

  Future<void> _save(ReminderFormViewModel viewModel) async {
    setState(() => _showDateTimeError = true);
    final formValid = _formKey.currentState!.validate();
    if (!formValid || !viewModel.isValid) return;

    final l10n = context.l10n;
    final reminders = context.read<ReminderViewModel>();
    final ok = await viewModel.save();
    if (!mounted) return;
    if (!ok) {
      showAppSnackBar(
        context,
        (viewModel.saveError?.message(l10n)) ?? l10n.reminderScheduleFailed,
        isError: true,
      );
      return;
    }
    showAppSnackBar(
      context,
      viewModel.isEditing ? l10n.reminderUpdated : l10n.reminderSaved,
    );
    // Android 13+ asks once; reminders still show in the app if declined.
    await reminders.requestNotificationPermission();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ReminderFormViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final dateTimeError = _showDateTimeError ? viewModel.dateTimeError : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(viewModel.isEditing ? l10n.editReminder : l10n.addReminder),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              FormSection(
                title: l10n.reminderWhatSection,
                icon: Icons.edit_note_rounded,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in ReminderCategory.values)
                        // The category colour shows the choice; the default
                        // checkmark would cover the icon with a grey circle.
                        ChoiceChip(
                          showCheckmark: false,
                          avatar: Icon(
                            ReminderText.icon(category),
                            color: ReminderText.color(category),
                          ),
                          label: Text(
                            category.label(l10n),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: viewModel.category == category
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          selectedColor: ReminderText.color(category)
                              .withValues(alpha: 0.16),
                          side: BorderSide(
                            color: viewModel.category == category
                                ? ReminderText.color(category)
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: viewModel.category == category ? 2 : 1,
                          ),
                          selected: viewModel.category == category,
                          onSelected: (_) => viewModel.setCategory(category),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _title,
                    decoration: InputDecoration(
                      labelText: l10n.reminderTitleLabel,
                      hintText: l10n.reminderTitleHint,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (v) => viewModel.title = v,
                    validator: (_) => viewModel.titleError?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _details,
                    decoration: InputDecoration(
                      labelText: l10n.reminderDetailsLabel,
                      hintText: l10n.reminderDetailsHint,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (v) => viewModel.details = v,
                  ),
                ],
              ),
              FormSection(
                title: l10n.reminderWhenSection,
                icon: Icons.event_rounded,
                children: [
                  Text(l10n.repeatLabel, style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<ReminderRecurrence>(
                    // The navy fill shows the choice; a tick would squeeze the words.
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ReminderRecurrence.once,
                        label: Text(l10n.repeatOnce),
                      ),
                      ButtonSegment(
                        value: ReminderRecurrence.daily,
                        label: Text(l10n.repeatDaily),
                      ),
                      ButtonSegment(
                        value: ReminderRecurrence.weekly,
                        label: Text(l10n.repeatWeekly),
                      ),
                    ],
                    selected: {viewModel.recurrence},
                    onSelectionChanged: (s) => viewModel.setRecurrence(s.first),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _PickerButton(
                          label: l10n.reminderDateLabel,
                          value: ReminderText.date(context, viewModel.date),
                          icon: Icons.calendar_month,
                          onPressed: () => _pickDate(viewModel),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PickerButton(
                          label: l10n.reminderTimeLabel,
                          value: ReminderText.time(
                            context,
                            viewModel.startDateTime,
                          ),
                          icon: Icons.schedule,
                          onPressed: () => _pickTime(viewModel),
                        ),
                      ),
                    ],
                  ),
                  if (dateTimeError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      dateTimeError.message(l10n),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
              FormSection(
                title: l10n.reminderAlertSection,
                icon: Icons.notifications_active_rounded,
                children: [
                  if (viewModel.category == ReminderCategory.appointment) ...[
                    Text(l10n.leaveLabel, style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(
                            l10n.leaveOff,
                            style: const TextStyle(fontSize: 18),
                          ),
                          selected: viewModel.leaveMinutes == null,
                          onSelected: (_) => viewModel.setLeaveMinutes(null),
                        ),
                        for (final minutes
                            in ReminderFormViewModel.leaveOptions)
                          ChoiceChip(
                            label: Text(
                              l10n.minutesLabel(minutes),
                              style: const TextStyle(fontSize: 18),
                            ),
                            selected: viewModel.leaveMinutes == minutes,
                            onSelected: (_) =>
                                viewModel.setLeaveMinutes(minutes),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(l10n.snoozeLabel, style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final minutes in ReminderFormViewModel.snoozeOptions)
                        ChoiceChip(
                          label: Text(
                            l10n.minutesLabel(minutes),
                            style: const TextStyle(fontSize: 18),
                          ),
                          selected: viewModel.snoozeMinutes == minutes,
                          onSelected: (_) =>
                              viewModel.setSnoozeMinutes(minutes),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.readAloudSwitch),
                    subtitle: Text(l10n.readAloudHint),
                    value: viewModel.readAloud,
                    onChanged: viewModel.setReadAloud,
                  ),
                ],
              ),
              FormActions(
                saveLabel: l10n.saveButton,
                cancelLabel: l10n.cancelButton,
                isSaving: viewModel.isSaving,
                onSave: () => _save(viewModel),
                onCancel: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: onPressed,
          icon: Icon(icon),
          label: FittedBox(
            // Shrinks a long date a little instead of cutting it off.
            fit: BoxFit.scaleDown,
            child: Text(value, maxLines: 1),
          ),
        ),
      ],
    );
  }
}
