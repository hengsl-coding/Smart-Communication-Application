import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Gateway to an Android foreground service (flutter_foreground_task).
///
/// Android stops motion-sensor events and limits location for apps in the
/// background. While this service runs, with its ongoing notification, the
/// app counts as in use, so the app's own sensor and location listeners
/// keep working when the user leaves the app (Chapter 3 §3.1.1, §3.1.2).
/// No separate background task runs; the service only keeps the app active.
class ForegroundServiceExternal {
  static const int _serviceId = 4100;
  bool _initialised = false;

  void _initialise() {
    if (_initialised) return;
    _initialised = true;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'safety_monitoring',
        channelName: 'Safety monitoring',
        channelDescription:
            'Shown while fall detection or the Safe Zone is being monitored',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
      ),
    );
  }

  Future<bool> get isRunning => FlutterForegroundTask.isRunningService;

  /// Starts the service, or updates its notification and service types if
  /// it is already running. Returns `false` when Android refused to start
  /// it (e.g. a missing permission).
  Future<bool> start({
    required String title,
    required String text,
    required bool useLocation,
  }) async {
    _initialise();
    final types = [
      ForegroundServiceTypes.health,
      if (useLocation) ForegroundServiceTypes.location,
    ];
    try {
      final ServiceRequestResult result;
      if (await FlutterForegroundTask.isRunningService) {
        // Service types can only change by restarting the service.
        await FlutterForegroundTask.stopService();
      }
      result = await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        serviceTypes: types,
        notificationTitle: title,
        notificationText: text,
        notificationIcon: const NotificationIcon(
          metaDataName:
              'my.edu.tarumt.smart_communication_app.NOTIFICATION_ICON',
        ),
      );
      return result is ServiceRequestSuccess;
    } catch (e) {
      debugPrint('Foreground service not started: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (e) {
      debugPrint('Foreground service not stopped: $e');
    }
  }
}
