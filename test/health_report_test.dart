import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_communication_app/Data_layer/repository/Daily Health Repository/daily_health_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Health Repository/health_reading.dart';
import 'package:smart_communication_app/Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import 'package:smart_communication_app/External_services/Report/report_pdf.dart';
import 'package:smart_communication_app/UI_layer/view/Wellbeing View/health_charts.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

/// Wednesday 20 November 2030, 8 pm.
final _now = DateTime(2030, 11, 20, 20);
final _en = lookupAppLocalizations(const Locale('en'));

DateTime _day(int daysAgo) =>
    DateTime(_now.year, _now.month, _now.day - daysAgo);

HealthReading _reading(
  HealthType type,
  double value,
  int daysAgo, {
  double? value2,
}) => HealthReading(
  readingId: '$type$daysAgo$value',
  userId: 'elder',
  type: type,
  value: value,
  value2: value2,
  measuredAt: _day(daysAgo).add(const Duration(hours: 8)),
);

WellbeingSummary _summary() => WellbeingSummary.build(
  elderlyUserId: 'elder',
  now: _now,
  activity: [
    for (var i = 6; i >= 0; i--)
      DailyActivity(
        day: _day(i),
        steps: 3000 + i * 100,
        sleepMinutes: i == 3 ? null : 420,
        kcalEaten: i == 0 ? 1500 : null,
      ),
  ],
  screenTime: [
    for (var i = 6; i >= 0; i--)
      ScreenTimeEntry(
        day: _day(i),
        onMinutes: 120,
        offMinutes: 600,
        lateNightMinutes: i == 1 ? 45 : 0,
      ),
  ],
  healthReadings: [
    _reading(HealthType.bloodPressure, 150, 1, value2: 95),
    _reading(HealthType.bloodPressure, 128, 4, value2: 82),
    _reading(HealthType.bloodSugar, 6.1, 2),
    // Older than two weeks: not charted.
    _reading(HealthType.heartRate, 80, 20),
  ],
  chatbotRecords: const [],
  reminders: const [],
  occurrences: const [],
);

void main() {
  // The report's dates are formatted like in the app, which loads the
  // date names at start-up.
  setUpAll(() => initializeDateFormatting());

  test('screen time is shared with the summary and read back', () {
    final back = WellbeingSummary.fromMap(_summary().toMap());
    expect(back.screenTime, hasLength(7));
    expect(back.screenTimeOn(_day(1))?.lateNightMinutes, 45);
    expect(back.screenTimeOn(_day(0))?.offMinutes, 600);
  });

  test(
    'every kind of health data becomes a chart; empty kinds are left out',
    () {
      final charts = healthCharts(_summary(), _now, stepGoal: 4000);
      expect(charts.map((c) => c.kind), [
        HealthChartKind.steps,
        HealthChartKind.sleep,
        HealthChartKind.screenTime,
        HealthChartKind.calories,
        HealthChartKind.bloodPressure,
        HealthChartKind.bloodSugar,
      ]);

      final steps = charts.first;
      expect(steps.isLine, isFalse);
      expect(steps.points, hasLength(7));
      expect(steps.points.last, _day(0));
      expect(steps.series.single.values.last, 3000);
      expect(steps.goal, 4000);
      // Up to the goal, rounded.
      expect(steps.range, (lo: 0.0, hi: 5000.0));

      final sleep = charts[1];
      expect(sleep.series.single.values[3], isNull);
      expect(sleep.series.single.values.last, 7);

      final screen = charts[2];
      expect(screen.series.map((s) => s.kind), [
        HealthSeriesKind.screenOnHours,
        HealthSeriesKind.screenOffHours,
      ]);

      final pressure = charts[4];
      expect(pressure.isLine, isTrue);
      expect(pressure.points, hasLength(2));
      expect(pressure.series.first.values, [128, 150]);
      expect(pressure.series.last.values, [82, 95]);
      expect(pressure.normalHigh, 140);
      final range = pressure.range;
      expect(range.lo, lessThan(82));
      expect(range.hi, greaterThan(150));
    },
  );

  test('highlights: averages, late nights and readings to watch', () {
    final h = HealthHighlights.of(_summary(), _now);
    expect(h.averageSteps, 3300);
    expect(h.averageSleepMinutes, 420);
    expect(h.averageScreenMinutes, 120);
    expect(h.lateNightDays, 1);
    expect(h.outOfRangeReadings, 1);
    expect(h.urgentReadings, 0);

    final lines = healthHighlightLines(_en, h);
    expect(lines, contains('Average steps: 3,300 a day'));
    expect(lines, contains('Days with phone use late at night: 1'));
    expect(lines, contains('Readings outside the usual range: 1'));
  });

  test('nothing recorded: no charts and no highlights', () {
    final empty = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      chatbotRecords: const [],
      reminders: const [],
      occurrences: const [],
    );
    expect(healthCharts(empty, _now), isEmpty);
    expect(HealthHighlights.of(empty, _now).isEmpty, isTrue);
  });

  test('niceCeil rounds up to tidy numbers', () {
    expect(niceCeil(4300), 5000);
    expect(niceCeil(7.2), 10);
    expect(niceCeil(2), 2);
    expect(niceCeil(0), 1);
  });

  test('the PDF report includes the charts', () async {
    final charts = [
      for (final c in healthCharts(_summary(), _now, stepGoal: 4000))
        reportChartOf(_en, 'en', c),
    ];
    expect(charts.first.title, 'Steps each day · Last 7 days');
    expect(charts.first.guideLabel, 'Goal: 4000 steps');
    final pdf = await const ReportPdfExternal().build(
      title: 'Health report',
      subtitle: 'Nov 14 to Nov 20',
      sections: const [
        (heading: 'This week', lines: ['Average steps']),
      ],
      footer: 'Made with PulseChat',
      chartsTitle: 'Charts',
      charts: charts,
    );
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  testWidgets('the report screen body draws a chart for each kind', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HealthReportBody(summary: _summary(), now: _now),
          ),
        ),
      ),
    );
    expect(find.text('Steps each day'), findsOneWidget);
    expect(find.text('Screen time each day (hours)'), findsOneWidget);
    expect(find.text('Readings outside the usual range: 1'), findsOneWidget);
    expect(find.byType(HealthChartCard), findsNWidgets(6));
  });
}
