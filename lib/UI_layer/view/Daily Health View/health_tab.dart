import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../../viewmodel/Screen Time ViewModel/screen_time_viewmodel.dart';
import '../Health Report View/health_report_view.dart';
import '../Health View/health_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/dialog_controllers.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/haptics.dart';

/// A food choice with typical calories for one serving (rounded; a guide).
typedef QuickFood = ({String en, String ms, int kcal});

/// Common Malaysian foods and drinks, one usual serving each.
const List<QuickFood> quickFoods = [
  (en: 'Nasi lemak', ms: 'Nasi lemak', kcal: 400),
  (en: 'Roti canai', ms: 'Roti canai', kcal: 300),
  (en: 'Nasi goreng', ms: 'Nasi goreng', kcal: 640),
  (en: 'Mee goreng', ms: 'Mee goreng', kcal: 660),
  (en: 'Chicken rice', ms: 'Nasi ayam', kcal: 600),
  (en: 'Char kway teow', ms: 'Char kway teow', kcal: 740),
  (en: 'Rice (1 bowl)', ms: 'Nasi putih (1 mangkuk)', kcal: 200),
  (en: 'Porridge (1 bowl)', ms: 'Bubur (1 mangkuk)', kcal: 200),
  (en: 'Bread (2 slices)', ms: 'Roti (2 keping)', kcal: 160),
  (en: 'Kuih (1 piece)', ms: 'Kuih (1 biji)', kcal: 150),
  (en: 'Fruit (1 piece)', ms: 'Buah (1 biji)', kcal: 80),
  (en: 'Teh tarik', ms: 'Teh tarik', kcal: 200),
  (en: 'Kopi with sugar', ms: 'Kopi bergula', kcal: 120),
  (en: 'Milo', ms: 'Milo', kcal: 180),
];

/// "7 h 20 min".
String sleepLengthText(AppLocalizations l10n, Duration length) =>
    l10n.sleepLength(length.inHours, length.inMinutes % 60);

/// The Health tab, laid out like phone health apps: the health report on
/// top, today's three rings (steps, sleep, food), then one card per kind of
/// data with its latest value and a small chart of the last days. Tapping a
/// card opens its page, with everything to see and record. Daily totals
/// reach caregivers only when well-being sharing is on.
class HealthTab extends StatefulWidget {
  const HealthTab({super.key});

  @override
  State<HealthTab> createState() => _HealthTabState();
}

/// Sleep aimed for each night, for the ring.
const Duration _sleepGoal = Duration(hours: 7);

/// A daily food guide for an older adult, for the ring (not a target).
const int _kcalGuide = 1800;

/// Colours of the rings and cards.
const Color _stepsColour = Color(0xFF2E9E5B);
const Color _sleepColour = Color(0xFF3D6FD8);
const Color _foodColour = Color(0xFFE8890C);
const Color _screenColour = Color(0xFF7B4FD6);

