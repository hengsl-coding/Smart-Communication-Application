import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_schedule.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/service/Live Update Service/live_update.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../Data_layer/service/Lock Screen Service/lock_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';

/// One activation of a reminder together with its recorded outcome.
class ReminderSlot {
  const ReminderSlot({
    required this.reminder,
    required this.scheduledAt,
    this.occurrence,
  });

  final Reminder reminder;
  final DateTime scheduledAt;
  final ReminderOccurrence? occurrence;

  OccurrenceStatus get status => occurrence?.status ?? OccurrenceStatus.pending;
}

/// Session-scoped reminder state for the signed-in elderly user: the list,
/// the next upcoming reminder, reminders due now, and notification taps.
class ReminderViewModel extends ChangeNotifier {
  final ReminderRepository _reminderRepository;
  final NotificationService _notificationService;
  final AppLocalizations Function() _strings;
  final DateTime Function() _clock;

  /// The countdown notification to the next reminder, if any.
  final LiveUpdateService? liveUpdates;

  ReminderViewModel(
    this._reminderRepository,
    this._notificationService,
    this._strings, {
    DateTime Function()? clock,
    this.liveUpdates,
    this.safetyEvents,
    this.onMedicineTaken,
    this.lockScreen = const LockScreenService(),
  }) : _clock = clock ?? DateTime.now {
    _tapSubscription = _notificationService.taps.listen(_onNotificationTap);
  }

  /// Puts the app back behind the lock screen after an alarm reminder.
  final LockScreenService lockScreen;

  /// The reminder screen closed: an alarm reminder that opened over the
  /// lock screen goes back behind it, so the rest of the app needs the
  /// phone unlocked.
  Future<void> alertClosed() => lockScreen.release();

  /// Missed medication alerts to linked caregivers; `null` without them.
  final SafetyEventRepository? safetyEvents;

  /// A medication reminder was marked Taken (refill counting).
  final Future<void> Function(Reminder reminder, String occurrenceId)?
  onMedicineTaken;

  /// A medication reminder not marked Taken this long after it rang (or
  /// after its snooze ended) alerts linked caregivers.
  static const Duration missedMedicationAfter = Duration(minutes: 30);

  /// Older reminders are not alerted any more (e.g. after the phone was
  /// off all day).
  static const Duration missedMedicationWindow = Duration(hours: 6);

  /// How long an unanswered reminder stays in "Due now".
  static const Duration dueWindow = Duration(hours: 12);

  late final StreamSubscription<NotificationTap> _tapSubscription;
  StreamSubscription<List<Reminder>>? _remindersSubscription;
  StreamSubscription<List<ReminderOccurrence>>? _occurrencesSubscription;
  Timer? _minuteTicker;

  String? _elderlyUserId;
  List<Reminder> _reminders = const [];
  Map<String, ReminderOccurrence> _occurrences = const {};
  bool _isLoading = false;
  bool _notificationsEnabled = true;
  ReminderTapTarget? _unresolvedTap;
  ReminderSlot? _pendingAlert;

  String? get elderlyUserId => _elderlyUserId;
  bool get isLoading => _isLoading;
  bool get notificationsEnabled => _notificationsEnabled;

  /// Active reminders first, soonest next time first.
  List<Reminder> get reminders {
    final now = _clock();
    DateTime? next(Reminder r) =>
        r.isActive ? ReminderSchedule.nextAfter(r, now) : null;
    return [..._reminders]..sort((a, b) {
      final na = next(a), nb = next(b);
      if (na == null || nb == null) {
        if (na == nb) return a.title.compareTo(b.title);
        return na == null ? 1 : -1;
      }
      return na.compareTo(nb);
    });
  }

