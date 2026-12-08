import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/voice_tip_card.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/haptics.dart';
import '../Shared Widgets/motion.dart';
import 'reminder_form_view.dart';
import 'reminder_text.dart';
import 'widgets/medicine_stock_line.dart';
import 'widgets/due_reminder_card.dart';
import 'widgets/reminder_card.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/skeleton.dart';

/// Reminders in two parts:
/// - Appointments (seeing the doctor, meeting friends) on a month calendar
///   like Google Calendar. Tapping a day lists its appointments below with
///   Read aloud, Edit and Delete; "Add appointment" puts one on that day.
///   Swipe or use the arrows to change month.
/// - The daily routine under it: medicine, meals, sleep time and anything
///   else done every day, with today's progress. Meals can ask for a photo
///   of the food, whose calories go to the Health tab.
class ReminderListView extends StatefulWidget {
  const ReminderListView({super.key});

  @override
  State<ReminderListView> createState() => _ReminderListViewState();
}

class _ReminderListViewState extends State<ReminderListView> {
  late DateTime _month;
  late DateTime _selected;

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

  DateTime get _today => _dayOf(DateTime.now());

  @override
  void initState() {
    super.initState();
    _selected = _today;
    _month = DateTime(_selected.year, _selected.month);
  }

  void _showMonth(int offset) {
    Haptics.select();
    setState(() {
      _month = DateTime(_month.year, _month.month + offset);
      final today = _today;
      // Today when it is in that month, otherwise the 1st.
      _selected = today.year == _month.year && today.month == _month.month
          ? today
          : _month;
    });
  }

  /// The month's name goes back to today's month.
  void _goToday() {
    Haptics.select();
    setState(() {
      _selected = _today;
      _month = DateTime(_selected.year, _selected.month);
    });
  }

  /// A box on the calendar: an empty day (today or later) adds an
  /// appointment on it; a day with appointments lists them below, and a
  /// second tap adds another.
  void _tapDay(ReminderViewModel viewModel, DateTime day) {
    Haptics.select();
    final again = day == _selected;
    setState(() {
      _selected = day;
      if (day.month != _month.month || day.year != _month.year) {
        _month = DateTime(day.year, day.month);
      }
    });
    final userId = viewModel.elderlyUserId;
    if (userId == null || day.isBefore(_today)) return;
    if (again || viewModel.appointmentsOn(day).isEmpty) {
      _addAppointment(userId, day);
    }
  }

  /// An appointment on [day] (today if that day has passed).
  Future<void> _addAppointment(String userId, DateTime day) => openReminderForm(
    context,
    elderlyUserId: userId,
    draft: ReminderDraft(
      category: ReminderCategory.appointment,
      recurrence: ReminderRecurrence.once,
      date: day.isBefore(_today) ? null : day,
    ),
  );

  /// Something for every day: the form offers medicine, meals, sleep time
  /// and more as quick choices.
  Future<void> _addRoutine(String userId) => openReminderForm(
    context,
    elderlyUserId: userId,
    draft: const ReminderDraft(
      category: ReminderCategory.dailyTask,
      recurrence: ReminderRecurrence.daily,
    ),
  );

