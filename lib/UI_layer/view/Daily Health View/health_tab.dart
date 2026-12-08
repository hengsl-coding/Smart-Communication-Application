import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../../viewmodel/Health Suggestion ViewModel/health_suggestion_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../../viewmodel/Screen Time ViewModel/screen_time_viewmodel.dart';
import '../Health Report View/health_report_view.dart';
import '../Health View/health_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/dialog_controllers.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/haptics.dart';
import '../Shared Widgets/more_info.dart';
import '../Settings View/health_details_view.dart';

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
            sleepGoalMinutes: daily.sleepGoalMinutes,
            kcal: daily.kcalToday,
            kcalGoal: daily.kcalGoal,
            onSteps: () => _open(l10n.stepsTitle, const [_StepsCard()]),
            onSleep: () => _open(l10n.sleepTitle, const [_SleepCard()]),
            onFood: () => _open(l10n.foodTitle, const [_FoodCard()]),
          ),
          const _TipsCard(),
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
          const _WatchCard(),
          for (final type in HealthType.values)
            _ReadingMetricCard(
              type: type,
              readings: readings,
              onTap: () => _open(healthTypeLabel(l10n, type), [
                HealthReadingCard(type: type),
              ]),
            ),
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
    required this.sleepGoalMinutes,
    required this.kcal,
    required this.kcalGoal,
    required this.onSteps,
    required this.onSleep,
    required this.onFood,
  });

  final int steps;
  final int stepGoal;
  final Duration? sleep;
  final int sleepGoalMinutes;
  final int kcal;
  final int kcalGoal;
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
      (_foodColour, kcalGoal == 0 ? 0.0 : kcal / kcalGoal),
      (_stepsColour, stepGoal == 0 ? 0.0 : steps / stepGoal),
      (
        _sleepColour,
        sleepGoalMinutes == 0 ? 0.0 : sleepMinutes / sleepGoalMinutes,
      ),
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
                    '${number.format(kcalGoal)} kcal',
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
                    goal: '/${number.format(kcalGoal)} kcal',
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
                    goal:
                        '/${_hoursText(sleepGoalMinutes)} '
                        '${l10n.healthHoursShort}',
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
    var latest = readings.latest(type);
    final trend = readings.trend(type, count: 7);
    // Heart rate and blood oxygen: a linked watch's reading, when it is
    // newer than any typed in (without a watch they are typed in or said
    // to the assistant, like blood pressure, blood sugar and weight).
    String? fromWatch;
    if (type == HealthType.heartRate || type == HealthType.bloodOxygen) {
      final watch = context.watch<DailyHealthViewModel>().watch;
      final sample = type == HealthType.heartRate
          ? watch?.latestHeartRate
          : watch?.latestOxygen;
      if (sample != null &&
          (latest == null || sample.at.isAfter(latest.measuredAt))) {
        latest = HealthReading(
          readingId: 'watch',
          userId: '',
          type: type,
          value: sample.value.roundToDouble(),
          measuredAt: sample.at,
        );
        fromWatch = l10n.watchReadingFrom(
          MaterialLocalizations.of(context)
              .formatTimeOfDay(TimeOfDay.fromDateTime(sample.at)),
        );
      }
    }
    final look = latest == null ? null : healthFlagLook(l10n, latest.flag);
    final detail = [?fromWatch, ?look?.$2];
    return _MetricCard(
      icon: healthIcon(type),
      colour: switch (type) {
        HealthType.bloodPressure => const Color(0xFFD32F2F),
        HealthType.bloodSugar => const Color(0xFFC2185B),
        HealthType.heartRate => const Color(0xFFE53935),
        HealthType.weight => AppTheme.tealDark,
        HealthType.bloodOxygen => const Color(0xFF1565C0),
      },
      title: healthTypeLabel(l10n, type),
      value: latest == null
          ? l10n.healthNone
          : '${latest.display} ${healthUnit(type)}',
      valueColour: latest == null || latest.flag == HealthFlag.normal
          ? null
          : look!.$1,
      detail: detail.isEmpty ? null : detail.join(' · '),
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
          // Scaled down rather than overflowing the small chart at large
          // text sizes.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (label, align) in [
                (first, Alignment.centerLeft),
                (last, Alignment.centerRight),
              ])
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: align,
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ),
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