  /// Every time an active reminder rings on [day], earliest first, with
  /// what was done (Taken, Done, Snoozed). The calendar shows these.
  List<ReminderSlot> slotsOn(DateTime day) => [
    for (final reminder in _reminders.where((r) => r.isActive))
      if (ReminderSchedule.on(reminder, day) case final at?)
        ReminderSlot(
          reminder: reminder,
          scheduledAt: at,
          occurrence:
              _occurrences[ReminderOccurrence.idFor(reminder.reminderId, at)],
        ),
  ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  /// The calendar: appointments (seeing the doctor, meeting friends) on
  /// [day].
  List<ReminderSlot> appointmentsOn(DateTime day) => [
    for (final slot in slotsOn(day))
      if (slot.reminder.category == ReminderCategory.appointment) slot,
  ];

  /// Appointments still to come in the next [days] days, soonest first:
  /// shown at the top of Reminders and on the home screen, so nobody has
  /// to look for them on the calendar.
  List<ReminderSlot> upcomingAppointments({int days = 14}) {
    final now = _clock();
    final until = now.add(Duration(days: days));
    return [
      for (final reminder in _reminders)
        if (reminder.isActive &&
            reminder.category == ReminderCategory.appointment)
          if (ReminderSchedule.nextAfter(reminder, now) case final at?
              when at.isBefore(until))
            ReminderSlot(reminder: reminder, scheduledAt: at),
    ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  /// The daily routine under the calendar: medicine, meals, sleep time and
  /// any other task that is not an appointment, by time of day.
  List<Reminder> get routine {
    int minutes(Reminder r) =>
        r.startDateTime.hour * 60 + r.startDateTime.minute;
    return [
      for (final r in _reminders)
        if (r.isActive && r.category != ReminderCategory.appointment) r,
    ]..sort((a, b) => minutes(a).compareTo(minutes(b)));
  }

  /// Today's time of a routine task, with what was done; `null` when it
  /// does not ring today.
  ReminderSlot? todaySlotOf(Reminder reminder) {
    final at = ReminderSchedule.on(reminder, _clock());
    return at == null ? null : slotFor(reminder.reminderId, at);
  }

  /// How much of today's routine is done.
  ({int done, int total}) get routineProgress {
    var done = 0, total = 0;
    for (final reminder in routine) {
      final slot = todaySlotOf(reminder);
      if (slot == null) continue;
      total++;
      if (slot.occurrence?.isDone ?? false) done++;
    }
    return (done: done, total: total);
  }

  /// Reminders that are switched off (not on the calendar).
  List<Reminder> get turnedOff =>
      _reminders.where((r) => !r.isActive).toList()
        ..sort((a, b) => a.title.compareTo(b.title));

  DateTime? nextTriggerOf(Reminder reminder) =>
      reminder.isActive ? ReminderSchedule.nextAfter(reminder, _clock()) : null;

  /// The next active reminder still to come (FR3.14).
  ReminderSlot? get nextUpcoming {
    final now = _clock();
    ReminderSlot? best;
    for (final reminder in _reminders.where((r) => r.isActive)) {
      final at = ReminderSchedule.nextAfter(reminder, now);
      if (at != null && (best == null || at.isBefore(best.scheduledAt))) {
        best = ReminderSlot(reminder: reminder, scheduledAt: at);
      }
    }
    return best;
  }

  /// Reminders that have rung within [dueWindow] and still need an answer,
  /// including snoozed ones whose snooze time has passed.
  List<ReminderSlot> get dueNow {
    final now = _clock();
    final due = <ReminderSlot>[];
    for (final reminder in _reminders.where((r) => r.isActive)) {
      final slot = latestSlotOf(reminder);
      if (slot == null || now.difference(slot.scheduledAt) > dueWindow) {
        continue;
      }
      // A time that had already passed when the reminder was made (e.g.
      // a daily 6 am task added at noon) never rang: not due.
      if (slot.scheduledAt.isBefore(reminder.createdAt)) continue;
      final occurrence = slot.occurrence;
      final snoozedUntil = occurrence?.snoozedUntil;
      final isDue = switch (slot.status) {
        OccurrenceStatus.pending => true,
        OccurrenceStatus.snoozed =>
          snoozedUntil == null || !snoozedUntil.isAfter(now),
        OccurrenceStatus.taken || OccurrenceStatus.completed => false,
      };
      if (isDue) due.add(slot);
    }
    return due..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  /// The most recent activation of [reminder], or `null` if it has not rung.
  ReminderSlot? latestSlotOf(Reminder reminder) {
    final at = ReminderSchedule.latestAtOrBefore(reminder, _clock());
    return at == null ? null : slotFor(reminder.reminderId, at);
  }

  /// Current state of one activation, or `null` if the reminder was deleted.
  ReminderSlot? slotFor(String reminderId, DateTime scheduledAt) {
    for (final reminder in _reminders) {
      if (reminder.reminderId == reminderId) {
        return ReminderSlot(
          reminder: reminder,
          scheduledAt: scheduledAt,
          occurrence:
              _occurrences[ReminderOccurrence.idFor(reminderId, scheduledAt)],
        );
      }
    }
    return null;
  }

  /// A reminder the user opened from a notification; the home screen shows
  /// it and calls [takePendingAlert].
  ReminderSlot? get pendingAlert => _pendingAlert;

  ReminderSlot? takePendingAlert() {
    final alert = _pendingAlert;
    _pendingAlert = null;
    return alert;
  }

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _elderlyUserId) return;
    _remindersSubscription?.cancel();
    _occurrencesSubscription?.cancel();
    _minuteTicker?.cancel();
    _elderlyUserId = elderlyUserId;
    _reminders = const [];
    _occurrences = const {};
    _pendingAlert = null;
    _isLoading = elderlyUserId != null;
    notifyListeners();
    _syncLiveUpdate();
    // Only this user's reminders ring on this phone.
    unawaited(_reminderRepository.cancelOtherUsers(elderlyUserId));
    if (elderlyUserId == null) return;

    _remindersSubscription = _reminderRepository
        .watchReminders(elderlyUserId)
        .listen((reminders) {
          _reminders = reminders;
          _isLoading = false;
          _resolveUnresolvedTap();
          notifyListeners();
          _syncLiveUpdate();
          unawaited(_checkMissedMedication());
        });
    _occurrencesSubscription = _reminderRepository
        .watchOccurrences(elderlyUserId)
        .listen((occurrences) {
          _occurrences = {for (final o in occurrences) o.occurrenceId: o};
          notifyListeners();
          unawaited(_checkMissedMedication());
        });
    // "Due now" and "next" depend on the clock.
    _minuteTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      notifyListeners();
      _syncLiveUpdate();
      unawaited(_checkMissedMedication());
    });

    final launchTap = _notificationService.takeLaunchTap();
    if (launchTap != null) _onNotificationTap(launchTap);
    unawaited(_syncAfterSignIn(elderlyUserId));
  }

