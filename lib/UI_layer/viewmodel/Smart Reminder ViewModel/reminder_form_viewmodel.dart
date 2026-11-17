import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Reminder Repository/reminder.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../form_validators.dart';

/// Reminder details recognised from a voice command (CREATE_REMINDER). The
/// form opens prefilled and nothing is saved until the user taps Save.
class ReminderDraft {
  const ReminderDraft({
    this.title,
    this.category,
    this.date,
    this.hour,
    this.minute,
    this.recurrence,
  });

  final String? title;
  final ReminderCategory? category;
  final DateTime? date;
  final int? hour;
  final int? minute;
  final ReminderRecurrence? recurrence;
}

/// Create / edit form state for one reminder (FR3.1 – FR3.5).
class ReminderFormViewModel extends ChangeNotifier {
  ReminderFormViewModel({
    required this._reminderRepository,
    required this._contentFor,
    required this.elderlyUserId,
    required bool defaultReadAloud,
    this.existing,
    ReminderDraft? draft,
    DateTime Function()? clock,
    this._uuid = const Uuid(),
  }) : _clock = clock ?? DateTime.now {
    final reminder = existing;
    if (reminder != null) {
      _category = reminder.category;
      title = reminder.title;
      details = reminder.details ?? '';
      _date = DateTime(
        reminder.startDateTime.year,
        reminder.startDateTime.month,
        reminder.startDateTime.day,
      );
      _hour = reminder.startDateTime.hour;
      _minute = reminder.startDateTime.minute;
      _recurrence = reminder.recurrence;
      _snoozeMinutes = reminder.snoozeMinutes;
      _readAloud = reminder.readAloud;
      _leaveMinutes = reminder.leaveMinutesBefore;
    } else {
      // Default to the next whole hour today (tomorrow after 11 p.m.).
      final next = _clock().add(const Duration(hours: 1));
      _date = DateTime(next.year, next.month, next.day);
      _hour = next.hour;
      _minute = 0;
      _readAloud = defaultReadAloud;
      if (draft != null) _applyDraft(draft);
    }
  }

  static const List<int> snoozeOptions = [5, 10, 15, 30];

  /// "Time to leave" choices for appointments, in minutes before.
  static const List<int> leaveOptions = [15, 30, 45, 60, 90];

  void _applyDraft(ReminderDraft draft) {
    title = draft.title ?? title;
    _category = draft.category ?? _category;
    _recurrence = draft.recurrence ?? _recurrence;
    final hour = draft.hour;
    if (hour != null) {
      _hour = hour;
      _minute = draft.minute ?? 0;
    }
    final date = draft.date;
    if (date != null) {
      _date = DateTime(date.year, date.month, date.day);
    } else if (hour != null) {
      // A time without a date means its next occurrence.
      final now = _clock();
      final today = DateTime(now.year, now.month, now.day);
      _date = _startOn(today).isAfter(now)
          ? today
          : today.add(const Duration(days: 1));
    }
  }

  DateTime _startOn(DateTime day) =>
      DateTime(day.year, day.month, day.day, _hour, _minute);

  final ReminderRepository _reminderRepository;
  final NotificationContent Function(Reminder reminder) _contentFor;
  final DateTime Function() _clock;
  final Uuid _uuid;
  final String elderlyUserId;
  final Reminder? existing;

  String title = '';
  String details = '';
  ReminderCategory _category = ReminderCategory.medication;
  late DateTime _date;
  late int _hour;
  late int _minute;
  ReminderRecurrence _recurrence = ReminderRecurrence.daily;
  int _snoozeMinutes = 10;
  late bool _readAloud;
  int? _leaveMinutes;
  bool _isSaving = false;
  ReminderError? _saveError;

  bool get isEditing => existing != null;
  ReminderCategory get category => _category;
  DateTime get date => _date;
  int get hour => _hour;
  int get minute => _minute;
  ReminderRecurrence get recurrence => _recurrence;
  int get snoozeMinutes => _snoozeMinutes;
  bool get readAloud => _readAloud;

  /// Minutes before an appointment for "time to leave"; `null`: off.
  int? get leaveMinutes => _leaveMinutes;

  void setLeaveMinutes(int? value) {
    _leaveMinutes = value;
    notifyListeners();
  }

  int? get _leaveToSave =>
      _category == ReminderCategory.appointment ? _leaveMinutes : null;
  bool get isSaving => _isSaving;
  ReminderError? get saveError => _saveError;

  DateTime get startDateTime =>
      DateTime(_date.year, _date.month, _date.day, _hour, _minute);

  FieldError? get titleError => FormValidators.required(title);

  /// A one-time reminder must be in the future (constraint C1). Repeating
  /// reminders may start in the past; they ring at the next matching time.
  FieldError? get dateTimeError =>
      _recurrence == ReminderRecurrence.once && !startDateTime.isAfter(_clock())
      ? FieldError.pastDateTime
      : null;

  bool get isValid => titleError == null && dateTimeError == null;

  void setCategory(ReminderCategory value) {
    _category = value;
    notifyListeners();
  }

  void setDate(DateTime value) {
    _date = DateTime(value.year, value.month, value.day);
    notifyListeners();
  }

  void setTime(int hour, int minute) {
    _hour = hour;
    _minute = minute;
    notifyListeners();
  }

  void setRecurrence(ReminderRecurrence value) {
    _recurrence = value;
    notifyListeners();
  }

  void setSnoozeMinutes(int value) {
    _snoozeMinutes = value;
    notifyListeners();
  }

  void setReadAloud(bool value) {
    _readAloud = value;
    notifyListeners();
  }

  /// Returns `true` when the reminder was stored and scheduled.
  Future<bool> save() async {
    if (!isValid || _isSaving) return false;
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final now = _clock();
      final trimmedDetails = details.trim();
      final current = existing;
      final reminder = current != null
          ? current.copyWith(
              title: title.trim(),
              category: _category,
              details: trimmedDetails,
              clearDetails: trimmedDetails.isEmpty,
              startDateTime: startDateTime,
              recurrence: _recurrence,
              snoozeMinutes: _snoozeMinutes,
              readAloud: _readAloud,
              updatedAt: now,
              leaveMinutesBefore: _leaveToSave,
              clearLeave: _leaveToSave == null,
            )
          : Reminder(
              reminderId: _uuid.v4(),
              elderlyUserId: elderlyUserId,
              title: title.trim(),
              category: _category,
              details: trimmedDetails.isEmpty ? null : trimmedDetails,
              startDateTime: startDateTime,
              recurrence: _recurrence,
              snoozeMinutes: _snoozeMinutes,
              notificationId: await _reminderRepository
                  .allocateNotificationId(),
              readAloud: _readAloud,
              createdAt: now,
              updatedAt: now,
              leaveMinutesBefore: _leaveToSave,
            );
      await _reminderRepository.saveReminder(reminder, _contentFor(reminder));
      return true;
    } on ReminderException catch (e) {
      _saveError = e.error;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
