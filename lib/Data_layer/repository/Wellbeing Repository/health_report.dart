import 'dart:math' as math;

import '../Health Repository/health_reading.dart';
import 'wellbeing_summary.dart';

/// What a chart shows.
enum HealthChartKind {
  steps,
  sleep,
  screenTime,
  calories,
  bloodPressure,
  bloodSugar,
  heartRate,
  weight,
}

/// One line or set of bars in a chart.
enum HealthSeriesKind {
  steps,
  sleepHours,
  screenOnHours,
  screenOffHours,
  kcal,
  systolic,
  diastolic,
  bloodSugar,
  heartRate,
  weight,
}

class HealthSeries {
  const HealthSeries(this.kind, this.values);

  final HealthSeriesKind kind;

  /// One value per point; `null` where nothing was recorded.
  final List<double?> values;
}

/// One chart of the health report. Daily charts (steps, sleep, screen
/// time, calories) are bars, one per day of the last week; readings
/// (blood pressure, sugar, heart rate, weight) are lines, one point per
/// reading of the last two weeks.
class HealthChart {
  const HealthChart({
    required this.kind,
    required this.points,
    required this.series,
    this.goal,
    this.normalHigh,
  });

  final HealthChartKind kind;

  /// The day (bars) or time (lines) of each point, oldest first.
  final List<DateTime> points;
  final List<HealthSeries> series;

  /// A target line (the step goal).
  final double? goal;

  /// Where the "high" range starts (shown as a dashed line).
  final double? normalHigh;

  bool get isLine => kind.index >= HealthChartKind.bloodPressure.index;

  /// The value range to draw: from 0 for bars; around the readings (and
  /// the "high" line) for lines. Rounded to tidy numbers.
  ({double lo, double hi}) get range {
    final values = [
      for (final s in series)
        for (final v in s.values) ?v,
      ?goal,
      ?normalHigh,
    ];
    if (values.isEmpty) return (lo: 0, hi: 1);
    final top = values.reduce(math.max);
    if (!isLine) return (lo: 0, hi: niceCeil(top));
    final bottom = values.reduce(math.min);
    final pad = math.max((top - bottom) * 0.15, math.max(top * 0.05, 1.0));
    return (
      lo: math.max(0.0, (bottom - pad).floorToDouble()),
      hi: (top + pad).ceilToDouble(),
    );
  }
}

/// The smallest of 1, 2, 2.5 or 5 times a power of ten that is at least
/// [x]: 4300 → 5000, 7.2 → 10.
double niceCeil(double x) {
  if (x <= 0) return 1;
  final magnitude = math.pow(10, (math.log(x) / math.ln10).floor()).toDouble();
  for (final step in const <double>[1, 2, 2.5, 5, 10]) {
    if (step * magnitude >= x - 1e-9) return step * magnitude;
  }
  return 10 * magnitude;
}