  Future<void> refreshNotificationPermission() async {
    _notificationsEnabled = await _notificationService
        .areNotificationsEnabled();
    notifyListeners();
  }

  /// After saving an alarm reminder: lets it show full screen (Android
  /// 14+ asks once; earlier versions allow it).
  Future<void> requestAlarmPermission() async {
    try {
      await _notificationService.requestFullScreenPermission();
    } catch (e) {
      debugPrint('Full-screen permission: $e');
    }
  }

  Future<void> requestNotificationPermission() async {
    _notificationsEnabled = await _notificationService.requestPermission();
    notifyListeners();
  }

  /// Doses being marked done right now (by occurrence id), so a double
  /// tap, or Taken on the notification and in the app, counts once.
  final Set<String> _markingDone = {};

  /// Marks the occurrence Taken (medication) or Completed (FR3.8, FR3.9).
  /// A dose already taken is not counted again (medicine stock goes down
  /// once per dose).
  Future<ReminderError?> markDone(ReminderSlot slot) async {
    final reminder = slot.reminder;
    final id = ReminderOccurrence.idFor(reminder.reminderId, slot.scheduledAt);
    if (!_markingDone.add(id)) return null;
    try {
      return await _markDone(slot);
    } finally {
      _markingDone.remove(id);
    }
  }

  Future<ReminderError?> _markDone(ReminderSlot slot) async {
    final reminder = slot.reminder;
    final id = ReminderOccurrence.idFor(reminder.reminderId, slot.scheduledAt);
    final alreadyDone = _reminderRepository.isDone(reminder, slot.scheduledAt);
    final takeStock = reminder.isMedication && onMedicineTaken != null;
    // Stock is owed for this dose until it is taken off: kept across an
    // interruption, so Taken again finishes it (and never takes it twice).
    if (takeStock && !alreadyDone) {
      await _reminderRepository.setDosePending(id, true);
    }
    final error = await _guard(
      () => _reminderRepository.recordDone(
        reminder,
        slot.scheduledAt,
        now: _clock(),
      ),
    );
    if (error != null && takeStock && !alreadyDone) {
      await _reminderRepository.setDosePending(id, false);
    }
    if (error == null &&
        takeStock &&
        _reminderRepository.pendingDoses().contains(id)) {
      try {
        await onMedicineTaken!(reminder, id);
        await _reminderRepository.setDosePending(id, false);
      } catch (e) {
        debugPrint('Medicine stock not updated yet: $e');
      }
    }
    // Taken after all: the caregivers' missed-medication alert is resolved.
    final userId = _elderlyUserId;
    final events = safetyEvents;
    if (error == null && userId != null && events != null) {
      final missed = events.eventWithKey(
        _missedKey(userId, slot.reminder.reminderId, slot.scheduledAt),
      );
      if (missed != null && missed.eventStatus == SafetyEventStatus.recorded) {
        await events.resolveEvent(missed.eventId, _clock());
      }
    }
    return error;
  }

