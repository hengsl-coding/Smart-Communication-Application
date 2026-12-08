import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../Data_layer/repository/Health Repository/health_reading.dart';
import '../../../Data_layer/repository/Wellbeing Repository/health_report.dart';
import '../../../Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import '../../../Data_layer/service/Report Service/report.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Daily Health View/health_tab.dart' show sleepLengthText;
import '../Health View/health_view.dart';

export '../../../Data_layer/repository/Wellbeing Repository/health_report.dart';

/// The dashed line for a goal or where "high" starts.
const Color healthGuideColour = Color(0xFFE65100);

/// 0xRRGGBB, shared by the app's charts and the PDF.
int healthSeriesRgb(HealthSeriesKind kind) => switch (kind) {
  HealthSeriesKind.steps => 0x0E9D8E,
  HealthSeriesKind.sleepHours => 0x5C6BC0,
  HealthSeriesKind.screenOnHours => 0x7B4FD6,
  HealthSeriesKind.screenOffHours => 0x2E7D32,
  HealthSeriesKind.kcal => 0xF5820D,
  HealthSeriesKind.systolic => 0xD32F2F,
  HealthSeriesKind.diastolic => 0x1565C0,
  HealthSeriesKind.bloodSugar => 0xC2185B,
  HealthSeriesKind.heartRate => 0xE53935,
  HealthSeriesKind.weight => 0x1A2B4A,
};

Color healthSeriesColour(HealthSeriesKind kind) =>
    Color(0xFF000000 | healthSeriesRgb(kind));

HealthType? _readingType(HealthChartKind kind) => switch (kind) {
  HealthChartKind.bloodPressure => HealthType.bloodPressure,
  HealthChartKind.bloodSugar => HealthType.bloodSugar,
  HealthChartKind.heartRate => HealthType.heartRate,
  HealthChartKind.weight => HealthType.weight,
  _ => null,
};

String healthChartTitle(AppLocalizations l10n, HealthChartKind kind) {
  if (_readingType(kind) case final type?) {
    return l10n.healthChartReading(healthTypeLabel(l10n, type), healthUnit(type));
  }
  return switch (kind) {
    HealthChartKind.steps => l10n.healthChartSteps,
    HealthChartKind.sleep => l10n.healthChartSleep,
    HealthChartKind.screenTime => l10n.healthChartScreen,
    _ => l10n.healthChartCalories,
  };
}

String healthSeriesLabel(AppLocalizations l10n, HealthSeriesKind kind) =>
    switch (kind) {
      HealthSeriesKind.steps => l10n.stepsTitle,
      HealthSeriesKind.sleepHours => l10n.sleepTitle,
      HealthSeriesKind.screenOnHours => l10n.screenTimeLegendOn,
      HealthSeriesKind.screenOffHours => l10n.screenTimeLegendOff,
      HealthSeriesKind.kcal => l10n.healthSeriesKcal,
      HealthSeriesKind.systolic => l10n.healthSeriesSystolic,
      HealthSeriesKind.diastolic => l10n.healthSeriesDiastolic,
      HealthSeriesKind.bloodSugar => healthTypeLabel(l10n, HealthType.bloodSugar),
      HealthSeriesKind.heartRate => healthTypeLabel(l10n, HealthType.heartRate),
      HealthSeriesKind.weight => healthTypeLabel(l10n, HealthType.weight),
    };

/// "4,200", "7.5", "130".
String healthChartNumber(double v) => v == v.roundToDouble()
    ? NumberFormat.decimalPattern().format(v.round())
    : v.toStringAsFixed(1);

/// The goal or "high from" label of [chart], if it has a dashed line.
String? healthGuideLabel(AppLocalizations l10n, HealthChart chart) {
  if (chart.goal case final goal?) return l10n.stepsGoal(goal.round());
  if (chart.normalHigh case final high?) {
    return l10n.healthChartHighFrom(healthChartNumber(high));
  }
  return null;
}

/// The day under each bar ("Mon") or the date of each reading ("18/11").
List<String> healthChartLabels(HealthChart chart, String locale) => [
  for (final p in chart.points)
    chart.isLine
        ? DateFormat.Md(locale).format(p)
        : DateFormat.E(locale).format(p),
];

