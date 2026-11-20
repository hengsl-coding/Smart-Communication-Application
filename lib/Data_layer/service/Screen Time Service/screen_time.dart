import '../../../External_services/Usage Stats/us.dart';

export '../../../External_services/Usage Stats/us.dart' show ScreenEvent;

/// One day of phone use.
class ScreenTimeDay {
  const ScreenTimeDay({
    required this.day,
    required this.onScreen,
    required this.awake,
    required this.awakeOnScreen,
    required this.lateNight,
  });

  /// Midnight at the start of the day.
  final DateTime day;

  /// How long the screen was on that day (so far, for today).
  final Duration onScreen;

  /// The waking hours counted (7 am to 10 pm, or until now for today).
  final Duration awake;

  /// Screen-on time within the waking hours.
  final Duration awakeOnScreen;

  /// Screen-on time late at night (10 pm the evening before to 6 am).
  final Duration lateNight;

  /// Time away from the screen during the waking hours.
  Duration get offScreen {
    final off = awake - awakeOnScreen;
    return off.isNegative ? Duration.zero : off;
  }
}

/// Screen time for the Health tab: how long the phone's screen was on, and
/// how long the user spent away from it during the day.
class ScreenTimeService {
  ScreenTimeService(this._usage, {this._clock = DateTime.now});

  final UsageStatsExternal _usage;
  final DateTime Function() _clock;

  /// Waking hours, for "time away from the screen".
  static const int wakeHour = 7;
  static const int sleepHour = 22;

  /// Late-night use ends at this hour.
  static const int nightEndHour = 6;

  Future<bool> hasAccess() => _usage.hasAccess();
  Future<void> requestAccess() => _usage.requestAccess();

  /// The last [days] days, oldest first, today last.
  Future<List<ScreenTimeDay>> lastDays({int days = 7}) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final first = DateTime(today.year, today.month, today.day - (days - 1));
    // From the evening before the first day, for its late-night use.
    final from = DateTime(first.year, first.month, first.day - 1, sleepHour);
    final events = await _usage.screenEvents(from, now);
    return [
      for (var i = 0; i < days; i++)
        _dayOf(DateTime(first.year, first.month, first.day + i), events, now),
    ];
  }

  ScreenTimeDay _dayOf(DateTime day, List<ScreenEvent> events, DateTime now) {
    DateTime at(int hour, {int dayOffset = 0}) =>
        DateTime(day.year, day.month, day.day + dayOffset, hour);
    DateTime cap(DateTime t) => t.isAfter(now) ? now : t;

    final dayEnd = cap(at(0, dayOffset: 1));
    final wake = at(wakeHour);
    final sleep = cap(at(sleepHour));
    final awake = sleep.isAfter(wake) ? sleep.difference(wake) : Duration.zero;
    return ScreenTimeDay(
      day: day,
      onScreen: screenOnWithin(events, day, dayEnd),
      awake: awake,
      awakeOnScreen: screenOnWithin(events, wake, sleep),
      lateNight: screenOnWithin(
        events,
        at(sleepHour, dayOffset: -1),
        cap(at(nightEndHour)),
      ),
    );
  }

  /// How long the screen was on between [start] and [end], from on/off
  /// [events] (oldest first). A screen already on at [start] (its first
  /// event in the window is "off") counts from [start]; one still on at
  /// [end] counts until [end].
  static Duration screenOnWithin(
    List<ScreenEvent> events,
    DateTime start,
    DateTime end,
  ) {
    if (!end.isAfter(start)) return Duration.zero;
    var total = Duration.zero;
    // Whether the screen was on at [start]: the last event before it.
    DateTime? onSince;
    var knownBefore = false;
    for (final event in events) {
      if (event.at.isAfter(start)) break;
      onSince = event.on ? start : null;
      knownBefore = true;
    }
    var sawEvent = false;
    for (final event in events) {
      if (!event.at.isAfter(start)) continue;
      if (!event.at.isBefore(end)) break;
      if (event.on) {
        onSince ??= event.at;
      } else {
        // Off without an earlier "on" in the data: it was on since start.
        final since = onSince ?? (knownBefore || sawEvent ? null : start);
        if (since != null) total += event.at.difference(since);
        onSince = null;
      }
      sawEvent = true;
    }
    if (onSince != null) total += end.difference(onSince);
    return total;
  }
}