  static String _missedKey(
    String userId,
    String reminderId,
    DateTime scheduledAt,
  ) =>
      '$userId-missedMedication-$reminderId-'
      '${scheduledAt.millisecondsSinceEpoch}';

  bool _checkingMissed = false;

  /// Runs the minute's missed-medication check now (tests).
  @visibleForTesting
  Future<void> checkMissedMedicationNow() => _checkMissedMedication();

  /// Alerts linked caregivers once for each medication not marked Taken
  /// [missedMedicationAfter] after it rang or its snooze ended.
  Future<void> _checkMissedMedication() async {
    final userId = _elderlyUserId;
    final events = safetyEvents;
    if (userId == null || events == null || _checkingMissed) return;
    _checkingMissed = true;
    try {
      final now = _clock();
      for (final reminder in _reminders) {
        if (!reminder.isActive ||
            reminder.category != ReminderCategory.medication) {
          continue;
        }
        final slot = latestSlotOf(reminder);
        if (slot == null ||
            // A dose time before the reminder existed was never missed.
            slot.scheduledAt.isBefore(reminder.createdAt) ||
            slot.status == OccurrenceStatus.taken ||
            slot.status == OccurrenceStatus.completed ||
            now.difference(slot.scheduledAt) > missedMedicationWindow) {
          continue;
        }
        final from = slot.occurrence?.snoozedUntil ?? slot.scheduledAt;
        if (now.isBefore(from.add(missedMedicationAfter))) continue;
        final key = _missedKey(userId, reminder.reminderId, slot.scheduledAt);
        if (events.eventWithKey(key) != null) continue;
        await events.recordEvent(
          SafetyEvent(
            // One id per missed dose (the user, the medicine and its
            // time), never shared by two medicines missed together.
            eventId: key,
            elderlyUserId: userId,
            eventType: SafetyEventType.missedMedication,
            triggerSource: 'medication_reminder',
            triggeredAt: now,
            idempotencyKey: key,
            detail: reminder.title,
          ),
        );
      }
    } finally {
      _checkingMissed = false;
    }
  }

  /// Snooze is offered only this long after a reminder rang (or its snooze
  /// ended): later it is a missed dose, not something to put off.
  static const Duration snoozeAllowedFor = missedMedicationAfter;

  /// How late [slot] is now (`Duration.zero` when not late yet).
  Duration lateBy(ReminderSlot slot) {
    final from = slot.occurrence?.snoozedUntil ?? slot.scheduledAt;
    final late = _clock().difference(from);
    return late.isNegative ? Duration.zero : late;
  }

  /// Whether Snooze still makes sense for [slot].
  bool canSnooze(ReminderSlot slot) {
    if (!slot.reminder.isActive || slot.occurrence?.isDone == true) {
      return false;
    }
    final now = _clock();
    final from = slot.occurrence?.snoozedUntil ?? slot.scheduledAt;
    return !now.isBefore(from) && now.isBefore(from.add(snoozeAllowedFor));
  }

  Future<ReminderError?> snooze(ReminderSlot slot) async {
    final current = slotFor(slot.reminder.reminderId, slot.scheduledAt);
    if (current == null ||
        !canSnooze(current) ||
        _reminderRepository.isDone(current.reminder, current.scheduledAt)) {
      return ReminderError.snoozeUnavailable;
    }
    return _snooze(current);
  }

  Future<ReminderError?> _snooze(ReminderSlot slot) => _guard(
    () => _reminderRepository.snooze(
      slot.reminder,
      slot.scheduledAt,
      notificationContentFor(slot.reminder),
      now: _clock(),
    ),
  );

  Future<ReminderError?> delete(Reminder reminder) =>
      _guard(() => _reminderRepository.deleteReminder(reminder));

  Future<ReminderError?> setActive(Reminder reminder, bool isActive) => _guard(
    () => _reminderRepository.saveReminder(
      reminder.copyWith(isActive: isActive, updatedAt: _clock()),
      notificationContentFor(reminder),
    ),
  );