/// "Today's tips for you": Gemini's health and exercise suggestions for
/// an older person, from today's steps, sleep, food, readings and medical
/// card, each with an icon, a short title and a sentence or two. They can
/// be read aloud, and "New tips" asks for different ideas. A very high or
/// low reading shows "Please rest today" instead.
class _TipsCard extends StatefulWidget {
  const _TipsCard();

  @override
  State<_TipsCard> createState() => _TipsCardState();
}

class _TipsCardState extends State<_TipsCard> {
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Made when the tab opens, and again in a new language.
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HealthSuggestionViewModel?>()?.load();
    });
  }

  static (IconData, Color) _look(SuggestionKind kind) => switch (kind) {
    SuggestionKind.activity => (Icons.directions_walk_rounded, _stepsColour),
    SuggestionKind.food => (Icons.restaurant_rounded, _foodColour),
    SuggestionKind.sleep => (Icons.bedtime_rounded, _sleepColour),
    SuggestionKind.water => (Icons.water_drop_rounded, const Color(0xFF1E88E5)),
    SuggestionKind.checkup => (Icons.monitor_heart_rounded, AppTheme.sosRed),
    SuggestionKind.rest => (Icons.self_improvement_rounded, AppTheme.teal),
  };

  @override
  Widget build(BuildContext context) {
    final tips = context.watch<HealthSuggestionViewModel?>();
    if (tips == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final suggestions = tips.suggestions;
    final urgent = tips.urgentReading;

    final Widget body;
    if (urgent != null) {
      body = Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.sosSurface,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.sosRed,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.healthTipsUrgentTitle,
                    style: const TextStyle(
                      color: AppTheme.sosRed,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.healthTipsUrgent(
                      healthTypeLabel(l10n, urgent.type),
                      urgent.display,
                    ),
                    style: const TextStyle(fontSize: 17, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (tips.loading || suggestions == null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          children: [
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                l10n.healthTipsLoading,
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (suggestions.summary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                suggestions.summary,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          for (final s in suggestions.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _look(s.kind).$2.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _look(s.kind).$1,
                      color: _look(s.kind).$2,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (s.detail.isNotEmpty) MoreInfo(details: s.detail),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (suggestions.goals case final goals?) _GoalsSuggestion(goals),
          const _BasedOnRow(),
          if (!suggestions.fromAi && tips.aiAvailable)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.healthTipsOffline,
                style: const TextStyle(
                  color: AppTheme.orangeDark,
                  fontSize: 15,
                ),
              ),
            ),
          Text(
            l10n.healthTipsNote,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 14),
          ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.teal,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.healthTipsTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (tips.aiAvailable)
                        Text(
                          l10n.healthTipsAiBadge,
                          style: const TextStyle(
                            color: AppTheme.tealDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (suggestions != null && urgent == null && !tips.loading)
                  IconButton(
                    tooltip: l10n.healthTipsReadAloud,
                    iconSize: 28,
                    icon: const Icon(Icons.volume_up_rounded),
                    onPressed: () => context
                        .read<VoiceAssistanceViewModel?>()
                        ?.speak(suggestions.spoken),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(padding: const EdgeInsets.only(right: 8), child: body),
            if (urgent == null && tips.aiAvailable)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: tips.loading
                      ? null
                      : () => context.read<HealthSuggestionViewModel>().load(
                          refresh: true,
                        ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(
                    l10n.healthTipsRefresh,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
          ],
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
        if (health.stepsFromEarlierSync case final at?)
          Text(
            l10n.stepsFromEarlierSync(
              MaterialLocalizations.of(context)
                  .formatTimeOfDay(TimeOfDay.fromDateTime(at)),
            ),
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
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

/// "Take a photo of your food": Gemini names each food and its weight, the
/// food table checks the calories, and the user checks (and can correct or
/// remove) them on a full screen before saving. `true` when a meal was
/// saved.
Future<bool> takeFoodPhoto(
  BuildContext context, {
  required bool fromCamera,
  bool retry = false,
}) async {
  final l10n = context.l10n;
  final health = context.read<DailyHealthViewModel>();
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final outcome = await health.estimateFoodPhoto(
    fromCamera: fromCamera,
    retry: retry,
  );
  if (!context.mounted) return false;
  switch (outcome.result) {
    case FoodPhotoResult.cancelled:
      return false;
    case FoodPhotoResult.notFood:
      showAppSnackBar(context, l10n.foodPhotoNotFood, isError: true);
      return false;
    case FoodPhotoResult.failed:
      // The same photo can be checked again, without taking a new one.
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.foodPhotoFailed),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 8),
            action: health.canRetryFoodPhoto
                ? SnackBarAction(
                    label: l10n.foodPhotoTryAgain,
                    textColor: Colors.white,
                    onPressed: () {
                      if (context.mounted) {
                        takeFoodPhoto(
                          context,
                          fromCamera: fromCamera,
                          retry: true,
                        );
                      }
                    },
                  )
                : null,
          ),
        );
      return false;
    case FoodPhotoResult.estimated:
      break;
  }
  Haptics.confirm();
  final foods = await navigator.push<List<FoodGuess>>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _FoodReviewPage(guesses: outcome.estimate!.items),
    ),
  );
  if (foods == null || foods.isEmpty) return false;
  await health.addFoods(foods);
  if (!context.mounted) return true;
  final number = NumberFormat.decimalPattern(
    Localizations.localeOf(context).languageCode,
  );
  showAppSnackBar(
    context,
    l10n.foodPhotoSaved(number.format(foods.fold(0, (sum, f) => sum + f.kcal))),
  );
  return true;
}

/// "Is this right?": each food on its own card, with plenty of room for
/// its name, how it was checked against the food table, a choice between
/// the table's and Gemini's calories when they differ, and the total with
/// Save always at the bottom.
class _FoodReviewPage extends StatefulWidget {
  const _FoodReviewPage({required this.guesses});

  final List<FoodGuess> guesses;

  @override
  State<_FoodReviewPage> createState() => _FoodReviewPageState();
}

class _FoodReviewPageState extends State<_FoodReviewPage> {
  late final List<TextEditingController> _names = [
    for (final g in widget.guesses) TextEditingController(text: g.name),
  ];
  late final List<TextEditingController> _kcals = [
    for (final g in widget.guesses) TextEditingController(text: '${g.kcal}'),
  ];
  late final List<bool> _kept = List.filled(widget.guesses.length, true);

  @override
  void dispose() {
    for (final c in [..._names, ..._kcals]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The foods to save, as now on screen (with how each was checked).
  List<FoodGuess> get _foods => [
    for (var i = 0; i < widget.guesses.length; i++)
      if (_kept[i] &&
          _names[i].text.trim().isNotEmpty &&
          int.tryParse(_kcals[i].text.trim()) != null)
        widget.guesses[i].copyWith(
          name: _names[i].text.trim(),
          kcal: int.parse(_kcals[i].text.trim()),
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final foods = _foods;
    final total = foods.fold(0, (sum, f) => sum + f.kcal);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.foodPhotoReviewTitle)),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 8)],
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.foodPhotoTotal(number.format(total)),
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: AppTheme.navy,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(132, 60)),
                onPressed: foods.isEmpty
                    ? null
                    : () => Navigator.pop(context, foods),
                icon: const Icon(Icons.check_rounded, size: 28),
                label: Text(l10n.saveButton),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.orangeSurface,
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.orangeDark,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.foodPhotoReviewNote,
                    style: const TextStyle(color: AppTheme.navy, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < widget.guesses.length; i++)
            if (_kept[i])
              _ReviewFoodCard(
                guess: widget.guesses[i],
                name: _names[i],
                kcal: _kcals[i],
                onChanged: () => setState(() {}),
                onRemove: () => setState(() => _kept[i] = false),
              ),
          if (widget.guesses.any((g) => g.reference != null)) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 18,
                  color: AppTheme.mutedText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.foodTableSource,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One food to check: a coloured mark for how it was checked, its name
/// across the whole width, the check in words, the choice when Gemini and
/// the table differ, and its calories.
class _ReviewFoodCard extends StatelessWidget {
  const _ReviewFoodCard({
    required this.guess,
    required this.name,
    required this.kcal,
    required this.onChanged,
    required this.onRemove,
  });

  final FoodGuess guess;
  final TextEditingController name;
  final TextEditingController kcal;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final reference = guess.reference?.nameIn(language) ?? '';
    final grams = guess.grams ?? 0;
    final chosen = int.tryParse(kcal.text.trim());
    final (colour, icon, text) = switch (guess.check) {
      FoodCheck.matches => (
        AppTheme.safeGreen,
        Icons.verified_rounded,
        l10n.foodCheckMatches(reference, grams),
      ),
      FoodCheck.differs => (
        AppTheme.orangeDark,
        Icons.warning_amber_rounded,
        l10n.foodCheckDiffers(reference, grams),
      ),
      FoodCheck.aiOnly => (
        AppTheme.mutedText,
        Icons.auto_awesome_rounded,
        l10n.foodCheckAiOnly,
      ),
    };

    void pick(int value) {
      kcal.text = '$value';
      onChanged();
    }

    return Card(
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        side: BorderSide(color: colour.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colour.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: colour, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: name,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.foodName,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: const UnderlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.foodRemove(name.text),
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(
                text,
                style: TextStyle(
                  color: guess.check == FoodCheck.aiOnly
                      ? AppTheme.mutedText
                      : AppTheme.navy,
                  fontSize: 15,
                ),
              ),
            ),
            if (guess.check == FoodCheck.differs) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Row(
                  children: [
                    if (guess.tableKcal case final table?)
                      Expanded(
                        child: _KcalChoice(
                          icon: Icons.menu_book_rounded,
                          label: l10n.foodCheckTable(table),
                          selected: chosen == table,
                          onTap: () => pick(table),
                        ),
                      ),
                    const SizedBox(width: 10),
                    if (guess.aiKcal case final ai?)
                      Expanded(
                        child: _KcalChoice(
                          icon: Icons.auto_awesome_rounded,
                          label: l10n.foodCheckGemini(ai),
                          selected: chosen == ai,
                          onTap: () => pick(ai),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 150,
                  child: TextField(
                    controller: kcal,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => onChanged(),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'kcal',
                      suffixText: 'kcal',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the two calorie values to choose from (the food table's or
/// Gemini's): a big card, ticked and teal when chosen.
class _KcalChoice extends StatelessWidget {
  const _KcalChoice({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppTheme.tealSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppTheme.tealDark : const Color(0xFFD5DEDC),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  color: selected ? AppTheme.tealDark : AppTheme.mutedText,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.navy,
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Food and calories: how much was eaten today against a daily guide,
/// the ways to add food (a photo first), today's food, and how often
/// Gemini's photo estimates agreed with the food table.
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
    final eaten = health.kcalToday;
    final share = health.kcalGoal == 0 ? 0.0 : eaten / health.kcalGoal;
    final stats = health.foodCheckStats;
    final busy = health.estimatingFood;

    return _TabCard(
      icon: Icons.restaurant_rounded,
      colour: AppTheme.orange,
      title: l10n.foodTitle,
      children: [
        // Today against the daily guide.
        Semantics(
          label: l10n.foodEaten(number.format(eaten)),
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CountUpText(
                value: eaten,
                format: number.format,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  color: AppTheme.navy,
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  'kcal',
                  style: TextStyle(
                    color: AppTheme.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          l10n.foodGuideOf(number.format(health.kcalGoal)),
          style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: share.clamp(0.0, 1.0)),
              duration: Motion.of(context, Motion.long),
              curve: Motion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 12,
                color: share > 1 ? AppTheme.sosRed : AppTheme.orange,
                backgroundColor: AppTheme.orangeSurface,
              ),
            ),
          ),
        ),
        if (burned != null) ...[
          const SizedBox(height: 6),
          Text(
            '${l10n.foodBurned(number.format(burned))} · '
            '${l10n.fromHealthConnect}',
            style: const TextStyle(fontSize: 15, color: AppTheme.mutedText),
          ),
        ],
        const SizedBox(height: 16),
        // Adding food: a photo first, then choosing one or typing it.
        if (health.canEstimateFood) ...[
          SmoothSwitch(
            child: busy
                ? Container(
                    key: const ValueKey('estimating'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.orangeSurface,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Row(
                      children: [
                        const SizedBox.square(
                          dimension: 26,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.foodPhotoWorking,
                              style: const TextStyle(
                                color: AppTheme.navy,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : FilledButton.icon(
                    key: const ValueKey('photo'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.orange,
                      minimumSize: const Size.fromHeight(64),
                    ),
                    onPressed: () => takeFoodPhoto(context, fromCamera: true),
                    icon: const Icon(Icons.photo_camera_rounded, size: 28),
                    label: Text(l10n.foodPhoto),
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: busy
                      ? null
                      : () => takeFoodPhoto(context, fromCamera: false),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(l10n.foodPhotoGallery),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: busy ? null : () => _addFood(context, health),
                  icon: const Icon(Icons.edit_rounded),
                  label: Text(l10n.foodAddByName),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.foodPhotoHint,
            style: const TextStyle(fontSize: 14, color: AppTheme.mutedText),
          ),
        ] else
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
            ),
            onPressed: () => _addFood(context, health),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.foodAdd),
          ),
        const SizedBox(height: 18),
        // Today's food.
        Semantics(
          header: true,
          child: Text(
            l10n.foodTodayTitle,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (food.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              l10n.foodNone,
              style: const TextStyle(fontSize: 16, color: AppTheme.mutedText),
            ),
          )
        else
          for (final f in food)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 6, 0, 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F1),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.orange.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.restaurant_rounded,
                        color: AppTheme.orangeDark,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name.isEmpty ? l10n.foodTitle : f.name,
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${number.format(f.kcal)} kcal · '
                            '${time.format(f.at)}'
                            '${f.source == HealthSource.healthConnect ? ' · ${l10n.fromHealthConnect}' : ''}',
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (f.source == HealthSource.manual)
                      IconButton(
                        tooltip: l10n.foodRemove(f.name),
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => health.removeFood(f),
                      ),
                  ],
                ),
              ),
            ),
        // The cross-check so far, for the curious (and the report).
        if (stats.total > 0) ...[
          const SizedBox(height: 16),
          _FoodCheckStatsTile(stats: stats),
        ],
      ],
    );
  }

  Future<void> _addFood(
    BuildContext context,
    DailyHealthViewModel health,
  ) async {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final ms = language == 'ms';
    final name = TextEditingController();
    final kcal = TextEditingController();
    final grams = TextEditingController(text: '100');
    // Typing a name searches the food list (also without Gemini); a
    // chosen food gives its calories for the amount eaten.
    var results = <FoodReference>[];
    FoodReference? picked;
    var searchId = 0;
    final ok = await showDialogWithControllers<bool>(
      context: context,
      controllers: [name, kcal, grams],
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
                  onChanged: (text) {
                    if (picked != null && text != picked!.nameIn(language)) {
                      picked = null;
                    }
                    setState(() {});
                    final id = ++searchId;
                    health.searchFoods(text).then((found) {
                      if (id == searchId && context.mounted) {
                        setState(() => results = found);
                      }
                    });
                  },
                  decoration: InputDecoration(
                    labelText: l10n.foodName,
                    hintText: l10n.foodSearchLabel,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                if (picked == null && results.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final food in results.take(4))
                        ActionChip(
                          avatar: const Icon(Icons.restaurant_rounded),
                          label: Text(
                            '${food.nameIn(language)} · '
                            '${food.kcalPer100g.round()} kcal/100 g',
                          ),
                          onPressed: () => setState(() {
                            picked = food;
                            name.text = food.nameIn(language);
                            kcal.text =
                                '${food.kcalFor(int.tryParse(grams.text) ?? 100)}';
                          }),
                        ),
                    ],
                  ),
                ] else if (picked == null && name.text.trim().length >= 3) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.foodSearchNone,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
                if (picked case final food?) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: grams,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (text) => setState(
                      () => kcal.text =
                          '${food.kcalFor(int.tryParse(text) ?? 0)}',
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.foodGramsLabel,
                      helperText:
                          '${food.kcalPer100g.round()} kcal/100 g · '
                          '${l10n.foodTableSource}',
                      helperMaxLines: 2,
                    ),
                  ),
                ],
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

const Color _heartColour = Color(0xFFD0384E);

/// The one connection for outside health data: Health Connect, where a
/// watch's app (e.g. Mi Fitness for a Xiaomi Watch S4) or other health
/// apps save it. Shows the heart rate, blood oxygen and last night's sleep
/// stages read from it; steps, sleep, meals and calories go to their own
/// cards.
class _WatchCard extends StatelessWidget {
  const _WatchCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final status = health.healthConnectStatus;
    final connected = health.healthConnectConnected || health.watchLinked;
    final busy = health.healthConnectBusy || health.watchBusy;
    final watch = health.watch;
    final synced = health.watchSyncedAt;
    String time(DateTime t) =>
        MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(t));
    String bpm(double v) => l10n.watchBpm(v.round().toString());

    final children = <Widget>[];
    final connectButton = FilledButton.icon(
      onPressed: busy ? null : health.connectHealthConnect,
      icon: const Icon(Icons.link_rounded),
      label: Text(
        status == HealthConnectStatus.needsInstall
            ? l10n.hcInstall
            : l10n.hcConnect,
      ),
    );
    if (status == HealthConnectStatus.unavailable) {
      children.add(
        Text(l10n.hcUnavailable, style: const TextStyle(fontSize: 16)),
      );
    } else if (!connected) {
      children.addAll([
        MoreInfo(summary: l10n.hcIntroShort, details: l10n.hcIntro),
        const SizedBox(height: 8),
        connectButton,
      ]);
    } else if (!health.watchLinked) {
      // Steps and sleep allowed, heart rate and oxygen not (yet).
      children.addAll([
        Text(l10n.hcAllowReadings, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 8),
        connectButton,
      ]);
    } else if (watch == null || !watch.hasData) {
      children.add(
        Text(l10n.watchNoData, style: const TextStyle(fontSize: 16)),
      );
    } else {
      final heart = watch.latestHeartRate;
      if (heart != null) {
        final flag = HealthReading(
          readingId: '',
          userId: '',
          type: HealthType.heartRate,
          value: heart.value,
          measuredAt: heart.at,
        ).flag;
        children.add(
          _WatchRow(
            icon: Icons.favorite_rounded,
            colour: _heartColour,
            label: l10n.watchHeartRate,
            value: bpm(heart.value),
            detail: [
              l10n.watchMeasuredAt(time(heart.at)),
              if (watch.restingHeartRate case final r?)
                '${l10n.watchResting} ${bpm(r)}',
              if (watch.lowestHeartRateToday case final low?)
                l10n.watchRangeToday(
                  low.round().toString(),
                  watch.highestHeartRateToday!.round().toString(),
                ),
            ].join(' · '),
            warning: switch (flag) {
              HealthFlag.high || HealthFlag.urgent => l10n.watchHeartHigh,
              HealthFlag.low => l10n.watchHeartLow,
              HealthFlag.normal => null,
            },
          ),
        );
      }
      if (watch.latestOxygen case final o?) {
        children.add(
          _WatchRow(
            icon: Icons.air_rounded,
            colour: AppTheme.tealDark,
            label: l10n.watchOxygen,
            value: l10n.watchPercent(o.value.round().toString()),
            detail: l10n.watchMeasuredAt(time(o.at)),
            warning: o.value < 94 ? l10n.watchOxygenLow : null,
          ),
        );
      }
      if (watch.lastNight.isNotEmpty) {
        String stage(HcSleepStage s) => switch (s) {
          HcSleepStage.deep => l10n.watchStageDeep,
          HcSleepStage.light => l10n.watchStageLight,
          HcSleepStage.rem => l10n.watchStageRem,
          HcSleepStage.awake => l10n.watchStageAwake,
        };
        children.add(
          _WatchRow(
            icon: Icons.bedtime_rounded,
            colour: _sleepColour,
            label: l10n.watchSleepStages,
            value: sleepLengthText(l10n, watch.lastNightAsleep),
            detail: [
              for (final s in HcSleepStage.values)
                if (watch.lastNight[s] case final d?)
                  '${stage(s)} ${sleepLengthText(l10n, d)}',
            ].join(' · '),
          ),
        );
      }
    }
    if (connected) {
      children.addAll([
        if (synced != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              watch?.source != null
                  ? l10n.watchFrom(watch!.source!, time(synced))
                  : l10n.watchUpdated(time(synced)),
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
            ),
          ),
        OutlinedButton.icon(
          onPressed: busy ? null : health.syncHealthConnect,
          icon: const Icon(Icons.sync_rounded),
          label: Text(l10n.watchSync),
        ),
        const SizedBox(height: 4),
        if (health.watchLinked)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.watchAlertsSwitch,
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.watchAlertsSwitchHint,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
            ),
            value: health.watchAlertsOn,
            onChanged: health.setWatchAlerts,
          ),
      ]);
    }
    return _TabCard(
      icon: Icons.sync_rounded,
      colour: _heartColour,
      title: l10n.hcTitle,
      children: children,
    );
  }
}

/// One measurement on the watch card: a large value with its details and,
/// when it is outside the usual range, a short piece of advice.
class _WatchRow extends StatelessWidget {
  const _WatchRow({
    required this.icon,
    required this.colour,
    required this.label,
    required this.value,
    required this.detail,
    this.warning,
  });

  final IconData icon;
  final Color colour;
  final String label;
  final String value;
  final String detail;
  final String? warning;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(icon, color: colour, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: const TextStyle(color: AppTheme.navy, fontSize: 15),
                  ),
                if (warning != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      warning!,
                      style: const TextStyle(
                        color: AppTheme.orangeDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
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

/// The food photo cross-check so far: how often Gemini agreed with the
/// food table, how many foods the table did not have, and how often the
/// user preferred Gemini's value.
class _FoodCheckStatsTile extends StatelessWidget {
  const _FoodCheckStatsTile({required this.stats});

  final FoodCheckStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = stats.agreementPercent;
    Widget line(IconData icon, Color colour, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colour),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppTheme.navy, fontSize: 15),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.tealSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_rounded, color: AppTheme.tealDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.foodStatsTitle,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (percent != null)
                Text(
                  '$percent%',
                  style: const TextStyle(
                    color: AppTheme.tealDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          if (percent != null)
            line(
              Icons.verified_rounded,
              AppTheme.safeGreen,
              l10n.foodStatsAgree(stats.matches, stats.compared, percent),
            ),
          if (stats.aiOnly > 0)
            line(
              Icons.auto_awesome_rounded,
              AppTheme.mutedText,
              l10n.foodStatsMissing(stats.aiOnly),
            ),
          if (stats.keptGemini > 0)
            line(
              Icons.touch_app_rounded,
              AppTheme.orangeDark,
              l10n.foodStatsKept(stats.keptGemini),
            ),
          const SizedBox(height: 6),
          Text(
            l10n.foodStatsHint,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// Sleep minutes as hours: "7" or "7.5".
String _hoursText(int minutes) =>
    minutes % 60 == 0 ? '${minutes ~/ 60}' : (minutes / 60).toStringAsFixed(1);

/// "Suggested goals for you": steps, sleep and food fitted to the person
/// (Gemini, or the app's own rule), each with the goal now. The user ticks
/// the ones they want and sets them; why these goals is under Learn more.
class _GoalsSuggestion extends StatefulWidget {
  const _GoalsSuggestion(this.goals);

  final SuggestedGoals goals;

  @override
  State<_GoalsSuggestion> createState() => _GoalsSuggestionState();
}

class _GoalsSuggestionState extends State<_GoalsSuggestion> {
  bool _steps = true;
  bool _sleep = true;
  bool _food = true;
  bool _saving = false;

  Future<void> _use(bool steps, bool sleep, bool food) async {
    final l10n = context.l10n;
    setState(() => _saving = true);
    final done = await context.read<HealthSuggestionViewModel>().useGoals(
      steps: steps,
      sleep: sleep,
      food: food,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (done) {
      Haptics.confirm();
      showAppSnackBar(context, l10n.healthGoalsSet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final daily = context.watch<DailyHealthViewModel>();
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final g = widget.goals;
    final stepsNew = g.steps != daily.stepGoal;
    final sleepNew = g.sleepMinutes != daily.sleepGoalMinutes;
    final foodNew = g.kcal != daily.kcalGoal;
    final anyNew = stepsNew || sleepNew || foodNew;
    final steps = _steps && stepsNew;
    final sleep = _sleep && sleepNew;
    final food = _food && foodNew;

    Widget row({
      required IconData icon,
      required Color colour,
      required String label,
      required String value,
      required String now,
      required bool isNew,
      required bool ticked,
      required ValueChanged<bool> onTick,
    }) {
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 15, color: AppTheme.mutedText),
          ),
          Text(
            value,
            style: TextStyle(
              color: colour,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (isNew)
            Text(
              l10n.healthGoalNow(now),
              style: const TextStyle(fontSize: 14, color: AppTheme.mutedText),
            ),
        ],
      );
      final leading = Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colour.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: colour, size: 24),
      );
      if (!isNew) {
        // Already the goal.
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(child: text),
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.safeGreen,
                size: 28,
              ),
              const SizedBox(width: 10),
            ],
          ),
        );
      }
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: ticked,
        onChanged: _saving ? null : (v) => onTick(v ?? false),
        secondary: leading,
        title: text,
      );
    }

    // A Material (not a coloured box), so the tick boxes' ripple shows.
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: Material(
        color: AppTheme.teal.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(color: AppTheme.teal.withValues(alpha: 0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.healthGoalsTitle,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              row(
                icon: Icons.directions_walk_rounded,
                colour: _stepsColour,
                label: l10n.healthGoalSteps,
                value: number.format(g.steps),
                now: number.format(daily.stepGoal),
                isNew: stepsNew,
                ticked: steps,
                onTick: (v) => setState(() => _steps = v),
              ),
              row(
                icon: Icons.bedtime_rounded,
                colour: _sleepColour,
                label: l10n.healthGoalSleep,
                value: '${_hoursText(g.sleepMinutes)} ${l10n.healthHoursShort}',
                now:
                    '${_hoursText(daily.sleepGoalMinutes)} '
                    '${l10n.healthHoursShort}',
                isNew: sleepNew,
                ticked: sleep,
                onTick: (v) => setState(() => _sleep = v),
              ),
              row(
                icon: Icons.restaurant_rounded,
                colour: _foodColour,
                label: l10n.healthGoalFood,
                value: '${number.format(g.kcal)} kcal',
                now: '${number.format(daily.kcalGoal)} kcal',
                isNew: foodNew,
                ticked: food,
                onTick: (v) => setState(() => _food = v),
              ),
              MoreInfo(
                details: g.reason.isEmpty ? l10n.healthGoalsWhyBasic : g.reason,
              ),
              if (anyNew)
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 6),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _saving || !(steps || sleep || food)
                        ? null
                        : () => _use(steps, sleep, food),
                    icon: const Icon(Icons.flag_rounded),
                    label: Text(l10n.healthGoalsUse),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    l10n.healthGoalsInUse,
                    style: const TextStyle(
                      color: AppTheme.safeGreen,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the tips and goals are based on: age and height from the Profile,
/// weight from the readings, and steps. Without the height (or age), a
/// prompt to add it on the Profile.
class _BasedOnRow extends StatelessWidget {
  const _BasedOnRow();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final age = context.watch<AuthenticationViewModel>().currentUser?.age ?? 0;
    final height = context.watch<UserProfileViewModel>().profile?.heightCm;
    final weight = context
        .watch<HealthViewModel>()
        .readings
        .where((r) => r.type == HealthType.weight)
        .firstOrNull;
    final complete = age > 0 && height != null;
    final parts = [
      if (age > 0) l10n.healthBasedAge(age),
      if (height != null) '$height cm',
      if (weight != null) '${weight.display} kg',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            complete ? Icons.person_rounded : Icons.person_add_alt_1_rounded,
            color: complete ? AppTheme.tealDark : AppTheme.orangeDark,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              complete
                  ? l10n.healthBasedOn(parts.join(', '))
                  : l10n.healthAboutPrompt,
              style: TextStyle(
                fontSize: complete ? 15 : 16,
                fontWeight: FontWeight.w600,
                color: complete ? AppTheme.mutedText : AppTheme.orangeDark,
              ),
            ),
          ),
          TextButton(
            onPressed: () => openHealthDetailsView(Navigator.of(context)),
            child: Text(
              complete ? l10n.healthAboutEdit : l10n.healthAboutAdd,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
