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
  }) : _clock = clock ?? DateTime.now {
    _tapSubscription = _notificationService.taps.listen(_onNotificationTap);
  }

  /// Missed medication alerts to linked caregivers; `null` without them.
  final SafetyEventRepository? safetyEvents;

  /// A medication reminder was marked Taken (refill counting).
  final Future<void> Function(Reminder reminder)? onMedicineTaken;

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

  Future<void> requestNotificationPermission() async {
    _notificationsEnabled = await _notificationService.requestPermission();
    notifyListeners();
  }

  /// Marks the occurrence Taken (medication) or Completed (FR3.8, FR3.9).
  Future<ReminderError?> markDone(ReminderSlot slot) async {
    final error = await _guard(
      () => _reminderRepository.recordDone(
        slot.reminder,
        slot.scheduledAt,
        now: _clock(),
      ),
    );
    if (error == null && slot.reminder.isMedication) {
      await onMedicineTaken?.call(slot.reminder);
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
            eventId: '$userId-${now.microsecondsSinceEpoch}',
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

  Future<ReminderError?> snooze(ReminderSlot slot) => _guard(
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
    return NotificationContent(
      title: reminder.title,
      body: (details == null || details.isEmpty)
          ? category
          : '$category • $details',
      doneActionLabel: reminder.isMedication
          ? l10n.takenButton
          : l10n.completedButton,
      snoozeActionLabel: l10n.snoozeButton(reminder.snoozeMinutes),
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
        unawaited(snooze(slot));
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
