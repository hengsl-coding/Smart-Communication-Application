import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_schedule.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/app_localizations.dart';

/// One planned item of the day, for the briefing.
typedef BriefingItem = ({Reminder reminder, DateTime at});

/// A short spoken plan for the day: the date, today's medicines with
/// their times, appointments, other tasks and medicines running low.
/// Read aloud once on the first time the app is opened each morning
/// (from [fromHour] to [toHour]), and again whenever the user asks. On
/// unless switched off.
class MorningBriefingViewModel extends ChangeNotifier {
  MorningBriefingViewModel({
    required this._settings,
    required this._strings,
    required this._reminders,
    required this._speak,
    this._name,
    this._isLow,
    DateTime Function()? clock,
    this.startDelay = const Duration(seconds: 4),
  }) : _clock = clock ?? defaultClock;

  /// The time of day used when none is given. Tests set a fixed one so
  /// the morning card and briefing do not depend on when they run.
  @visibleForTesting
  static DateTime Function() defaultClock = DateTime.now;

  final SettingsRepository _settings;
  final AppLocalizations Function() _strings;
  final List<Reminder> Function() _reminders;
  final void Function(String text) _speak;
  final String? Function()? _name;
  final bool Function(Reminder reminder)? _isLow;
  final DateTime Function() _clock;

  /// Wait after sign-in before the morning briefing, so reminders have
  /// loaded and the home screen is showing.
  final Duration startDelay;

  static const int fromHour = 5;
  static const int toHour = 12;

  /// At most this many items of each kind are read out.
  static const int maxItems = 4;

  String? _userId;
  Timer? _startTimer;

  bool get enabled =>
      _userId != null && _settings.isMorningBriefingEnabled(_userId!);

  bool get isMorning {
    final hour = _clock().hour;
    return hour >= fromHour && hour < toHour;
  }

  /// The home card: in the morning, while switched on, unless closed
  /// today.
  bool get showCard => enabled && isMorning && !cardHiddenToday;

  String get _today => DateFormat('yyyy-MM-dd').format(_clock());

  /// The card was closed with its X today: hidden until tomorrow. The
  /// briefing can still be asked for ("what do I have today").
  bool get cardHiddenToday {
    final userId = _userId;
    return userId != null &&
        _settings.morningBriefingHiddenOn(userId) == _today;
  }

  Future<void> hideCardForToday() async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setMorningBriefingHiddenOn(userId, _today);
    notifyListeners();
  }

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _startTimer?.cancel();
    _userId = elderlyUserId;
    notifyListeners();
    if (elderlyUserId == null) return;
    _startTimer = Timer(startDelay, () => unawaited(maybeBrief()));
  }

  Future<void> setEnabled(bool on) async {
    final userId = _userId;
    if (userId == null) return;
    await _settings.setMorningBriefingEnabled(userId, on);
    notifyListeners();
  }

  /// Reads the briefing if it is morning and it has not been read today
  /// (called when the app opens or comes back). Returns whether it did.
  Future<bool> maybeBrief() async {
    final userId = _userId;
    if (userId == null || !enabled || !isMorning) return false;
    final today = DateFormat('yyyy-MM-dd').format(_clock());
    if (_settings.morningBriefingDay(userId) == today) return false;
    await _settings.setMorningBriefingDay(userId, today);
    _speak(briefingText());
    return true;
  }

  /// Reads the briefing now (the user asked).
  void readNow() => _speak(briefingText());

  /// Today's planned reminders of [category], by time.
  List<BriefingItem> itemsToday(ReminderCategory category) {
    final now = _clock();
    final dayStart = DateTime(now.year, now.month, now.day);
    final before = dayStart.subtract(const Duration(microseconds: 1));
    final items = <BriefingItem>[
      for (final r in _reminders())
        if (r.isActive && r.category == category)
          if (ReminderSchedule.nextAfter(r, before) case final at?)
            if (at.year == now.year &&
                at.month == now.month &&
                at.day == now.day)
              (reminder: r, at: at),
    ]..sort((a, b) => a.at.compareTo(b.at));
    return items;
  }

  /// The whole briefing, as spoken.
  String briefingText() {
    final l10n = _strings();
    final now = _clock();
    final locale = l10n.localeName;
    final time = DateFormat.jm(locale);
    String list(List<BriefingItem> items) => [
      for (final i in items.take(maxItems))
        l10n.briefingItem(i.reminder.title, time.format(i.at)),
    ].join(', ');

    final name = _name?.call()?.trim() ?? '';
    final medicines = itemsToday(ReminderCategory.medication);
    final appointments = itemsToday(ReminderCategory.appointment);
    final tasks = itemsToday(ReminderCategory.dailyTask);
    final isLow = _isLow;
    final low = <String>{
      if (isLow != null)
        for (final r in _reminders())
          if (r.isActive && r.isMedication && isLow(r)) r.title,
    };

    return [
      name.isEmpty ? l10n.briefingGreetingNoName : l10n.briefingGreeting(name),
      l10n.briefingDate(DateFormat('EEEE, d MMMM', locale).format(now)),
      if (medicines.isEmpty && appointments.isEmpty && tasks.isEmpty)
        l10n.briefingNothing
      else ...[
        medicines.isEmpty
            ? l10n.briefingNoMedicine
            : l10n.briefingMedicines(list(medicines)),
        if (appointments.isNotEmpty)
          l10n.briefingAppointments(list(appointments)),
        if (tasks.isNotEmpty) l10n.briefingTasks(list(tasks)),
      ],
      if (low.isNotEmpty) l10n.briefingLow(low.join(', ')),
      l10n.briefingEnd,
    ].join(' ');
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    super.dispose();
  }
}
