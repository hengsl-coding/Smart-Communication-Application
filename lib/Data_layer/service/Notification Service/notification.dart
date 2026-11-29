import 'dart:async';

import '../../../External_services/Local Notifications/ln.dart';

export '../../../External_services/Local Notifications/ln.dart'
    show NotificationRepeat, NotificationTap;

/// Localised text shown on a reminder notification and its buttons.
class NotificationContent {
  const NotificationContent({
    required this.title,
    required this.body,
    required this.doneActionLabel,
    required this.snoozeActionLabel,
    this.leaveTitle,
    this.leaveBody,
    this.alarm = false,
  });

  /// Rings like a clock alarm (see Reminder.alarm).
  final bool alarm;

  final String title;
  final String body;
  final String doneActionLabel;
  final String snoozeActionLabel;

  /// The "time to leave" notification of an appointment, if it has one.
  final String? leaveTitle;
  final String? leaveBody;
}

/// Schedules, cancels and reports taps on local reminder notifications.
/// These are local notifications on the elderly user's own phone; remote
/// caregiver alerts will use Firebase Cloud Messaging in a later increment.
class NotificationService {
  final LocalNotificationsExternal localNotificationsExternal;

  NotificationService(this.localNotificationsExternal);

  static const String doneActionId = 'done';
  static const String snoozeActionId = 'snooze';

  final StreamController<NotificationTap> _taps =
      StreamController<NotificationTap>.broadcast();
  NotificationTap? _launchTap;

  /// Taps received while the app is running.
  Stream<NotificationTap> get taps => _taps.stream;

  Future<void> initialise() async {
    _launchTap = await localNotificationsExternal.initialise(_taps.add);
  }

  /// The tap that launched the app, returned only once.
  NotificationTap? takeLaunchTap() {
    final tap = _launchTap;
    _launchTap = null;
    return tap;
  }

  Future<bool> requestPermission() =>
      localNotificationsExternal.requestPermission();

  /// Android 14+: allows alarm reminders to show full screen over the
  /// lock screen (opens the setting once if needed).
  Future<bool> requestFullScreenPermission() =>
      localNotificationsExternal.requestFullScreenPermission();

  Future<bool> areNotificationsEnabled() =>
      localNotificationsExternal.areNotificationsEnabled();

  Future<void> schedule({
    required int id,
    required DateTime at,
    required NotificationRepeat repeat,
    required NotificationContent content,
    required String payload,
  }) {
    return localNotificationsExternal.schedule(
      id: id,
      at: at,
      repeat: repeat,
      title: content.title,
      body: content.body,
      payload: payload,
      alarm: content.alarm,
      actions: [
        (id: doneActionId, label: content.doneActionLabel),
        (id: snoozeActionId, label: content.snoozeActionLabel),
      ],
    );
  }

  /// A plain notification at [at] (no Taken / Snooze buttons), e.g.
  /// "time to leave" before an appointment.
  Future<void> scheduleNotice({
    required int id,
    required DateTime at,
    required NotificationRepeat repeat,
    required String title,
    required String body,
    required String payload,
  }) => localNotificationsExternal.schedule(
    id: id,
    at: at,
    repeat: repeat,
    title: title,
    body: body,
    payload: payload,
    actions: const [],
  );

  /// Safety alerts on the elderly user's own phone. Reminder notification
  /// ids are always >= 2, so this fixed id never collides with them.
  static const int safeZoneAlertId = 1;
  static const int emergencyAlarmId = 0;

  /// Possible-fall prompt shown when the app is in the background. Well
  /// above the ids reminders use in practice.
  static const int possibleFallAlertId = 99990;

  /// "Are you OK?" when the daily check-in time has passed.
  static const int checkInPromptId = 99985;

  /// "Please charge your phone".
  static const int lowBatteryId = 99965;

  /// "Your heart rate is very high" (from a linked smart watch).
  static const int highHeartRateId = 99960;

  /// "Your blood oxygen is low" (from a linked smart watch).
  static const int lowBloodOxygenId = 99955;

  /// A caregiver asks "Are you OK?".
  static const int checkRequestId = 99970;

  /// "Are you OK?" notifications: one per caregiver link, from this id up
  /// (98000 – 98499), so two caregivers' questions do not replace each
  /// other.
  static const int checkRequestBaseId = 98000;

  static int checkRequestIdFor(String linkId) {
    var hash = 0;
    for (final unit in linkId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return checkRequestBaseId + hash % 500;
  }

  /// "Running low" medicine warnings, from this id up (one per reminder).
  static const int medicineLowBaseId = 97000;

  /// The medical card on the lock screen during an emergency.
  static const int medicalCardId = 99975;

  /// Shows the medical card on the lock screen until it is cancelled.
  Future<void> showMedicalCard({required String title, required String body}) =>
      localNotificationsExternal.showLockScreenInfo(
        id: medicalCardId,
        title: title,
        body: body,
      );

  /// The automatic scam watch's warning about a chat message.
  static const int scamWatchAlertId = 99980;

  Future<void> showSafetyAlert({
    required int id,
    required String title,
    required String body,
  }) => localNotificationsExternal.showSafetyAlert(
    id: id,
    title: title,
    body: body,
  );

  /// Messages use one notification per conversation, from this id up.
  static const int messageAlertBaseId = 99000;

  Future<void> showMessage({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) => localNotificationsExternal.showMessage(
    id: id,
    title: title,
    body: body,
    payload: payload,
  );

  Future<void> showAlarm({required String title, required String body}) =>
      localNotificationsExternal.showAlarm(
        id: emergencyAlarmId,
        title: title,
        body: body,
      );

  Future<void> cancelAlarm() => cancel(emergencyAlarmId);

  Future<void> cancel(int id) => localNotificationsExternal.cancel(id);
}