class _HealthTabState extends State<HealthTab> {
  @override
  void initState() {
    super.initState();
    // Screen time for its card (it asks for nothing until tapped).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context.read<ScreenTimeViewModel>().start();
      } on ProviderNotFoundException {
        // Not provided (e.g. in some tests).
      }
    });
  }

  void _open(String title, List<Widget> children) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _DetailPage(title: title, children: children),
    ),
  );

  Future<void> _add() async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                l10n.healthAddTitle,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
            ),
            for (final type in HealthType.values)
              ListTile(
                leading: Icon(healthIcon(type), color: AppTheme.navy),
                title: Text(healthTypeLabel(l10n, type)),
                onTap: () => Navigator.pop(sheet, type.name),
              ),
            ListTile(
              leading: const Icon(Icons.bedtime_rounded, color: _sleepColour),
              title: Text(l10n.sleepLog),
              onTap: () => Navigator.pop(sheet, 'sleep'),
            ),
            if (context.read<DailyHealthViewModel>().canEstimateFood)
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: _foodColour,
                ),
                title: Text(l10n.foodPhoto),
                onTap: () => Navigator.pop(sheet, 'foodPhoto'),
              ),
            ListTile(
              leading: const Icon(Icons.restaurant_rounded, color: _foodColour),
              title: Text(l10n.foodAdd),
              onTap: () => Navigator.pop(sheet, 'food'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'sleep':
        _open(l10n.sleepTitle, const [_SleepCard()]);
      case 'food':
        _open(l10n.foodTitle, const [_FoodCard()]);
      case 'foodPhoto':
        // The food page opens behind, so the saved meal is seen there.
        _open(l10n.foodTitle, const [_FoodCard()]);
        await takeFoodPhoto(context, fromCamera: true);
      default:
        final type = HealthType.values.byName(choice);
        _open(healthTypeLabel(l10n, type), [HealthReadingCard(type: type)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final daily = context.watch<DailyHealthViewModel>();
    final readings = context.watch<HealthViewModel>();
    ScreenTimeViewModel? screen;
    try {
      screen = context.watch<ScreenTimeViewModel>();
    } on ProviderNotFoundException {
      screen = null;
    }
    final locale = Localizations.localeOf(context).languageCode;
    final number = NumberFormat.decimalPattern(locale);
    final week = daily.stepWeek;
    final days = [for (final d in week) d.day];
    final lastSleep = daily.lastSleep?.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.healthTabTitle),
        actions: [
          IconButton(
            tooltip: l10n.healthAddTitle,
            iconSize: 30,
            onPressed: _add,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        // Room below for the AI Assistant button.
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        children: [
          const _ReportButton(),
          _RingsCard(
            steps: daily.stepsToday,
            stepGoal: daily.stepGoal,
            sleep: lastSleep,
            kcal: daily.kcalToday,
            onSteps: () => _open(l10n.stepsTitle, const [_StepsCard()]),
            onSleep: () => _open(l10n.sleepTitle, const [_SleepCard()]),
            onFood: () => _open(l10n.foodTitle, const [_FoodCard()]),
          ),
          _MetricCard(
            icon: Icons.directions_walk_rounded,
            colour: _stepsColour,
            title: l10n.stepsTitle,
            value: '${number.format(daily.stepsToday)} ${l10n.stepsTodayLabel}',
            detail: l10n.stepsGoal(number.format(daily.stepGoal)),
            values: [for (final d in week) d.steps.toDouble()],
            days: days,
            onTap: () => _open(l10n.stepsTitle, const [_StepsCard()]),
          ),
          _MetricCard(
            icon: Icons.bedtime_rounded,
            colour: _sleepColour,
            title: l10n.sleepTitle,
            value: lastSleep == null
                ? l10n.sleepNone
                : l10n.sleepLastNight(sleepLengthText(l10n, lastSleep)),
            values: [for (final d in days) (daily.sleepMinutesOn(d) ?? 0) / 60],
            days: days,
            onTap: () => _open(l10n.sleepTitle, const [_SleepCard()]),
          ),
          if (screen != null)
            _MetricCard(
              icon: Icons.phone_android_rounded,
              colour: _screenColour,
              title: l10n.screenTimeTitle,
              value: switch (screen.today) {
                final today? when screen.hasAccess =>
                  '${sleepLengthText(l10n, today.onScreen)} '
                      '${l10n.screenTimeLegendOn}',
                _ => l10n.screenTimeAllow,
              },
              detail: switch (screen.today) {
                final today? when screen.hasAccess =>
                  '${sleepLengthText(l10n, today.offScreen)} '
                      '${l10n.screenTimeLegendOff}',
                _ => null,
              },
              values: screen.hasAccess
                  ? [for (final d in screen.week) d.onScreen.inMinutes / 60]
                  : const [],
              days: [for (final d in screen.week) d.day],
              onTap: () =>
                  _open(l10n.screenTimeTitle, const [_ScreenTimeCard()]),
            ),
          _MetricCard(
            icon: Icons.restaurant_rounded,
            colour: _foodColour,
            title: l10n.foodTitle,
            value: l10n.foodEaten(number.format(daily.kcalToday)),
            detail: daily.kcalBurnedToday == null
                ? null
                : l10n.foodBurned(number.format(daily.kcalBurnedToday!)),
            values: [for (final d in days) daily.kcalOn(d).toDouble()],
            days: days,
            onTap: () => _open(l10n.foodTitle, const [_FoodCard()]),
          ),
          for (final type in HealthType.values)
            _ReadingMetricCard(
              type: type,
              readings: readings,
              onTap: () => _open(healthTypeLabel(l10n, type), [
                HealthReadingCard(type: type),
              ]),
            ),
          const SizedBox(height: 4),
          const _HealthConnectCard(),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              l10n.healthGuideNote,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

/// One kind of data on its own page, with everything to see and record.
class _DetailPage extends StatelessWidget {
  const _DetailPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: children,
    ),
  );
}

/// Today's three rings: steps against the goal, last night's sleep against
/// seven hours, and food eaten against a daily guide.
class _RingsCard extends StatelessWidget {
  const _RingsCard({
    required this.steps,
    required this.stepGoal,
    required this.sleep,
    required this.kcal,
    required this.onSteps,
    required this.onSleep,
    required this.onFood,
  });

  final int steps;
  final int stepGoal;
  final Duration? sleep;
  final int kcal;
  final VoidCallback onSteps;
  final VoidCallback onSleep;
  final VoidCallback onFood;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final sleepMinutes = sleep?.inMinutes ?? 0;
    final rings = [
      (_foodColour, _kcalGuide == 0 ? 0.0 : kcal / _kcalGuide),
      (_stepsColour, stepGoal == 0 ? 0.0 : steps / stepGoal),
      (_sleepColour, sleepMinutes / _sleepGoal.inMinutes),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
        child: Row(
          children: [
            Semantics(
              label: [
                '${l10n.foodTitle} ${number.format(kcal)} / '
                    '${number.format(_kcalGuide)} kcal',
                '${l10n.stepsTitle} ${number.format(steps)} / '
                    '${number.format(stepGoal)}',
                '${l10n.sleepTitle} '
                    '${sleep == null ? '-' : sleepLengthText(l10n, sleep!)}',
              ].join(', '),
              excludeSemantics: true,
              child: SizedBox(
                width: 132,
                height: 132,
                child: CustomPaint(painter: _RingsPainter(rings)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RingLegend(
                    colour: _foodColour,
                    value: number.format(kcal),
                    goal: '/${number.format(_kcalGuide)} kcal',
                    label: l10n.foodTitle,
                    onTap: onFood,
                  ),
                  _RingLegend(
                    colour: _stepsColour,
                    value: number.format(steps),
                    goal: '/${number.format(stepGoal)}',
                    label: l10n.stepsTitle,
                    onTap: onSteps,
                  ),
                  _RingLegend(
                    colour: _sleepColour,
                    value: sleep == null
                        ? '0'
                        : (sleepMinutes / 60).toStringAsFixed(1),
                    goal: '/${_sleepGoal.inHours} ${l10n.healthHoursShort}',
                    label: l10n.sleepTitle,
                    onTap: onSleep,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingLegend extends StatelessWidget {
  const _RingLegend({
    required this.colour,
    required this.value,
    required this.goal,
    required this.label,
    required this.onTap,
  });

  final Color colour;
  final String value;
  final String goal;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Icon(Icons.circle, size: 12, color: colour),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: value,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          color: AppTheme.navy,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: ' $goal',
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Three rings, outermost first; a full ring is the goal reached.
class _RingsPainter extends CustomPainter {
  _RingsPainter(this.rings);

  final List<(Color, double)> rings;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 13.0;
    const gap = 4.0;
    final centre = size.center(Offset.zero);
    var radius = size.shortestSide / 2 - stroke / 2;
    for (final (colour, progress) in rings) {
      final rect = Rect.fromCircle(center: centre, radius: radius);
      canvas.drawArc(
        rect,
        0,
        2 * math.pi,
        false,
        Paint()
          ..color = colour.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
      if (sweep > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          sweep,
          false,
          Paint()
            ..color = colour
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = stroke,
        );
      }
      radius -= stroke + gap;
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.rings.length != rings.length ||
      [for (var i = 0; i < rings.length; i++) old.rings[i].$2 != rings[i].$2]
          .any((changed) => changed);
}

/// One kind of data: its icon and name, today's value and a small chart of
/// the last days. Opens its page.
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.colour,
    required this.title,
    required this.value,
    required this.values,
    required this.days,
    required this.onTap,
    this.detail,
    this.valueColour,
  });

  final IconData icon;
  final Color colour;
  final String title;
  final String value;
  final String? detail;
  final Color? valueColour;

  /// One per bar, oldest first.
  final List<double> values;

  /// The day of each bar (for the labels under the chart).
  final List<DateTime> days;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Haptics.select();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(icon: icon, color: colour, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: AppTheme.navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.mutedText,
                    size: 28,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value,
                          style: TextStyle(
                            color: valueColour ?? AppTheme.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (detail case final detail?)
                          Text(
                            detail,
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: values.isEmpty
                        ? const SizedBox.shrink()
                        : _MiniBars(
                            values: values,
                            colour: colour,
                            first: days.isEmpty
                                ? ''
                                : DateFormat.E(locale).format(days.first),
                            last: l10n.chatToday,
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A health reading's card: the latest value (coloured when outside the
/// usual range) and the last readings as bars.
class _ReadingMetricCard extends StatelessWidget {
  const _ReadingMetricCard({
    required this.type,
    required this.readings,
    required this.onTap,
  });

  final HealthType type;
  final HealthViewModel readings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = readings.latest(type);
    final trend = readings.trend(type, count: 7);
    final look = latest == null ? null : healthFlagLook(l10n, latest.flag);
    return _MetricCard(
      icon: healthIcon(type),
      colour: switch (type) {
        HealthType.bloodPressure => const Color(0xFFD32F2F),
        HealthType.bloodSugar => const Color(0xFFC2185B),
        HealthType.heartRate => const Color(0xFFE53935),
        HealthType.weight => AppTheme.tealDark,
      },
      title: healthTypeLabel(l10n, type),
      value: latest == null
          ? l10n.healthNone
          : '${latest.display} ${healthUnit(type)}',
      valueColour: latest == null || latest.flag == HealthFlag.normal
          ? null
          : look!.$1,
      detail: look?.$2,
      values: [for (final r in trend) r.value],
      days: [for (final r in trend) r.measuredAt],
      onTap: onTap,
    );
  }
}

/// A small bar chart, the last bar strongest.
class _MiniBars extends StatelessWidget {
  const _MiniBars({
    required this.values,
    required this.colour,
    required this.first,
    required this.last,
  });

  final List<double> values;
  final Color colour;
  final String first;
  final String last;

  @override
  Widget build(BuildContext context) {
    final top = values.fold<double>(0, math.max);
    return ExcludeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: FractionallySizedBox(
                        heightFactor: top <= 0
                            ? 0.06
                            : math.max(values[i] / top, 0.06),
                        alignment: Alignment.bottomCenter,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: i == values.length - 1
                                ? colour
                                : colour.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                first,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
              ),
              Text(
                last,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens the health report: all of this tab's data in charts, to share.
class _ReportButton extends StatelessWidget {
  const _ReportButton();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openHealthReport(Navigator.of(context)),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.navy, Color(0xFF2C4A7A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.healthReportButton,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.healthReportButtonHint,
                      style: const TextStyle(
                        color: AppTheme.headerMuted,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: const Icon(
                  Icons.monitor_heart_rounded,
                  color: Color(0xFF7FE0D3),
                  size: 36,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card with an icon and title, as on the rest of the tab.
class _TabCard extends StatelessWidget {
  const _TabCard({
    required this.icon,
    required this.colour,
    required this.title,
    required this.children,
    this.trailing,
  });

  final IconData icon;
  final Color colour;
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(icon: icon, color: colour, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    color: AppTheme.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );
}

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final steps = health.stepsToday;
    final goal = health.stepGoal;
    final reached = steps >= goal;
    return _TabCard(
      icon: Icons.directions_walk_rounded,
      colour: AppTheme.teal,
      title: l10n.stepsTitle,
      trailing: IconButton(
        tooltip: l10n.stepsGoalTitle,
        icon: const Icon(Icons.flag_rounded),
        onPressed: () => _editGoal(context, health),
      ),
      children: [
        // Counts up to today's steps.
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: steps.toDouble()),
          duration: Motion.of(context, Motion.long),
          curve: Motion.curve,
          builder: (context, shown, _) => Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: number.format(shown.round()),
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    color: AppTheme.navy,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(
                  text: '  ${l10n.stepsTodayLabel}',
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end: goal == 0 ? 0 : math.min(steps / goal, 1),
            ),
            duration: Motion.of(context, Motion.long),
            curve: Motion.curve,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 12,
              color: reached ? AppTheme.safeGreen : AppTheme.teal,
              backgroundColor: AppTheme.border,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          reached ? l10n.stepsGoalReached : l10n.stepsGoal(number.format(goal)),
          style: TextStyle(
            fontSize: 16,
            color: reached ? AppTheme.safeGreen : AppTheme.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        _WeekBars(days: health.stepWeek, goal: goal),
        if (health.noStepSensor) ...[
          const SizedBox(height: 12),
          Text(l10n.stepsNoSensor, style: const TextStyle(fontSize: 16)),
        ] else if (!health.stepCounting) ...[
          const SizedBox(height: 12),
          Text(l10n.stepsEnableHint, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              final ok = await health.enableStepCounting();
              if (!ok && context.mounted) {
                showAppSnackBar(
                  context,
                  l10n.stepsPermissionNeeded,
                  isError: true,
                );
              }
            },
            icon: const Icon(Icons.directions_walk_rounded),
            label: Text(l10n.stepsEnable),
          ),
        ],
      ],
    );
  }

  Future<void> _editGoal(
    BuildContext context,
    DailyHealthViewModel health,
  ) async {
    final l10n = context.l10n;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final goal = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.stepsGoalTitle),
        children: [
          for (final g in const [2000, 3000, 4000, 6000, 8000, 10000])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, g),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.stepsGoal(number.format(g)),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: g == health.stepGoal
                        ? FontWeight.w800
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (goal != null) await health.setStepGoal(goal);
  }
}

/// Seven small bars, one per day, with the day's initial.
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.days, required this.goal});

  final List<StepDay> days;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final top = math.max(
      goal,
      days.fold<int>(0, (m, d) => math.max(m, d.steps)),
    );
    final number = NumberFormat.decimalPattern(locale);
    return Semantics(
      label: [
        for (final d in days)
          '${DateFormat.EEEE(locale).format(d.day)}: ${number.format(d.steps)}',
      ].join(', '),
      excludeSemantics: true,
      child: SizedBox(
        height: 90,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, d) in days.indexed)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0.02,
                            end: top == 0
                                ? 0.02
                                : math.max(d.steps / top, 0.02),
                          ),
                          duration: Motion.of(context, Motion.long),
                          curve: Motion.curve,
                          builder: (context, factor, bar) =>
                              FractionallySizedBox(
                                heightFactor: factor,
                                child: bar,
                              ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: d.steps >= goal
                                  ? AppTheme.safeGreen
                                  : (i == days.length - 1
                                        ? AppTheme.teal
                                        : AppTheme.teal.withValues(
                                            alpha: 0.45,
                                          )),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const SizedBox(width: double.infinity),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.E(locale).format(d.day).substring(0, 1),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Screen time: how long the phone's screen was on today, how long the
/// user spent away from it during the day, the last week, and a gentle
/// note. Android needs "Usage access" turned on once for this.
class _ScreenTimeCard extends StatefulWidget {
  const _ScreenTimeCard();

  @override
  State<_ScreenTimeCard> createState() => _ScreenTimeCardState();
}

class _ScreenTimeCardState extends State<_ScreenTimeCard> {
  static const _onColour = Color(0xFF7B4FD6);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ScreenTimeViewModel?>()?.start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screen = context.watch<ScreenTimeViewModel?>();
    if (screen == null) return const SizedBox.shrink();
    final today = screen.today;
    return _TabCard(
      icon: Icons.phone_android_rounded,
      colour: _onColour,
      title: l10n.screenTimeTitle,
      trailing: screen.hasAccess
          ? IconButton(
              tooltip: l10n.screenTimeRefresh,
              onPressed: screen.isLoading ? null : screen.refresh,
              icon: const Icon(Icons.refresh_rounded),
            )
          : null,
      children: [
        if (!screen.hasAccess) ...[
          Text(l10n.screenTimeIntro, style: const TextStyle(fontSize: 17)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: screen.requestAccess,
            icon: const Icon(Icons.lock_open_rounded),
            label: Text(l10n.screenTimeAllow),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.screenTimeAllowHint,
            style: const TextStyle(fontSize: 15, color: AppTheme.mutedText),
          ),
        ] else if (today == null)
          screen.failed
              ? Text(
                  l10n.screenTimeFailed,
                  style: const TextStyle(fontSize: 17),
                )
              : const LinearProgressIndicator()
        else ...[
          Row(
            children: [
              Expanded(
                child: _ScreenStat(
                  icon: Icons.phone_android_rounded,
                  colour: _onColour,
                  value: sleepLengthText(l10n, today.onScreen),
                  label: l10n.screenTimeOnToday,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScreenStat(
                  icon: Icons.park_rounded,
                  colour: AppTheme.safeGreen,
                  value: sleepLengthText(l10n, today.offScreen),
                  label: l10n.screenTimeOffToday,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ScreenWeekBars(days: screen.week, onColour: _onColour),
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            children: [
              for (final (colour, label) in [
                (_onColour, l10n.screenTimeLegendOn),
                (AppTheme.safeGreen, l10n.screenTimeLegendOff),
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colour,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: const TextStyle(fontSize: 15)),
                  ],
                ),
            ],
          ),
          if (screen.advice case final advice?) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: advice == ScreenTimeAdvice.balanced
                    ? const Color(0xFFE6F6EC)
                    : AppTheme.orangeSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (advice) {
                      ScreenTimeAdvice.balanced => Icons.thumb_up_rounded,
                      ScreenTimeAdvice.high => Icons.visibility_rounded,
                      ScreenTimeAdvice.lateNight => Icons.bedtime_rounded,
                    },
                    color: advice == ScreenTimeAdvice.balanced
                        ? AppTheme.safeGreen
                        : AppTheme.orangeDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      switch (advice) {
                        ScreenTimeAdvice.balanced => l10n.screenTimeBalanced,
                        ScreenTimeAdvice.high => l10n.screenTimeHigh,
                        ScreenTimeAdvice.lateNight => l10n.screenTimeLateNight,
                      },
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// One number of the screen-time card: "2 h 15 min" and what it is.
class _ScreenStat extends StatelessWidget {
  const _ScreenStat({
    required this.icon,
    required this.colour,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color colour;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: colour.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: colour),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            color: AppTheme.navy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 15)),
      ],
    ),
  );
}

/// Seven days, each with two bars: time on the screen and time away from
/// it during the waking hours.
class _ScreenWeekBars extends StatelessWidget {
  const _ScreenWeekBars({required this.days, required this.onColour});

  final List<ScreenTimeDay> days;
  final Color onColour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final top = days.fold<int>(
      1,
      (m, d) =>
          math.max(m, math.max(d.onScreen.inMinutes, d.offScreen.inMinutes)),
    );
    Widget bar(Duration length, Color colour) => Flexible(
      child: FractionallySizedBox(
        heightFactor: math.max(length.inMinutes / top, 0.02),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colour,
            borderRadius: BorderRadius.circular(3),
          ),
          child: const SizedBox(width: double.infinity),
        ),
      ),
    );
    return Semantics(
      label: [
        for (final d in days)
          '${DateFormat.EEEE(locale).format(d.day)}: '
              '${sleepLengthText(l10n, d.onScreen)} ${l10n.screenTimeLegendOn}, '
              '${sleepLengthText(l10n, d.offScreen)} ${l10n.screenTimeLegendOff}',
      ].join('; '),
      excludeSemantics: true,
      child: SizedBox(
        height: 100,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [bar(d.onScreen, onColour)],
                              ),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  bar(d.offScreen, AppTheme.safeGreen),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.E(locale).format(d.day).substring(0, 1),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SleepCard extends StatelessWidget {
  const _SleepCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final last = health.lastSleep;
    final time = DateFormat.jm(Localizations.localeOf(context).languageCode);
    return _TabCard(
      icon: Icons.bedtime_rounded,
      colour: AppTheme.navy,
      title: l10n.sleepTitle,
      children: [
        if (last == null)
          Text(l10n.sleepNone, style: const TextStyle(fontSize: 17))
        else ...[
          Text(
            l10n.sleepLastNight(sleepLengthText(l10n, last.length)),
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${time.format(last.from)} – ${time.format(last.to)}'
            '${last.source == HealthSource.healthConnect ? ' · ${l10n.fromHealthConnect}' : ''}',
            style: const TextStyle(fontSize: 16, color: AppTheme.mutedText),
          ),
          if (last.source == HealthSource.manual)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => health.removeSleep(last),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.removeButton),
              ),
            ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _logSleep(context, health),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.sleepLog),
        ),
      ],
    );
  }

  Future<void> _logSleep(
    BuildContext context,
    DailyHealthViewModel health,
  ) async {
    final l10n = context.l10n;
    final bed = await showTimePicker(
      context: context,
      helpText: l10n.sleepBedtime,
      initialTime: const TimeOfDay(hour: 22, minute: 0),
    );
    if (bed == null || !context.mounted) return;
    final wake = await showTimePicker(
      context: context,
      helpText: l10n.sleepWake,
      initialTime: const TimeOfDay(hour: 6, minute: 30),
    );
    if (wake == null || !context.mounted) return;
    final now = DateTime.now();
    var to = DateTime(now.year, now.month, now.day, wake.hour, wake.minute);
    if (to.isAfter(now)) to = to.subtract(const Duration(days: 1));
    var from = DateTime(to.year, to.month, to.day, bed.hour, bed.minute);
    if (!from.isBefore(to)) from = from.subtract(const Duration(days: 1));
    final ok = await health.logSleep(from, to);
    if (!ok && context.mounted) {
      showAppSnackBar(context, l10n.sleepInvalid, isError: true);
    }
  }
}

/// "Take a photo of your food": Gemini guesses each food and its calories,
/// and the user checks (and can correct or remove) them before saving.
Future<void> takeFoodPhoto(
  BuildContext context, {
  required bool fromCamera,
}) async {
  final l10n = context.l10n;
  final health = context.read<DailyHealthViewModel>();
  final outcome = await health.estimateFoodPhoto(fromCamera: fromCamera);
  if (!context.mounted) return;
  switch (outcome.result) {
    case FoodPhotoResult.cancelled:
      return;
    case FoodPhotoResult.notFood:
      showAppSnackBar(context, l10n.foodPhotoNotFood, isError: true);
      return;
    case FoodPhotoResult.failed:
      showAppSnackBar(context, l10n.foodPhotoFailed, isError: true);
      return;
    case FoodPhotoResult.estimated:
      break;
  }
  final guesses = outcome.estimate!.items;
  final names = [for (final g in guesses) TextEditingController(text: g.name)];
  final kcals = [
    for (final g in guesses) TextEditingController(text: '${g.kcal}'),
  ];
  final kept = List<bool>.filled(guesses.length, true);
  final number = NumberFormat.decimalPattern(
    Localizations.localeOf(context).languageCode,
  );
  List<FoodGuess> checked() => [
    for (var i = 0; i < guesses.length; i++)
      if (kept[i] &&
          names[i].text.trim().isNotEmpty &&
          int.tryParse(kcals[i].text.trim()) != null)
        FoodGuess(
          name: names[i].text.trim(),
          kcal: int.parse(kcals[i].text.trim()),
        ),
  ];
  Haptics.confirm();
  final ok = await showDialogWithControllers<bool>(
    context: context,
    controllers: [...names, ...kcals],
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) {
        final total = checked().fold(0, (sum, f) => sum + f.kcal);
        return AlertDialog(
          title: Text(l10n.foodPhotoReviewTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.foodPhotoReviewNote,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppTheme.mutedText,
                  ),
                ),
                for (var i = 0; i < guesses.length; i++)
                  if (kept[i])
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: names[i],
                              textCapitalization: TextCapitalization.sentences,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: l10n.foodName,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: kcals[i],
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'kcal',
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.foodRemove(names[i].text),
                            onPressed: () => setState(() => kept[i] = false),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: 16),
                Text(
                  l10n.foodPhotoTotal(number.format(total)),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: checked().isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: Text(l10n.saveButton),
            ),
          ],
        );
      },
    ),
  );
  final foods = checked();
  if (ok != true || foods.isEmpty) return;
  await health.addFoods(foods);
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    l10n.foodPhotoSaved(number.format(foods.fold(0, (sum, f) => sum + f.kcal))),
  );
}

class _FoodCard extends StatelessWidget {
  const _FoodCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final locale = Localizations.localeOf(context).languageCode;
    final number = NumberFormat.decimalPattern(locale);
    final time = DateFormat.jm(locale);
    final food = health.foodToday;
    final burned = health.kcalBurnedToday;
    return _TabCard(
      icon: Icons.restaurant_rounded,
      colour: AppTheme.orange,
      title: l10n.foodTitle,
      children: [
        Text(
          l10n.foodEaten(number.format(health.kcalToday)),
          style: const TextStyle(
            color: AppTheme.navy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (burned != null)
          Text(
            '${l10n.foodBurned(number.format(burned))} · '
            '${l10n.fromHealthConnect}',
            style: const TextStyle(fontSize: 16, color: AppTheme.mutedText),
          ),
        const SizedBox(height: 6),
        if (food.isEmpty)
          Text(l10n.foodNone, style: const TextStyle(fontSize: 16))
        else
          for (final f in food)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(f.name.isEmpty ? l10n.foodTitle : f.name),
              subtitle: Text(
                '${number.format(f.kcal)} kcal · ${time.format(f.at)}'
                '${f.source == HealthSource.healthConnect ? ' · ${l10n.fromHealthConnect}' : ''}',
              ),
              trailing: f.source == HealthSource.manual
                  ? IconButton(
                      tooltip: l10n.foodRemove(f.name),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => health.removeFood(f),
                    )
                  : null,
            ),
        const SizedBox(height: 8),
        if (health.canEstimateFood) ...[
          SmoothSwitch(
            child: health.estimatingFood
                ? Padding(
                    key: const ValueKey('estimating'),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.foodPhotoWorking,
                              style: const TextStyle(fontSize: 17),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    key: const ValueKey('photo'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.orange,
                        ),
                        onPressed: () =>
                            takeFoodPhoto(context, fromCamera: true),
                        icon: const Icon(Icons.photo_camera_rounded),
                        label: Text(l10n.foodPhoto),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            takeFoodPhoto(context, fromCamera: false),
                        icon: const Icon(Icons.photo_library_rounded),
                        label: Text(l10n.foodPhotoGallery),
                      ),
                      Text(
                        l10n.foodPhotoHint,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
        ],
        // Typing it in stays, as the second choice next to a photo.
        if (health.canEstimateFood)
          OutlinedButton.icon(
            onPressed: health.estimatingFood
                ? null
                : () => _addFood(context, health),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.foodAdd),
          )
        else
          FilledButton.icon(
            onPressed: () => _addFood(context, health),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.foodAdd),
          ),
      ],
    );
  }

  Future<void> _addFood(
    BuildContext context,
    DailyHealthViewModel health,
  ) async {
    final l10n = context.l10n;
    final ms = Localizations.localeOf(context).languageCode == 'ms';
    final name = TextEditingController();
    final kcal = TextEditingController();
    final ok = await showDialogWithControllers<bool>(
      context: context,
      controllers: [name, kcal],
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.foodAdd),
        // The boxes come first, so a quick choice is seen filling them;
        // the chosen one is highlighted.
        content: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l10n.foodName),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: kcal,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l10n.foodKcal),
                ),
                const SizedBox(height: 16),
                Text(l10n.foodQuick, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final q in quickFoods)
                      ChoiceChip(
                        label: Text('${ms ? q.ms : q.en} · ${q.kcal}'),
                        selected:
                            name.text == (ms ? q.ms : q.en) &&
                            kcal.text == '${q.kcal}',
                        onSelected: (_) => setState(() {
                          name.text = ms ? q.ms : q.en;
                          kcal.text = '${q.kcal}';
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
    final foodName = name.text.trim();
    final calories = int.tryParse(kcal.text.trim());
    if (ok != true || foodName.isEmpty || calories == null) return;
    await health.addFood(foodName, calories);
  }
}

class _HealthConnectCard extends StatelessWidget {
  const _HealthConnectCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final status = health.healthConnectStatus;
    final connected = health.healthConnectConnected;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _TabCard(
        icon: Icons.sync_rounded,
        colour: AppTheme.safeGreen,
        title: l10n.hcTitle,
        children: [
          Text(switch ((status, connected)) {
            (_, true) => l10n.hcConnected,
            (HealthConnectStatus.unavailable, _) => l10n.hcUnavailable,
            _ => l10n.hcIntro,
          }, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          if (connected)
            OutlinedButton.icon(
              onPressed: health.healthConnectBusy
                  ? null
                  : health.refreshHealthConnect,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.hcRefresh),
            )
          else if (status != HealthConnectStatus.unavailable)
            FilledButton.icon(
              onPressed: health.healthConnectBusy
                  ? null
                  : health.connectHealthConnect,
              icon: const Icon(Icons.link_rounded),
              label: Text(
                status == HealthConnectStatus.needsInstall
                    ? l10n.hcInstall
                    : l10n.hcConnect,
              ),
            ),
        ],
      ),
    );
  }
}
