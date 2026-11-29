import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Medicine Stock Repository/medicine_stock.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/repository/Medicine Stock Repository/medicine_stock.dart';

/// Medicine refill reminders: tablets left per medication reminder, one
/// dose fewer each time it is marked Taken, and a "running low" warning to
/// the user and their caregivers at [lowAtDays] days left (once per
/// refill).
class MedicineStockViewModel extends ChangeNotifier {
  MedicineStockViewModel(
    this._repository, {
    required this._safetyEvents,
    required this._strings,
    this._notifications,
    this._clock = DateTime.now,
  }) : _stock = _repository.all();

  final MedicineStockRepository _repository;
  final SafetyEventRepository _safetyEvents;
  final AppLocalizations Function() _strings;
  final NotificationService? _notifications;
  final DateTime Function() _clock;

  /// Warn when this many days (or doses, for a one-off reminder) are left.
  static const int lowAtDays = 5;

  Map<String, MedicineStock> _stock;

  MedicineStock? stockOf(String reminderId) => _stock[reminderId];

  /// Doses a day for [reminder]'s schedule (`null`: not regular).
  static double? dosesPerDay(Reminder reminder) =>
      switch (reminder.recurrence) {
        ReminderRecurrence.daily => 1,
        ReminderRecurrence.weekly => 1 / 7,
        ReminderRecurrence.once => null,
      };

  /// About how many days the tablets last, or `null` when not tracked or
  /// not regular. Only whole doses count: 1 tablet left of a 2-tablet dose
  /// lasts 0 days.
  int? daysLeft(Reminder reminder) {
    final stock = _stock[reminder.reminderId];
    final perDay = dosesPerDay(reminder);
    if (stock == null || perDay == null || stock.perDose <= 0) return null;
    final doses = stock.left ~/ stock.perDose;
    return (doses / perDay).floor();
  }

  bool isLow(Reminder reminder) {
    final stock = _stock[reminder.reminderId];
    if (stock == null) return false;
    final days = daysLeft(reminder);
    return days != null
        ? days <= lowAtDays
        : stock.left <= stock.perDose * lowAtDays;
  }

  /// Sets the count (e.g. after a refill); warns again when it next runs
  /// low.
  Future<void> setStock(
    Reminder reminder, {
    required int left,
    int perDose = 1,
  }) async {
    final stock = MedicineStock(
      reminderId: reminder.reminderId,
      left: left < 0 ? 0 : left,
      perDose: perDose < 1 ? 1 : perDose,
      setAt: _clock(),
    );
    await _repository.save(stock);
    _stock = {..._stock, reminder.reminderId: stock};
    notifyListeners();
    try {
      await _warnIfLow(reminder);
    } catch (e) {
      // The new count is saved; the warning is tried again on the next dose.
      debugPrint('Running-low alert not saved yet: $e');
    }
  }

  Future<void> stopTracking(Reminder reminder) async {
    await _repository.remove(reminder.reminderId);
    _stock = {..._stock}..remove(reminder.reminderId);
    notifyListeners();
  }

  /// A medication reminder was marked Taken: one dose fewer. With
  /// [occurrenceId] (which dose), the same dose is taken off once, even if
  /// this runs again after an interruption.
  Future<void> doseTaken(Reminder reminder, {String? occurrenceId}) async {
    final stock = _stock[reminder.reminderId];
    if (stock == null || !reminder.isMedication) return;
    if (occurrenceId != null && stock.takenDoses.contains(occurrenceId)) {
      // Already taken off: only the warning may still be owed.
      await _warnIfLow(reminder);
      return;
    }
    final doses = [...stock.takenDoses, ?occurrenceId];
    final next = stock.copyWith(
      left: (stock.left - stock.perDose).clamp(0, 1 << 30),
      takenDoses: doses.length > MedicineStock.keepDoses
          ? doses.sublist(doses.length - MedicineStock.keepDoses)
          : doses,
    );
    await _repository.save(next);
    _stock = {..._stock, reminder.reminderId: next};
    notifyListeners();
    await _warnIfLow(reminder);
  }

  /// "Running low" once per refill: the caregivers' alert is saved first
  /// (its key is per refill, so a retry never doubles it), and the refill
  /// is marked as warned only after that, so a failed save is retried.
  Future<void> _warnIfLow(Reminder reminder) async {
    final stock = _stock[reminder.reminderId];
    if (stock == null || stock.lowNotified || !isLow(reminder)) return;
    final now = _clock();
    final key =
        '${reminder.elderlyUserId}-lowMedicine-${reminder.reminderId}-'
        '${stock.setAt.millisecondsSinceEpoch}';
    await _safetyEvents.recordEvent(
      SafetyEvent(
        // One id per medicine and refill, like the key.
        eventId: key,
        elderlyUserId: reminder.elderlyUserId,
        eventType: SafetyEventType.medicineRunningLow,
        triggerSource: 'medicine_stock',
        triggeredAt: now,
        idempotencyKey: key,
        detail: reminder.title,
      ),
    );
    final l10n = _strings();
    final days = daysLeft(reminder);
    try {
      await _notifications?.showSafetyAlert(
        id:
            NotificationService.medicineLowBaseId +
            reminder.notificationId % 1000,
        title: l10n.medicineLowTitle(reminder.title),
        body: days == null
            ? l10n.medicineLowBodyDoses(stock.left)
            : l10n.medicineLowBodyDays(days),
      );
    } catch (e) {
      debugPrint('Medicine low notification failed: $e');
    }
    final current = _stock[reminder.reminderId] ?? stock;
    final marked = current.copyWith(lowNotified: true);
    await _repository.save(marked);
    _stock = {..._stock, reminder.reminderId: marked};
    notifyListeners();
  }
}