  /// Notification text in the current app language.
  NotificationContent notificationContentFor(Reminder reminder) {
    final l10n = _strings();
    final category = reminder.category.label(l10n);
    final details = reminder.details?.trim();
    final body = (details == null || details.isEmpty)
        ? category
        : '$category • $details';
    return NotificationContent(
      alarm: reminder.alarm,
      title: reminder.title,
      // A meal asks for a photo when the notification is opened.
      body: reminder.mealPhoto ? '$body • ${l10n.mealPhotoNotify}' : body,
      doneActionLabel: switch (reminder.category) {
        ReminderCategory.medication => l10n.takenButton,
        ReminderCategory.appointment => l10n.appointmentGoingButton,
        ReminderCategory.dailyTask => l10n.completedButton,
      },
      // An appointment is not "snoozed": the user is reminded again.
      snoozeActionLabel: reminder.category == ReminderCategory.appointment
          ? l10n.appointmentLaterButton(reminder.snoozeMinutes)
          : l10n.snoozeButton(reminder.snoozeMinutes),
      leaveTitle: reminder.leaveReminder == null
          ? null
          : l10n.leaveNowTitle(reminder.title),
      leaveBody: reminder.leaveReminder == null
          ? null
          : l10n.leaveNowBody(
              DateFormat.jm(l10n.localeName).format(reminder.startDateTime),
            ),
    );
  }

  /// Re-creates notifications so they use the newly selected language.
  Future<void> onLanguageChanged() => rescheduleNotifications();

  /// Schedules every reminder again, e.g. after reminders were restored
  /// from the cloud onto this phone.
  Future<void> rescheduleNotifications() async {
    final userId = _elderlyUserId;
    if (userId == null) return;
    await _reminderRepository.rescheduleAll(userId, notificationContentFor);
  }

  Future<void> _syncAfterSignIn(String elderlyUserId) async {
    await refreshNotificationPermission();
    await _reminderRepository.rescheduleAll(
      elderlyUserId,
      notificationContentFor,
    );
  }

  void _onNotificationTap(NotificationTap tap) {
    final target = ReminderRepository.decodeTap(tap);
    if (target == null) return;
    _unresolvedTap = target;
    if (!_isLoading && _elderlyUserId != null) {
      _resolveUnresolvedTap();
      notifyListeners();
    }
  }

  void _resolveUnresolvedTap() {
    final target = _unresolvedTap;
    if (target == null) return;
    _unresolvedTap = null;

    final reminder = _reminders
        .where((r) => r.reminderId == target.reminderId)
        .firstOrNull;
    if (reminder == null) return;
    final scheduledAt =
        target.scheduledAt ??
        ReminderSchedule.latestAtOrBefore(reminder, _clock()) ??
        reminder.startDateTime;
    final slot = slotFor(reminder.reminderId, scheduledAt)!;

    switch (target.actionId) {
      case NotificationService.doneActionId:
        unawaited(markDone(slot));
      case NotificationService.snoozeActionId:
        if (canSnooze(slot)) {
          unawaited(snooze(slot));
        } else if (reminder.isActive && slot.occurrence?.isDone != true) {
          _pendingAlert = slot;
        }
      default:
        _pendingAlert = slot;
    }
  }

  Future<ReminderError?> _guard(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on ReminderException catch (e) {
      return e.error;
    }
  }

  /// What the countdown notification currently shows, so it is only replaced
  /// when the next reminder changes.
  String? _liveKey;

  /// Points the countdown notification at the next reminder: Android shows it
  /// from [LiveUpdateService.lead] before, also when the app is closed.
  void _syncLiveUpdate() {
    final live = liveUpdates;
    if (live == null) return;
    final next = _elderlyUserId == null ? null : nextUpcoming;
    final reminder = next?.reminder;
    final key = next == null
        ? null
        : '${reminder!.reminderId}|${next.scheduledAt}|${reminder.title}|'
              '${reminder.category.name}';
    if (key == _liveKey) return;
    _liveKey = key;
    if (next == null) {
      unawaited(live.clear());
    } else {
      unawaited(
        live.showCountdown(
          title: next.reminder.title,
          text: next.reminder.category.label(_strings()),
          dueAt: next.scheduledAt,
        ),
      );
    }
  }

  @override
  void dispose() {
    _tapSubscription.cancel();
    _remindersSubscription?.cancel();
    _occurrencesSubscription?.cancel();
    _minuteTicker?.cancel();
    super.dispose();
  }
}