  /// The + at the top: a daily routine task or an appointment.
  Future<void> _chooseAdd(String userId) async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      // Taller than half the screen with large text: it may grow, and it
      // scrolls rather than cutting anything off.
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                l10n.addChooserTitle,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _AddChoice(
                icon: Icons.wb_sunny_rounded,
                colour: ReminderText.color(ReminderCategory.dailyTask),
                title: l10n.routineTitle,
                subtitle: l10n.routineHint,
                onTap: () => Navigator.pop(sheet, 'routine'),
              ),
              const SizedBox(height: 10),
              _AddChoice(
                icon: Icons.event_rounded,
                colour: ReminderText.color(ReminderCategory.appointment),
                title: l10n.calendarTitle,
                subtitle: l10n.appointmentHint,
                onTap: () => Navigator.pop(sheet, 'appointment'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'routine':
        await _addRoutine(userId);
      case 'appointment':
        await _addAppointment(userId, _selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ReminderViewModel>();
    final userId = viewModel.elderlyUserId;
    final due = viewModel.dueNow;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final slots = viewModel.appointmentsOn(_selected);
    final routine = viewModel.routine;
    final progress = viewModel.routineProgress;
    final off = viewModel.turnedOff;
    final upcoming = viewModel.upcomingAppointments();
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.remindersTitle),
        actions: [
          if (userId != null)
            IconButton(
              tooltip: l10n.addReminder,
              iconSize: 32,
              onPressed: () => _chooseAdd(userId),
              icon: const Icon(Icons.add_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: viewModel.isLoading
          ? SkeletonList(label: l10n.loadingLabel)
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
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
                if (viewModel.reminders.isEmpty) ...[
                  FeatureBanner(
                    colors: AppTheme.reminders,
                    icon: Icons.medication_rounded,
                    text: l10n.noReminders,
                  ),
                  const SizedBox(height: 12),
                ],
                // Appointments soon, without looking for them on the
                // calendar.
                if (upcoming.isNotEmpty) ...[
                  SectionHeader(
                    l10n.upcomingTitle,
                    icon: Icons.event_available_rounded,
                  ),
                  for (final slot in upcoming.take(3))
                    _UpcomingTile(
                      slot: slot,
                      onTap: () => _showAppointment(viewModel, slot),
                    ),
                  const SizedBox(height: 20),
                ],
                // First what to do today: the daily routine.
                SectionHeader(l10n.routineTitle, icon: Icons.wb_sunny_rounded),
                if (progress.total > 0)
                  _RoutineProgress(done: progress.done, total: progress.total)
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      routine.isEmpty ? l10n.routineEmpty : l10n.routineHint,
                      style: const TextStyle(
                        fontSize: 17,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ),
                for (final reminder in routine)
                  () {
                    final today = viewModel.todaySlotOf(reminder);
                    return Appear(
                      key: ValueKey('routine-${reminder.reminderId}'),
                      child: today == null
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _card(context, viewModel, reminder),
                            )
                          : _DayEntry(
                              slot: today,
                              showStatus: !today.scheduledAt.isAfter(now),
                              card: _card(context, viewModel, reminder),
                            ),
                    );
                  }(),
                if (userId != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                    ),
                    onPressed: () => _addRoutine(userId),
                    icon: const Icon(Icons.add_alarm_rounded),
                    label: Text(l10n.routineAdd),
                  ),
                ],
                const SizedBox(height: 28),
                // Then the days ahead: appointments on the calendar.
                SectionHeader(
                  l10n.calendarTitle,
                  icon: Icons.calendar_month_rounded,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  child: Text(
                    l10n.calendarTapHint,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
                _MonthHeader(
                  title: DateFormat.yMMMM(locale).format(_month),
                  onPrevious: () => _showMonth(-1),
                  onNext: () => _showMonth(1),
                  onTitle: _goToday,
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  // Swipe left for the next month, right for the last.
                  onHorizontalDragEnd: (details) {
                    final speed = details.primaryVelocity ?? 0;
                    if (speed < -250) _showMonth(1);
                    if (speed > 250) _showMonth(-1);
                  },
                  child: SmoothSwitch(
                    child: _MonthGrid(
                      key: ValueKey(_month),
                      month: _month,
                      selected: _selected,
                      today: _today,
                      slotsOn: viewModel.appointmentsOn,
                      onSelect: (day) => _tapDay(viewModel, day),
                    ),
                  ),
                ),
                // The chosen day's appointments, only when it has some.
                for (final slot in slots)
                  Appear(
                    key: ValueKey(
                      '${slot.reminder.reminderId}@${slot.scheduledAt}',
                    ),
                    child: _DayEntry(
                      slot: slot,
                      // What was done shows once it has rung.
                      showStatus: !slot.scheduledAt.isAfter(now),
                      card: _card(context, viewModel, slot.reminder),
                      day: DateFormat.MMMEd(locale).format(slot.scheduledAt),
                    ),
                  ),
                if (off.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  SectionHeader(
                    l10n.calendarTurnedOff,
                    icon: Icons.notifications_off_rounded,
                  ),
                  for (final reminder in off)
                    _card(context, viewModel, reminder),
                ],
                const SizedBox(height: 12),
                VoiceTipCard(phrase: l10n.exampleCreateReminder),
              ],
            ),
    );
  }

