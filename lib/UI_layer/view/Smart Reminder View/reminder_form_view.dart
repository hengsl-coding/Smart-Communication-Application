import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/view_model_factory.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import 'reminder_text.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/more_info.dart';

/// Opens the create/edit form. Resolves to `true` when a reminder was saved.
Future<bool> openReminderForm(
  BuildContext context, {
  required String elderlyUserId,
  Reminder? existing,
  ReminderDraft? draft,
}) async {
  final dependencies = context.read<ViewModelFactory>();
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
  final _titleFocus = FocusNode();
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
    _titleFocus.dispose();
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
    // Alarm reminders show full screen: Android 14+ asks once.
    if (viewModel.alarm) await reminders.requestAlarmPermission();
    if (mounted) Navigator.of(context).pop(true);
  }

  /// A choice in a sheet from the bottom (repeat, snooze, time to leave),
  /// as Google Calendar does; the current one is ticked.
  Future<T?> _choose<T>(String title, List<(T, String)> options, T selected) =>
      showModalBottomSheet<T>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              ),
              for (final (value, label) in options)
                ListTile(
                  minTileHeight: 60,
                  title: Text(
                    label,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: value == selected
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: value == selected
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppTheme.tealDark,
                        )
                      : null,
                  selected: value == selected,
                  onTap: () => Navigator.pop(sheet, value),
                ),
            ],
          ),
        ),
      );

  static String _presetName(AppLocalizations l10n, RoutineKind kind) =>
      switch (kind) {
        RoutineKind.medicine => l10n.routineMedicine,
        RoutineKind.food => l10n.routineFood,
        RoutineKind.walk => l10n.routineWalk,
        RoutineKind.sleep => l10n.routineSleep,
        RoutineKind.other => l10n.routineOther,
      };

  static String _mealName(AppLocalizations l10n, Meal meal) => switch (meal) {
    Meal.breakfast => l10n.routineBreakfast,
    Meal.lunch => l10n.routineLunch,
    Meal.dinner => l10n.routineDinner,
  };

  /// A tile was tapped: what the task is. A new task also gets a name
  /// (food: the next meal, "Lunch"); "Other" leaves the name to type.
  void _pickKind(
    AppLocalizations l10n,
    ReminderFormViewModel viewModel,
    RoutinePreset preset,
  ) {
    final name = switch (preset.kind) {
      RoutineKind.other => null,
      RoutineKind.food => _mealName(l10n, viewModel.nextMeal()),
      final kind => _presetName(l10n, kind),
    };
    viewModel.applyPreset(preset, name);
    if (viewModel.isEditing) return;
    if (name != null) {
      _title.text = name;
    } else {
      _title.clear();
      viewModel.setTitle('');
      _titleFocus.requestFocus();
    }
  }

  static IconData _presetIcon(RoutineKind kind) => switch (kind) {
    RoutineKind.medicine => Icons.medication_rounded,
    RoutineKind.food => Icons.restaurant_rounded,
    RoutineKind.walk => Icons.directions_walk_rounded,
    RoutineKind.sleep => Icons.bedtime_rounded,
    RoutineKind.other => Icons.task_alt_rounded,
  };

  String _repeatText(ReminderFormViewModel viewModel) {
    final l10n = context.l10n;
    return switch (viewModel.recurrence) {
      ReminderRecurrence.once => l10n.repeatNone,
      ReminderRecurrence.daily => l10n.repeatDaily,
      ReminderRecurrence.weekly => l10n.repeatWeeklyOn(
        DateFormat.EEEE(Localizations.localeOf(context).toLanguageTag())
            .format(viewModel.date),
      ),
    };
  }

  Future<void> _chooseRepeat(ReminderFormViewModel viewModel) async {
    final l10n = context.l10n;
    final weekly = l10n.repeatWeeklyOn(
      DateFormat.EEEE(Localizations.localeOf(context).toLanguageTag())
          .format(viewModel.date),
    );
    final picked = await _choose(l10n.repeatLabel, [
      (ReminderRecurrence.once, l10n.repeatNone),
      (ReminderRecurrence.daily, l10n.repeatDaily),
      (ReminderRecurrence.weekly, weekly),
    ], viewModel.recurrence);
    if (picked != null) viewModel.setRecurrence(picked);
  }

  Future<void> _chooseSnooze(ReminderFormViewModel viewModel) async {
    final l10n = context.l10n;
    final picked = await _choose(l10n.snoozeLabel, [
      for (final m in ReminderFormViewModel.snoozeOptions)
        (m, l10n.minutesLabel(m)),
    ], viewModel.snoozeMinutes);
    if (picked != null) viewModel.setSnoozeMinutes(picked);
  }

  Future<void> _chooseLeave(ReminderFormViewModel viewModel) async {
    final l10n = context.l10n;
    // -1 stands for "No" (a sheet result of null means closed).
    final picked = await _choose(l10n.leaveLabel, [
      (-1, l10n.leaveOff),
      for (final m in ReminderFormViewModel.leaveOptions)
        (m, l10n.minutesLabel(m)),
    ], viewModel.leaveMinutes ?? -1);
    if (picked != null) viewModel.setLeaveMinutes(picked < 0 ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ReminderFormViewModel>();
    final dateTimeError = _showDateTimeError ? viewModel.dateTimeError : null;
    final colour = ReminderText.color(viewModel.category);
    final appointment = viewModel.category == ReminderCategory.appointment;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // A daily routine task only needs its time; the day matters for an
    // appointment, a one-off or a weekly task.
    final showDate =
        appointment || viewModel.recurrence != ReminderRecurrence.daily;
    const divider = Divider(height: 1, indent: 16, endIndent: 16);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          viewModel.isEditing
              ? l10n.editReminder
              : appointment
              ? l10n.newAppointmentTitle
              : l10n.newRoutineTitle,
        ),
      ),
      // Save is always in reach, also on a long form.
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 8)],
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(l10n.cancelButton),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  onPressed: viewModel.isSaving ? null : () => _save(viewModel),
                  icon: viewModel.isSaving
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : const Icon(Icons.check_rounded, size: 28),
                  label: Text(l10n.saveButton),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.only(top: 12, bottom: 24),
            children: [
              // What the task is: medicine, food, a walk, sleep or other.
              // It decides how it behaves (Taken for medicine, a photo for
              // food), so there is no separate kind to choose.
              if (!appointment) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    l10n.routineWhat,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: _PresetGrid(
                    selected: viewModel.preset,
                    nameOf: (kind) => _presetName(l10n, kind),
                    iconOf: _presetIcon,
                    onPick: (preset, _) => _pickKind(l10n, viewModel, preset),
                  ),
                ),
                if (viewModel.preset?.kind == RoutineKind.food)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.photo_camera_rounded,
                          color: AppTheme.orangeDark,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.routineFoodNote,
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              // The title, large and without a box, with the kind's
              // colour beside it (Google Calendar's event colour).
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _title,
                        focusNode: _titleFocus,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: appointment
                              ? l10n.appointmentTitleHint
                              : l10n.reminderTitleLabel,
                          hintMaxLines: 2,
                          hintStyle: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: viewModel.setTitle,
                        validator: (_) => viewModel.titleError?.message(l10n),
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedContainer(
                      duration: Motion.of(context, Motion.short),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: colour,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              divider,
              // When: the time large, the day beside it when it matters.
              _FormRow(
                icon: Icons.schedule_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (showDate)
                          Expanded(
                            child: _TapText(
                              label: l10n.reminderDateLabel,
                              text: DateFormat.MMMEd(locale)
                                  .format(viewModel.date),
                              onTap: () => _pickDate(viewModel),
                            ),
                          ),
                        if (showDate) const SizedBox(width: 8),
                        // Flexible so a large text size wraps the time
                        // instead of pushing it off the screen.
                        Flexible(
                          child: _TapText(
                            label: l10n.reminderTimeLabel,
                            text: ReminderText.time(
                              context,
                              viewModel.startDateTime,
                            ),
                            onTap: () => _pickTime(viewModel),
                            alignEnd: showDate,
                            large: true,
                          ),
                        ),
                      ],
                    ),
                    if (dateTimeError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          dateTimeError.message(l10n),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              divider,
              _FormRow(
                icon: Icons.repeat_rounded,
                child: _TapText(
                  label: l10n.repeatLabel,
                  text: _repeatText(viewModel),
                  onTap: () => _chooseRepeat(viewModel),
                ),
              ),
              if (appointment) ...[
                divider,
                _FormRow(
                  icon: Icons.directions_walk_rounded,
                  child: _TapText(
                    label: l10n.leaveLabel,
                    text:
                        '${l10n.leaveLabel}: '
                        '${viewModel.leaveMinutes == null ? l10n.leaveOff : l10n.minutesLabel(viewModel.leaveMinutes!)}',
                    onTap: () => _chooseLeave(viewModel),
                  ),
                ),
              ],
              divider,
              // Notes ("1 tablet after breakfast"; for an appointment,
              // where it is and what to bring).
              _FormRow(
                icon: appointment ? Icons.place_outlined : Icons.notes_rounded,
                child: TextFormField(
                  controller: _details,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 19),
                  decoration: InputDecoration(
                    hintText: appointment
                        ? l10n.appointmentNotesHint
                        : viewModel.category == ReminderCategory.medication
                        ? l10n.reminderDetailsHint
                        : l10n.taskDetailsHint,
                    hintStyle: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 19,
                    ),
                    labelText: appointment
                        ? l10n.appointmentNotesLabel
                        : l10n.reminderDetailsLabel,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (v) => viewModel.details = v,
                ),
              ),
              divider,
              // Like a clock alarm: full screen, the alarm sound, also on
              // silent (on for medicine and appointments).
              SwitchListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                secondary: Icon(
                  Icons.alarm_rounded,
                  color: viewModel.alarm
                      ? AppTheme.orangeDark
                      : AppTheme.mutedText,
                  size: 28,
                ),
                title: Text(l10n.alarmSwitch),
                subtitle: MoreInfo(
                  summary: l10n.alarmShort,
                  details: l10n.alarmHint,
                ),
                value: viewModel.alarm,
                onChanged: viewModel.setAlarm,
              ),
              divider,
              _FormRow(
                icon: Icons.notifications_none_rounded,
                child: _TapText(
                  label: l10n.snoozeLabel,
                  text:
                      '${l10n.snoozeLabel} '
                      '${l10n.minutesLabel(viewModel.snoozeMinutes)}',
                  onTap: () => _chooseSnooze(viewModel),
                ),
              ),
              divider,
              SwitchListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                secondary: const Icon(
                  Icons.volume_up_rounded,
                  color: AppTheme.mutedText,
                  size: 28,
                ),
                title: Text(l10n.readAloudSwitch),
                subtitle: Text(l10n.readAloudHint),
                value: viewModel.readAloud,
                onChanged: viewModel.setReadAloud,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The quick choices as big tiles, three to a row: an icon in the kind's