/// All the health data an elderly user shares, as charts: steps, sleep,
/// screen time and food of the last week, then the health readings of the
/// last two weeks. Charts without any data are left out.
List<HealthChart> healthCharts(
  WellbeingSummary summary,
  DateTime now, {
  int? stepGoal,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final days = [
    for (var i = 6; i >= 0; i--)
      DateTime(today.year, today.month, today.day - i),
  ];
  double? hours(int? minutes) => minutes == null ? null : minutes / 60;
  final charts = <HealthChart>[];

  void daily(HealthChartKind kind, List<HealthSeries> series, {double? goal}) {
    if (series.every((s) => s.values.every((v) => v == null || v == 0))) {
      return;
    }
    charts.add(
      HealthChart(kind: kind, points: days, series: series, goal: goal),
    );
  }

  daily(HealthChartKind.steps, [
    HealthSeries(HealthSeriesKind.steps, [
      for (final d in days) summary.activityOn(d)?.steps?.toDouble(),
    ]),
  ], goal: stepGoal?.toDouble());
  daily(HealthChartKind.sleep, [
    HealthSeries(HealthSeriesKind.sleepHours, [
      for (final d in days) hours(summary.activityOn(d)?.sleepMinutes),
    ]),
  ]);
  daily(HealthChartKind.screenTime, [
    HealthSeries(HealthSeriesKind.screenOnHours, [
      for (final d in days) hours(summary.screenTimeOn(d)?.onMinutes),
    ]),
    HealthSeries(HealthSeriesKind.screenOffHours, [
      for (final d in days) hours(summary.screenTimeOn(d)?.offMinutes),
    ]),
  ]);
  daily(HealthChartKind.calories, [
    HealthSeries(HealthSeriesKind.kcal, [
      for (final d in days) summary.activityOn(d)?.kcalEaten?.toDouble(),
    ]),
  ]);

  final since = DateTime(today.year, today.month, today.day - 13);
  for (final (type, kind) in [
    (HealthType.bloodPressure, HealthChartKind.bloodPressure),
    (HealthType.bloodSugar, HealthChartKind.bloodSugar),
    (HealthType.heartRate, HealthChartKind.heartRate),
    (HealthType.weight, HealthChartKind.weight),
  ]) {
    final readings = [
      for (final r in summary.healthReadings)
        if (r.type == type && !r.measuredAt.isBefore(since)) r,
    ]..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    if (readings.isEmpty) continue;
    final points = [for (final r in readings) r.measuredAt];
    charts.add(
      HealthChart(
        kind: kind,
        points: points,
        series: switch (type) {
          HealthType.bloodPressure => [
            HealthSeries(HealthSeriesKind.systolic, [
              for (final r in readings) r.value,
            ]),
            HealthSeries(HealthSeriesKind.diastolic, [
              for (final r in readings) r.value2,
            ]),
          ],
          HealthType.bloodSugar => [
            HealthSeries(HealthSeriesKind.bloodSugar, [
              for (final r in readings) r.value,
            ]),
          ],
          HealthType.heartRate => [
            HealthSeries(HealthSeriesKind.heartRate, [
              for (final r in readings) r.value,
            ]),
          ],
          HealthType.weight => [
            HealthSeries(HealthSeriesKind.weight, [
              for (final r in readings) r.value,
            ]),
          ],
          // Not charted (the watch section shows it).
          HealthType.bloodOxygen => const [],
        },
        // Where "high" starts, as in [HealthReading.flag].
        normalHigh: switch (type) {
          HealthType.bloodPressure => 140,
          HealthType.bloodSugar => 11,
          HealthType.heartRate => 110,
          HealthType.weight || HealthType.bloodOxygen => null,
        },
      ),
    );
  }
  return charts;
}

/// Plain-language highlights of the week, for the top of the report.
class HealthHighlights {
  const HealthHighlights({
    this.averageSteps,
    this.averageSleepMinutes,
    this.averageScreenMinutes,
    this.lateNightDays = 0,
    this.outOfRangeReadings = 0,
    this.urgentReadings = 0,
    this.hasReadings = false,
  });

  factory HealthHighlights.of(WellbeingSummary summary, DateTime now) {
    final since = DateTime(now.year, now.month, now.day - 6);
    int? average(Iterable<int?> values) {
      final known = [for (final v in values) ?v];
      if (known.isEmpty) return null;
      return (known.reduce((a, b) => a + b) / known.length).round();
    }

    final week = [
      for (final a in summary.activity)
        if (!a.day.isBefore(since)) a,
    ];
    final screens = [
      for (final s in summary.screenTime)
        if (!s.day.isBefore(since)) s,
    ];
    final twoWeeks = DateTime(since.year, since.month, since.day - 7);
    final recent = [
      for (final r in summary.healthReadings)
        if (!r.measuredAt.isBefore(twoWeeks)) r,
    ];
    return HealthHighlights(
      averageSteps: average([for (final a in week) a.steps]),
      averageSleepMinutes: average([for (final a in week) a.sleepMinutes]),
      averageScreenMinutes: average([for (final s in screens) s.onMinutes]),
      lateNightDays: screens.where((s) => s.lateNightMinutes >= 30).length,
      outOfRangeReadings: recent
          .where((r) => r.flag == HealthFlag.high || r.flag == HealthFlag.low)
          .length,
      urgentReadings: recent.where((r) => r.flag == HealthFlag.urgent).length,
      hasReadings: recent.isNotEmpty,
    );
  }

  final int? averageSteps;
  final int? averageSleepMinutes;
  final int? averageScreenMinutes;

  /// Days with half an hour or more of phone use late at night.
  final int lateNightDays;

  /// Readings outside the usual range in the last two weeks.
  final int outOfRangeReadings;
  final int urgentReadings;

  /// Readings were taken in the last two weeks.
  final bool hasReadings;

  bool get isEmpty =>
      averageSteps == null &&
      averageSleepMinutes == null &&
      averageScreenMinutes == null &&
      !hasReadings;
}