  /// An appointment from "Coming up", with its buttons.
  Future<void> _showAppointment(
    ReminderViewModel viewModel,
    ReminderSlot slot,
  ) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        children: [
          _DayEntry(
            slot: slot,
            showStatus: false,
            day: DateFormat.MMMEd(
              Localizations.localeOf(context).toLanguageTag(),
            ).format(slot.scheduledAt),
            card: _card(sheet, viewModel, slot.reminder),
          ),
        ],
      ),
    ),
  );

  Widget _card(
    BuildContext context,
    ReminderViewModel viewModel,
    Reminder reminder,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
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
  );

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

/// "November 2026" with arrows to the months before and after.
class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.title,
    required this.onPrevious,
    required this.onNext,
    required this.onTitle,
  });

  final String title;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// Back to today's month.
  final VoidCallback onTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        IconButton(
          tooltip: l10n.calendarPrevMonth,
          iconSize: 32,
          color: AppTheme.navy,
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            hint: l10n.calendarToday,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTitle,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    color: AppTheme.navy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.calendarNextMonth,
          iconSize: 32,
          color: AppTheme.navy,
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

/// The month as weeks from Monday to Sunday, with the days before and
/// after it greyed, as in Google Calendar.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.slotsOn,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final List<ReminderSlot> Function(DateTime day) slotsOn;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lead = (DateTime(month.year, month.month).weekday - 1) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final weeks = ((lead + daysInMonth) / 7).ceil();
    final weekday = DateFormat.E(locale);
    final todayInMonth = today.year == month.year && today.month == month.month;

    // Small words in small boxes: kept from growing past what fits; the
    // list below the calendar has everything in full size.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        weekday.format(DateTime(2024, 1, 1 + i)), // a Monday
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: todayInMonth && today.weekday == i + 1
                              ? AppTheme.tealDark
                              : AppTheme.mutedText,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var w = 0; w < weeks; w++)
            Row(
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: () {
                      final day = DateTime(
                        month.year,
                        month.month,
                        1 - lead + w * 7 + d,
                      );
                      return _DayCell(
                        day: day,
                        inMonth: day.month == month.month,
                        isToday: day == today,
                        isPast: day.isBefore(today),
                        isSelected: day == selected,
                        slots: slotsOn(day),
                        onTap: () => onSelect(day),
                      );
                    }(),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One day: its number (today in a teal circle) and the first reminders
/// as coloured labels, then "+2" when there are more.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    this.isPast = false,
    required this.isSelected,
    required this.slots,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;

  /// Before today: shown in grey, so the days still to come stand out.
  final bool isPast;
  final bool isSelected;
  final List<ReminderSlot> slots;
  final VoidCallback onTap;

  static const int _shown = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final radius = BorderRadius.circular(10);
    final quick = Motion.of(context, Motion.short);
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Semantics(
        button: true,
        selected: isSelected,
        label:
            '${DateFormat.MMMMEEEEd(locale).format(day)}, '
            '${l10n.calendarDayCount(slots.length)}',
        hint: l10n.calendarTapAdd,
        excludeSemantics: true,
        child: Material(
          color: !inMonth
              ? const Color(0xFFF1F4F5)
              : isPast
              ? const Color(0xFFF3F5F6)
              : Colors.white,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: AnimatedContainer(
              duration: quick,
              height: 82,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: isSelected ? AppTheme.tealDark : Colors.transparent,
                  width: 2,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: quick,
                    width: 30,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isToday ? AppTheme.tealDark : Colors.transparent,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isToday
                            ? Colors.white
                            : inMonth && !isPast
                            ? AppTheme.navy
                            : AppTheme.mutedText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  // Whatever does not fit is cut off, never an error.
                  Expanded(
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: double.infinity,
                        child: Opacity(
                          // Gone by: the reminders fade with the day.
                          opacity: isPast ? 0.55 : 1,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final slot in slots.take(_shown))
                                _Label(slot: slot),
                              if (slots.length > _shown)
                                Text(
                                  '+${slots.length - _shown}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A reminder on a day: its title on the category colour, faded once it
/// was Taken or Done.
class _Label extends StatelessWidget {
  const _Label({required this.slot});

  final ReminderSlot slot;

  @override
  Widget build(BuildContext context) {
    final done = slot.occurrence?.isDone ?? false;
    final colour = ReminderText.color(slot.reminder.category);
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: done ? colour.withValues(alpha: 0.18) : colour,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        slot.reminder.title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: TextStyle(
          fontSize: 11,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: done ? colour : Colors.white,
          decoration: done ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}

/// A reminder on the chosen day: the time, the kind, what was done (once
/// it has rung), and the reminder with its buttons.
class _DayEntry extends StatelessWidget {
  const _DayEntry({
    required this.slot,
    required this.showStatus,
    required this.card,
    this.day,
  });

  final ReminderSlot slot;
  final bool showStatus;
  final Widget card;

  /// The date, for an appointment ("Sat, 21 Nov").
  final String? day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colour = ReminderText.color(slot.reminder.category);
    final done = slot.occurrence?.isDone ?? false;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  [
                    ?day,
                    ReminderText.time(context, slot.scheduledAt),
                    slot.reminder.category.label(l10n),
                  ].join(' · '),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (showStatus)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: done
                          ? AppTheme.safeGreen.withValues(alpha: 0.14)
                          : slot.status == OccurrenceStatus.pending
                          ? AppTheme.sosRed.withValues(alpha: 0.10)
                          : AppTheme.orange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ReminderText.status(context, slot),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: done
                            ? AppTheme.safeGreen
                            : slot.status == OccurrenceStatus.pending
                            ? AppTheme.sosRed
                            : AppTheme.navy,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          card,
        ],
      ),
    );
  }
}

/// "Today: 2 of 5 done" with a bar that fills as the day's routine is
/// done.
class _RoutineProgress extends StatelessWidget {
  const _RoutineProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allDone = done >= total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.routineProgress(done, total),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (allDone)
                const Icon(
                  Icons.celebration_rounded,
                  color: AppTheme.safeGreen,
                  size: 28,
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: done / total),
              duration: Motion.of(context, Motion.long),
              curve: Motion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 12,
                color: allDone ? AppTheme.safeGreen : AppTheme.tealDark,
                backgroundColor: const Color(0xFFE3ECEA),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An appointment coming up: the date in a blue block (like a page of a
/// desk calendar), then what it is, when, and where.
class _UpcomingTile extends StatelessWidget {
  const _UpcomingTile({required this.slot, required this.onTap});

  final ReminderSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colour = ReminderText.color(ReminderCategory.appointment);
    final at = slot.scheduledAt;
    final where = slot.reminder.details?.trim();
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        elevation: 0.5,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: colour,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat.E(locale).format(at),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${at.day}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        DateFormat.MMM(locale).format(at),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.reminder.title,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        ReminderText.when(context, at),
                        style: TextStyle(
                          color: colour,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (where != null && where.isNotEmpty)
                        Text(
                          where,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 15,
                          ),
                        ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.mutedText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice in the + sheet: a coloured icon, a name and what it is for.
class _AddChoice extends StatelessWidget {
  const _AddChoice({
    required this.icon,
    required this.colour,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color colour;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: colour.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colour.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconBadge(icon: icon, color: colour),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colour, size: 30),
            ],
          ),
        ),
      ),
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