/// Short lines for the top of the report: averages and readings to watch.
List<String> healthHighlightLines(
  AppLocalizations l10n,
  HealthHighlights h,
) => [
  if (h.averageSteps case final steps?)
    l10n.healthReportAvgSteps(NumberFormat.decimalPattern().format(steps)),
  if (h.averageSleepMinutes case final sleep?)
    l10n.healthReportAvgSleep(
      sleepLengthText(l10n, Duration(minutes: sleep)),
    ),
  if (h.averageScreenMinutes case final screen?)
    l10n.healthReportAvgScreen(
      sleepLengthText(l10n, Duration(minutes: screen)),
    ),
  if (h.lateNightDays > 0) l10n.healthReportLateNight(h.lateNightDays),
  if (h.urgentReadings > 0) l10n.healthReportUrgent(h.urgentReadings),
  if (h.outOfRangeReadings > 0)
    l10n.healthReportOutOfRange(h.outOfRangeReadings),
  if (h.hasReadings && h.urgentReadings == 0 && h.outOfRangeReadings == 0)
    l10n.healthReportAllNormal,
];

/// [chart] for the PDF report.
ReportChart reportChartOf(
  AppLocalizations l10n,
  String locale,
  HealthChart chart,
) {
  final range = chart.range;
  return ReportChart(
    title:
        '${healthChartTitle(l10n, chart.kind)} · '
        '${chart.isLine ? l10n.healthReportLast14 : l10n.healthReportLast7}',
    labels: healthChartLabels(chart, locale),
    series: [
      for (final s in chart.series)
        ReportSeries(
          healthSeriesLabel(l10n, s.kind),
          healthSeriesRgb(s.kind),
          s.values,
        ),
    ],
    lo: range.lo,
    hi: range.hi,
    isLine: chart.isLine,
    guide: chart.goal ?? chart.normalHigh,
    guideLabel: healthGuideLabel(l10n, chart),
  );
}

/// The whole health report: this week's highlights, then a chart for each
/// kind of data there is. [stepGoal] draws the goal on the steps chart.
class HealthReportBody extends StatelessWidget {
  const HealthReportBody({
    super.key,
    required this.summary,
    required this.now,
    this.stepGoal,
  });

  final WellbeingSummary summary;
  final DateTime now;
  final int? stepGoal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final highlights = healthHighlightLines(
      l10n,
      HealthHighlights.of(summary, now),
    );
    final charts = healthCharts(summary, now, stepGoal: stepGoal);
    if (highlights.isEmpty && charts.isEmpty) {
      return Text(
        l10n.healthReportEmpty,
        style: const TextStyle(color: AppTheme.mutedText, fontSize: 17),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in highlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.circle,
                    size: 10,
                    color: AppTheme.teal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    line,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final chart in charts) ...[
          const Divider(height: 28),
          HealthChartCard(chart: chart),
        ],
      ],
    );
  }
}

/// One chart: its title, a legend and the bars or lines.
class HealthChartCard extends StatelessWidget {
  const HealthChartCard({super.key, required this.chart});

