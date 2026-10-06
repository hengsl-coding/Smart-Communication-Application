import 'dart:async';

import '../../../External_services/Foreground Service/fs.dart';

/// What needs to keep running while the app is not on screen.
class MonitoringNeeds {
  const MonitoringNeeds({required this.fallDetection, required this.safeZone});

  static const MonitoringNeeds none = MonitoringNeeds(
    fallDetection: false,
    safeZone: false,
  );

  final bool fallDetection;
  final bool safeZone;

  bool get any => fallDetection || safeZone;

  @override
  bool operator ==(Object other) =>
      other is MonitoringNeeds &&
      other.fallDetection == fallDetection &&
      other.safeZone == safeZone;

  @override
  int get hashCode => Object.hash(fallDetection, safeZone);
}

/// Keeps fall detection and Safe-Zone monitoring running when the user
/// leaves the app, through a foreground service with an ongoing
/// notification. Requests are serialised so quick on/off changes cannot
/// leave the service in the wrong state.
class BackgroundMonitoringService {
  final ForegroundServiceExternal foregroundServiceExternal;

  BackgroundMonitoringService(this.foregroundServiceExternal);

  MonitoringNeeds _applied = MonitoringNeeds.none;
  String _appliedText = '';
  Future<void> _queue = Future.value();
  bool _isRunning = false;

  /// `true` while the foreground service is running.
  bool get isRunning => _isRunning;

  /// Starts, updates or stops the service to match [needs].
  Future<void> update(
    MonitoringNeeds needs, {
    required String title,
    required String text,
  }) {
    _queue = _queue.then((_) async {
      final label = '$title|$text';
      if (needs == _applied &&
          _isRunning == needs.any &&
          (!needs.any || label == _appliedText)) {
        return;
      }
      _applied = needs;
      _appliedText = label;
      if (!needs.any) {
        await foregroundServiceExternal.stop();
        _isRunning = false;
        return;
      }
      _isRunning = await foregroundServiceExternal.start(
        title: title,
        text: text,
        useLocation: needs.safeZone,
      );
    });
    return _queue;
  }
}
