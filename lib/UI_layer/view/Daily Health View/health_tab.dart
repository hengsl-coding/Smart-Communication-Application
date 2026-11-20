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

/// The Health tab: steps, sleep, screen time, food and calories, and the
/// health
/// readings, for today and the last week. Daily totals reach caregivers
/// only when well-being sharing is on.
class HealthTab extends StatefulWidget {
  const HealthTab({super.key});

  @override
  State<HealthTab> createState() => _HealthTabState();
}

class _HealthTabState extends State<HealthTab> {
  final _stepsKey = GlobalKey();
  final _sleepKey = GlobalKey();
  final _foodKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: Motion.of(context, Motion.medium),
      curve: Motion.curve,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTabTitle)),
      // Every card is built (the tab is short), so the summary can scroll
      // to any of them.
      body: SingleChildScrollView(
        // Room below for the AI Assistant button.
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Today at a glance; each one jumps to its card.
            _TodaySummary(
              onSteps: () => _scrollTo(_stepsKey),
              onSleep: () => _scrollTo(_sleepKey),
              onFood: () => _scrollTo(_foodKey),
            ),
            const _ReportButton(),
            KeyedSubtree(key: _stepsKey, child: const _StepsCard()),
            KeyedSubtree(key: _sleepKey, child: const _SleepCard()),
            const _ScreenTimeCard(),
            KeyedSubtree(key: _foodKey, child: const _FoodCard()),
            SectionHeader(
              l10n.readingsSectionTitle,
              icon: Icons.monitor_heart_rounded,
            ),
            for (final type in HealthType.values) HealthReadingCard(type: type),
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
      ),
    );
  }
}

/// Steps, last night's sleep and calories today, side by side.
class _TodaySummary extends StatelessWidget {
  const _TodaySummary({
    required this.onSteps,
    required this.onSleep,
    required this.onFood,
  });

  final VoidCallback onSteps;
  final VoidCallback onSleep;
  final VoidCallback onFood;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<DailyHealthViewModel>();
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final sleep = health.lastSleep?.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // The three tiles as tall as the tallest.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _SummaryTile(
                icon: Icons.directions_walk_rounded,
                colour: AppTheme.teal,
                label: l10n.stepsTitle,
                value: number.format(health.stepsToday),
                onTap: onSteps,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                icon: Icons.bedtime_rounded,
                colour: AppTheme.navy,
                label: l10n.sleepTitle,
                value: sleep == null ? '–' : sleepLengthText(l10n, sleep),
                onTap: onSleep,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                icon: Icons.restaurant_rounded,
                colour: AppTheme.orange,
                label: l10n.summaryFood,
                value: '${number.format(health.kcalToday)} kcal',
                onTap: onFood,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.colour,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color colour;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label: $value',
    excludeSemantics: true,
    child: Material(
      color: colour.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () {
          Haptics.select();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: colour, size: 28),
              const SizedBox(height: 4),
              // The newest value crossfades in.
              SmoothSwitch(
                child: FittedBox(
                  key: ValueKey(value),
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: AppTheme.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Opens the health report: all of this tab's data in charts, to share.
class _ReportButton extends StatelessWidget {
  const _ReportButton();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppTheme.navy,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openHealthReport(Navigator.of(context)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const IconBadge(
                icon: Icons.insights_rounded,
                color: AppTheme.teal,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.healthReportButton,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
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
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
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
