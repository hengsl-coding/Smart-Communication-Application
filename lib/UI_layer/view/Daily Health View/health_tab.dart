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
import '../Health View/health_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/dialog_controllers.dart';
import '../Shared Widgets/feature_widgets.dart';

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

/// The Health tab: steps, sleep, food and calories, and the health
/// readings, for today and the last week. Daily totals reach caregivers
/// only when well-being sharing is on.
class HealthTab extends StatelessWidget {
  const HealthTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTabTitle)),
      body: ListView(
        // Room below for the AI Assistant button.
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        children: [
          const _StepsCard(),
          const _SleepCard(),
          const _FoodCard(),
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
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: number.format(steps),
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
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: goal == 0 ? 0 : math.min(steps / goal, 1),
            minHeight: 12,
            color: reached ? AppTheme.safeGreen : AppTheme.teal,
            backgroundColor: AppTheme.border,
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
                        child: FractionallySizedBox(
                          heightFactor: top == 0
                              ? 0.02
                              : math.max(d.steps / top, 0.02),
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
