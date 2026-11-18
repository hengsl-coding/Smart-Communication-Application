/// Where a sleep or food record came from.
enum HealthSource { manual, healthConnect }

/// The day (midnight) that [time] falls on.
DateTime dayOf(DateTime time) => DateTime(time.year, time.month, time.day);

String _day(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Steps counted on one day.
class StepDay {
  const StepDay({required this.day, required this.steps});

  factory StepDay.fromMap(Map<String, dynamic> map) => StepDay(
    day: DateTime.parse(map['day'] as String),
    steps: (map['steps'] as num).toInt(),
  );

  final DateTime day;
  final int steps;

  Map<String, dynamic> toMap(String userId) => {
    'userId': userId,
    'day': _day(day),
    'steps': steps,
  };
}

/// One night's (or nap's) sleep.
class SleepEntry {
  const SleepEntry({
    required this.sleepId,
    required this.from,
    required this.to,
    this.source = HealthSource.manual,
  });

  factory SleepEntry.fromMap(Map<String, dynamic> map) => SleepEntry(
    sleepId: map['sleepId'] as String,
    from: DateTime.parse(map['from'] as String),
    to: DateTime.parse(map['to'] as String),
  );

  final String sleepId;
  final DateTime from;
  final DateTime to;
  final HealthSource source;

  Duration get length => to.difference(from);

  Map<String, dynamic> toMap(String userId) => {
    'userId': userId,
    'sleepId': sleepId,
    'from': from.toIso8601String(),
    'to': to.toIso8601String(),
  };
}

/// Something eaten or drunk, with its calories.
class FoodEntry {
  const FoodEntry({
    required this.foodId,
    required this.name,
    required this.kcal,
    required this.at,
    this.source = HealthSource.manual,
  });

  factory FoodEntry.fromMap(Map<String, dynamic> map) => FoodEntry(
    foodId: map['foodId'] as String,
    name: map['name'] as String,
    kcal: (map['kcal'] as num).toInt(),
    at: DateTime.parse(map['at'] as String),
  );

  final String foodId;
  final String name;
  final int kcal;
  final DateTime at;
  final HealthSource source;

  Map<String, dynamic> toMap(String userId) => {
    'userId': userId,
    'foodId': foodId,
    'name': name,
    'kcal': kcal,
    'at': at.toIso8601String(),
  };
}

/// One day of activity shared in the well-being summary (when sharing is
/// on): steps, sleep and calories eaten. No food names.
class DailyActivity {
  const DailyActivity({
    required this.day,
    this.steps,
    this.sleepMinutes,
    this.kcalEaten,
  });

  factory DailyActivity.fromMap(Map<String, dynamic> map) => DailyActivity(
    day: DateTime.parse(map['day'] as String),
    steps: (map['steps'] as num?)?.toInt(),
    sleepMinutes: (map['sleepMinutes'] as num?)?.toInt(),
    kcalEaten: (map['kcalEaten'] as num?)?.toInt(),
  );

  final DateTime day;
  final int? steps;

  /// Sleep that ended on this day (the night before).
  final int? sleepMinutes;
  final int? kcalEaten;

  Map<String, dynamic> toMap() => {
    'day': _day(day),
    'steps': ?steps,
    'sleepMinutes': ?sleepMinutes,
    'kcalEaten': ?kcalEaten,
  };
}

/// What the phone's step sensor said last, so today's steps can be worked
/// out from its running total.
class StepCounterState {
  const StepCounterState({
    required this.day,
    required this.base,
    required this.last,
  });

  factory StepCounterState.fromMap(Map<String, dynamic> map) =>
      StepCounterState(
        day: DateTime.parse(map['day'] as String),
        base: (map['base'] as num).toInt(),
        last: (map['last'] as num).toInt(),
      );

  /// The day being counted.
  final DateTime day;

  /// The sensor's total when that day's count started.
  final int base;

  /// The sensor's last total.
  final int last;

  int get steps => last - base < 0 ? 0 : last - base;

  Map<String, dynamic> toMap() => {
    'day': _day(day),
    'base': base,
    'last': last,
  };
}

/// Turns the step sensor's running total into steps per day.
///
/// The sensor counts from when the phone was switched on, so:
/// - today's steps are the total now minus the total at the start of today;
/// - a new day starts from yesterday's last total (steps between the last
///   reading and midnight count for today: the sensor cannot tell);
/// - a total lower than before means the phone restarted: the steps
///   already counted are kept.
abstract final class StepCounting {
  /// The new state after the sensor reads [total] at [now], and the steps
  /// of a day that has just finished, if any.
  static (StepCounterState, StepDay?) update(
    StepCounterState? state,
    int total,
    DateTime now,
  ) {
    final today = dayOf(now);
    if (state == null) {
      return (StepCounterState(day: today, base: total, last: total), null);
    }
    var base = state.base;
    var last = state.last;
    if (total < last) {
      // Restarted: the count starts again from 0.
      base = -(last - base);
      last = 0;
    }
    StepDay? finished;
    if (today.isAfter(state.day)) {
      finished = StepDay(day: state.day, steps: last - base);
      base = last;
    }
    return (
      StepCounterState(
        day: today.isAfter(state.day) ? today : state.day,
        base: base,
        last: total,
      ),
      finished,
    );
  }
}