/// colour and the name. The one matching the title is highlighted.
class _PresetGrid extends StatelessWidget {
  const _PresetGrid({
    required this.selected,
    required this.nameOf,
    required this.iconOf,
    required this.onPick,
  });

  /// The quick choice the form is filled from (lit), if any.
  final RoutinePreset? selected;
  final String Function(RoutineKind kind) nameOf;
  final IconData Function(RoutineKind kind) iconOf;
  final void Function(RoutinePreset preset, String name) onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final columns = constraints.maxWidth > 520 ? 4 : 3;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final preset in ReminderFormViewModel.routinePresets)
            () {
              final name = nameOf(preset.kind);
              final colour = ReminderText.color(preset.category);
              final isSelected = preset == selected;
              final radius = BorderRadius.circular(16);
              return SizedBox(
                width: width,
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  child: Material(
                    color: isSelected
                        ? colour.withValues(alpha: 0.16)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: radius,
                      side: BorderSide(
                        color: isSelected ? colour : const Color(0xFFDCE3E1),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: radius,
                      onTap: () => onPick(preset, name),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 12,
                        ),
                        child: Column(
                          children: [
                            Icon(iconOf(preset.kind), color: colour, size: 32),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: const TextStyle(
                                color: AppTheme.navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ],
      );
    },
  );
}

/// One line of the form: an icon on the left, the setting beside it.
class _FormRow extends StatelessWidget {
  const _FormRow({required this.icon, required this.child});

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Icon(icon, size: 28, color: AppTheme.mutedText),
        ),
        const SizedBox(width: 18),
        Expanded(child: child),
      ],
    ),
  );
}

/// A value to tap and change (a date, a time, "Every day").
class _TapText extends StatelessWidget {
  const _TapText({
    required this.label,
    required this.text,
    required this.onTap,
    this.alignEnd = false,
    this.large = false,
  });

  final String label;
  final String text;
  final VoidCallback onTap;
  final bool alignEnd;

  /// The time: bigger, so it is the first thing seen.
  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    value: text,
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Text(
          text,
          style: TextStyle(
            color: large ? AppTheme.tealDark : AppTheme.navy,
            fontSize: large ? 28 : 20,
            fontWeight: large ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}
