import 'package:flutter/foundation.dart';

import '../Notification Service/notification.dart';

/// Audible emergency alarm (FR1.16): an ongoing notification that repeats
/// the phone's alarm tone on the alarm audio stream until it is stopped.
class AlarmService {
  final NotificationService notificationService;

  AlarmService(this.notificationService);

  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> start({required String title, required String body}) async {
    if (_isPlaying) return;
    _isPlaying = true;
    try {
      await notificationService.showAlarm(title: title, body: body);
    } on Exception catch (e) {
      // The visual and spoken emergency status still continue.
      debugPrint('Alarm sound unavailable: $e');
    }
  }

  Future<void> stop() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    try {
      await notificationService.cancelAlarm();
    } on Exception catch (e) {
      debugPrint('Could not stop the alarm: $e');
    }
  }
}
