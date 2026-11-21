import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
// latest_all includes alias zones such as GMT and Asia/Kuala_Lumpur.
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// How a scheduled notification repeats. Repeating is handled by Android, so
/// reminders keep firing even when the app is closed.
enum NotificationRepeat { none, daily, weekly }

/// A notification (or one of its action buttons) the user tapped.
class NotificationTap {
  const NotificationTap({this.payload, this.actionId});

  final String? payload;

  /// `null` when the notification body itself was tapped.
  final String? actionId;
}

/// Gateway to Android local notifications (flutter_local_notifications).
class LocalNotificationsExternal {
  late final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'smart_reminders';
  static const String _channelName = 'Reminders';
  static const String _fallbackTimezone = 'Asia/Kuala_Lumpur';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Initialises the plugin and time zones. [onTap] receives taps while the
  /// app is running; the returned tap (if any) is the one that launched it.
  Future<NotificationTap?> initialise(
    void Function(NotificationTap tap) onTap,
  ) async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(await _deviceLocation());

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(
        NotificationTap(payload: response.payload, actionId: response.actionId),
      ),
    );

    // Created up front so FCM safety alerts (sent while the app is closed)
    // use the high-importance channel too.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'safety_alerts',
            'Safety alerts',
            description: 'Safe-Zone and emergency warnings',
            importance: Importance.max,
          ),
        );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp != true || response == null) {
      return null;
    }
    return NotificationTap(
      payload: response.payload,
      actionId: response.actionId,
    );
  }

  /// The device time zone, falling back to Malaysia time and then UTC.
  Future<tz.Location> _deviceLocation() async {
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      return tz.getLocation(timezone.identifier);
    } catch (e) {
      debugPrint('Device timezone unavailable ($e); using $_fallbackTimezone.');
    }
    try {
      return tz.getLocation(_fallbackTimezone);
    } catch (_) {
      return tz.UTC;
    }
  }

  /// Asks for the Android 13+ notification permission when needed.
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  /// Android 14+: full-screen alerts need the user's permission; earlier
  /// versions allow them. Opens the setting only when not yet allowed.
  Future<bool> requestFullScreenPermission() async {
    try {
      return await _android?.requestFullScreenIntentPermission() ?? false;
    } catch (e) {
      debugPrint('Full-screen permission not requested: $e');
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  Future<void> schedule({
    required int id,
    required DateTime at,
    required NotificationRepeat repeat,
    required String title,
    required String body,
    required String payload,
    required List<({String id, String label})> actions,
    bool alarm = false,
  }) async {
    final canBeExact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      title: title,
      body: body,
      payload: payload,
      androidScheduleMode: canBeExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: switch (repeat) {
        NotificationRepeat.none => null,
        NotificationRepeat.daily => DateTimeComponents.time,
        NotificationRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
      },
      notificationDetails: NotificationDetails(
        android: alarm
            ? _alarmDetails(body, actions)
            : AndroidNotificationDetails(
                _channelId,
                _channelName,
                channelDescription:
                    'Medication, appointment and daily task reminders',
                importance: Importance.max,
                priority: Priority.high,
                category: AndroidNotificationCategory.reminder,
                styleInformation: BigTextStyleInformation(body),
                actions: _actions(actions),
              ),
      ),
    );
  }

  static List<AndroidNotificationAction> _actions(
    List<({String id, String label})> actions,
  ) => [
    for (final action in actions)
      AndroidNotificationAction(
        action.id,
        action.label,
        showsUserInterface: true,
      ),
  ];

  /// How long an alarm reminder rings before it stops by itself (it is
  /// then still in the app's "Due now", and missed medicine still alerts
  /// caregivers).
  static const Duration alarmRingFor = Duration(minutes: 1);

  /// A reminder that rings like a clock alarm: the full-screen reminder
  /// over the lock screen (the screen turns on), the phone's alarm tone
  /// on the alarm volume, so it is heard on silent too, repeated until
  /// Taken / Done / Snooze or [alarmRingFor].
  static AndroidNotificationDetails _alarmDetails(
    String body,
    List<({String id, String label})> actions,
  ) => AndroidNotificationDetails(
    'reminder_alarms',
    'Reminder alarms',
    channelDescription: 'Reminders that ring like an alarm clock',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.alarm,
    fullScreenIntent: true,
    visibility: NotificationVisibility.public,
    sound: const UriAndroidNotificationSound(
      'content://settings/system/alarm_alert',
    ),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    // FLAG_INSISTENT: repeat the sound until answered.
    additionalFlags: Int32List.fromList([4]),
    timeoutAfter: alarmRingFor.inMilliseconds,
    styleInformation: BigTextStyleInformation(body),
    actions: _actions(actions),
  );

  /// Shows a new in-app message (used while the app is in the background).
  Future<void> showMessage({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'messages',
          'Messages',
          channelDescription: 'Messages from family and caregivers',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.message,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  /// Shows a high-priority safety notification immediately, as a pop-up
  /// also while the app is open.
  Future<void> showSafetyAlert({
    required int id,
    required String title,
    required String body,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'safety_alerts',
          'Safety alerts',
          channelDescription: 'Safe-Zone and emergency warnings',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  /// Shows an ongoing emergency notification whose sound is the phone's
  /// alarm tone, played on the alarm audio stream and repeated until the
  /// notification is cancelled.
  Future<void> showAlarm({
    required int id,
    required String title,
    required String body,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'emergency_alarm',
          'Emergency alarm',
          channelDescription: 'Audible alarm after a possible fall',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          sound: const UriAndroidNotificationSound(
            'content://settings/system/alarm_alert',
          ),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          // FLAG_INSISTENT: repeat the sound until cancelled.
          additionalFlags: Int32List.fromList([4]),
          ongoing: true,
          autoCancel: false,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  /// Shows medical information that can be read on the lock screen
  /// (public visibility), silently, until it is cancelled.
  Future<void> showLockScreenInfo({
    required int id,
    required String title,
    required String body,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'medical_card',
          'Medical card',
          channelDescription: 'Medical information shown on the lock screen during an emergency',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          enableVibration: false,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