  final HealthChart chart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final labels = healthChartLabels(chart, locale);
    final guide = healthGuideLabel(l10n, chart);
    final full = chart.isLine
        ? DateFormat.MMMd(locale).add_jm()
        : DateFormat.MMMEd(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          healthChartTitle(l10n, chart.kind),
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            color: AppTheme.navy,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          chart.isLine ? l10n.healthReportLast14 : l10n.healthReportLast7,
          style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            if (chart.series.length > 1)
              for (final s in chart.series)
                _Legend(
                  colour: healthSeriesColour(s.kind),
                  label: healthSeriesLabel(l10n, s.kind),
                ),
            if (guide != null)
              _Legend(colour: healthGuideColour, label: guide, dashed: true),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: [
            healthChartTitle(l10n, chart.kind),
            for (var i = 0; i < chart.points.length; i++)
              '${full.format(chart.points[i])}: ${[
                for (final s in chart.series)
                  if (i < s.values.length && s.values[i] != null)
                    '${healthSeriesLabel(l10n, s.kind)} '
                        '${healthChartNumber(s.values[i]!)}',
              ].join(', ')}',
          ].join('; '),
          excludeSemantics: true,
          child: SizedBox(
            height: 170,
            child: CustomPaint(
              size: Size.infinite,
              painter: _ChartPainter(
                chart: chart,
                labels: labels,
                textStyle: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.colour,
    required this.label,
    this.dashed = false,
  });

  final Color colour;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: dashed ? 3 : 14,
        decoration: BoxDecoration(
          color: colour,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 15)),
    ],
  );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.chart,
    required this.labels,
    required this.textStyle,
  });

  final HealthChart chart;
  final List<String> labels;
  final TextStyle textStyle;

  static const double _axis = 44;
  static const double _top = 8;
  static const double _bottom = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final count = chart.points.length;
    final width = size.width - _axis;
    final height = size.height - _top - _bottom;
    if (count == 0 || width <= 0 || height <= 0) return;
    final range = chart.range;
    final span = range.hi - range.lo == 0 ? 1.0 : range.hi - range.lo;
    double y(double v) =>
        _top +
        height -
        ((v - range.lo) / span * height).clamp(0.0, height).toDouble();
    final slot = width / count;
    double x(int i) => _axis + (i + 0.5) * slot;

    void text(String value, Offset at, {bool alignRight = false}) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: textStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          alignRight ? at.dx - painter.width : at.dx - painter.width / 2,
          at.dy - painter.height / 2,
        ),
      );
      painter.dispose();
    }

    final grid = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 1;
    for (final v in [range.lo, (range.lo + range.hi) / 2, range.hi]) {
      canvas.drawLine(Offset(_axis, y(v)), Offset(size.width, y(v)), grid);
      text(healthChartNumber(v), Offset(_axis - 6, y(v)), alignRight: true);
    }

    // Day or date labels; for many readings, only some of them.
    final every = chart.isLine ? math.max(1, (count / 5).ceil()) : 1;
    final shown = {for (var i = 0; i < count; i += every) i};
    if (chart.isLine && count > 1) {
      shown
        ..removeWhere((i) => i != 0 && count - 1 - i < every)
        ..add(count - 1);
    }
    for (final i in shown) {
      text(labels[i], Offset(x(i), size.height - _bottom / 2));
    }

    if (!chart.isLine) {
      final bars = chart.series.length;
      final barWidth = slot * 0.7 / bars;
      for (var s = 0; s < bars; s++) {
        final series = chart.series[s];
        final paint = Paint()..color = healthSeriesColour(series.kind);
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v == null || v <= 0) continue;
          final left = _axis + i * slot + slot * 0.15 + s * barWidth;
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTRB(left, y(v), left + barWidth * 0.9, y(range.lo)),
              topLeft: const Radius.circular(4),
              topRight: const Radius.circular(4),
            ),
            paint,
          );
        }
      }
    } else {
      for (final series in chart.series) {
        final colour = healthSeriesColour(series.kind);
        final line = Paint()
          ..color = colour
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round;
        final path = Path();
        var started = false;
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v == null) continue;
          if (started) {
            path.lineTo(x(i), y(v));
          } else {
            path.moveTo(x(i), y(v));
            started = true;
          }
        }
        canvas.drawPath(path, line);
        final dot = Paint()..color = colour;
        for (var i = 0; i < count && i < series.values.length; i++) {
          final v = series.values[i];
          if (v != null) canvas.drawCircle(Offset(x(i), y(v)), 4.5, dot);
        }
      }
    }

    if ((chart.goal ?? chart.normalHigh) case final guide?) {
      final dash = Paint()
        ..color = healthGuideColour
        ..strokeWidth = 2;
      for (var start = _axis; start < size.width; start += 10) {
        canvas.drawLine(
          Offset(start, y(guide)),
          Offset(math.min(start + 6, size.width), y(guide)),
          dash,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.chart != chart || old.labels.join() != labels.join();
}
