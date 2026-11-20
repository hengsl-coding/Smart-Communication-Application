import 'package:usage_stats/usage_stats.dart';

/// The phone switching its screen on (`true`) or off (`false`) at [at].
typedef ScreenEvent = ({DateTime at, bool on});

/// Gateway to Android's usage statistics (usage_stats): when the screen
/// was switched on and off. Reading them needs "Usage access", which the
/// user turns on once for the app in the phone's settings.
class UsageStatsExternal {
  // Android's event codes for the screen becoming interactive and not.
  static const _screenOn = 15;
  static const _screenOff = 16;

  Future<bool> hasAccess() async =>
      await UsageStats.checkUsagePermission() ?? false;

  /// Opens the phone's "Usage access" page for this app.
  Future<void> requestAccess() => UsageStats.grantUsagePermission();

  /// Screen on and off events between [start] and [end], oldest first.
  Future<List<ScreenEvent>> screenEvents(DateTime start, DateTime end) async {
    final events = await UsageStats.queryEvents(start, end);
    final result = <ScreenEvent>[];
    for (final event in events) {
      final type = int.tryParse(event.eventType ?? '');
      final millis = int.tryParse(event.timeStamp ?? '');
      if (millis == null || (type != _screenOn && type != _screenOff)) {
        continue;
      }
      result.add((
        at: DateTime.fromMillisecondsSinceEpoch(millis),
        on: type == _screenOn,
      ));
    }
    return result..sort((a, b) => a.at.compareTo(b.at));
  }
}
