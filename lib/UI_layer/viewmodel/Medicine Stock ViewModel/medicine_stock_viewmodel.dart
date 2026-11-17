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
  /// not regular.
  int? daysLeft(Reminder reminder) {
    final stock = _stock[reminder.reminderId];
    final perDay = dosesPerDay(reminder);
    if (stock == null || perDay == null || stock.perDose <= 0) return null;
    return (stock.left / stock.perDose / perDay).floor();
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
    await _warnIfLow(reminder);
  }

  Future<void> stopTracking(Reminder reminder) async {
    await _repository.remove(reminder.reminderId);
    _stock = {..._stock}..remove(reminder.reminderId);
    notifyListeners();
  }

  /// A medication reminder was marked Taken: one dose fewer.
  Future<void> doseTaken(Reminder reminder) async {
    final stock = _stock[reminder.reminderId];
    if (stock == null || !reminder.isMedication) return;
    final next = stock.copyWith(
      left: (stock.left - stock.perDose).clamp(0, 1 << 30),
    );
    await _repository.save(next);
    _stock = {..._stock, reminder.reminderId: next};
    notifyListeners();
    await _warnIfLow(reminder);
  }

  Future<void> _warnIfLow(Reminder reminder) async {
    final stock = _stock[reminder.reminderId];
    if (stock == null || stock.lowNotified || !isLow(reminder)) return;
    final marked = stock.copyWith(lowNotified: true);
    await _repository.save(marked);
    _stock = {..._stock, reminder.reminderId: marked};
    notifyListeners();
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
    final now = _clock();
    await _safetyEvents.recordEvent(
      SafetyEvent(
        eventId:
            '${reminder.elderlyUserId}-lowMedicine-${now.microsecondsSinceEpoch}',
        elderlyUserId: reminder.elderlyUserId,
        eventType: SafetyEventType.medicineRunningLow,
        triggerSource: 'medicine_stock',
        triggeredAt: now,
        idempotencyKey:
            '${reminder.elderlyUserId}-lowMedicine-${reminder.reminderId}-'
            '${stock.setAt.millisecondsSinceEpoch}',
        detail: reminder.title,
      ),
    );
  }
}
