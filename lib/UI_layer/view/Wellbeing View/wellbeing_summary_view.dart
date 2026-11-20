import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'health_charts.dart';
import 'weekly_report.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Health View/health_view.dart';
import '../../../app_theme.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Chatbot Repository/chatbot_engine.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../Home View/caregiver_home_view.dart' show CallElderlyButton;
import '../Smart Reminder View/reminder_text.dart';

Future<void> openWellbeingSummaryView(
  NavigatorState navigator,
  CaregiverLink link,
) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => WellbeingSummaryView(link: link)),
);

/// "3 h", "5 min", "2 days" (or the Malay words).
String durationText(AppLocalizations l10n, Duration d) => d.inDays >= 1
    ? l10n.durationDays(d.inDays)
    : d.inHours >= 1
    ? l10n.durationHours(d.inHours)
    : l10n.durationMinutes(d.inMinutes.clamp(1, 59));

/// "Last used the app 3 h ago", or the warning after a long gap.
String activityText(
  AppLocalizations l10n,
  WellbeingSummary summary,
  DateTime now,
  String name,
) {
  final gap = summary.inactiveFor(now);
  if (gap == null) return l10n.lastActiveUnknown;
  if (summary.isInactive(now)) {
    return l10n.inactiveWarning(durationText(l10n, gap), name);
  }
  if (gap < const Duration(minutes: 2)) return l10n.lastActiveJustNow;
  return l10n.lastActiveAgo(durationText(l10n, gap));
}

String moodLabel(AppLocalizations l10n, ChatbotEmotion emotion) =>
    switch (emotion) {
      ChatbotEmotion.lonely => l10n.moodLonely,
      ChatbotEmotion.sad => l10n.moodSad,
      ChatbotEmotion.worried => l10n.moodWorried,
      ChatbotEmotion.scared => l10n.moodScared,
      ChatbotEmotion.confused => l10n.moodConfused,
      ChatbotEmotion.tired => l10n.moodTired,
      ChatbotEmotion.happy => l10n.moodHappy,
      ChatbotEmotion.distressed => l10n.moodDistressed,
      ChatbotEmotion.physicalEmergency => l10n.moodPhysicalEmergency,
      ChatbotEmotion.none => '',
    };

(IconData, Color) _moodLook(ChatbotEmotion emotion) => switch (emotion) {
  ChatbotEmotion.happy => (
    Icons.sentiment_very_satisfied_rounded,
    AppTheme.safeGreen,
  ),
  ChatbotEmotion.distressed ||
  ChatbotEmotion.physicalEmergency => (Icons.warning_rounded, AppTheme.sosRed),
  ChatbotEmotion.tired => (Icons.bedtime_rounded, AppTheme.mutedText),
  ChatbotEmotion.confused => (Icons.help_rounded, AppTheme.orangeDark),
  _ => (Icons.sentiment_dissatisfied_rounded, AppTheme.orangeDark),
};

/// A caregiver's view of what an elderly user shares: activity, mood this
/// week (no chat text), medicine and reminders, and safety alerts.
class WellbeingSummaryView extends StatelessWidget {
  const WellbeingSummaryView({super.key, required this.link});

  final CaregiverLink link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final current = home.linkById(link.linkId) ?? link;
    final summary = home.wellbeingOf(current);
    final now = DateTime.now();
    final name = current.elderlyName;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.wellbeingTitle(name))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!current.wellbeingSharingEnabled)
            _Note(l10n.wellbeingNotShared(name))
          else if (summary == null)
            _Note(l10n.wellbeingWaiting(name))
          else ...[
            _ActivitySection(link: current, summary: summary, now: now),
            const SizedBox(height: 16),
            _MoodSection(summary: summary, name: name),
            const SizedBox(height: 16),
            _RemindersSection(summary: summary),
            if (summary.healthReadings.isNotEmpty) ...[
              const SizedBox(height: 16),
              _HealthSection(summary: summary),
            ],
            const SizedBox(height: 16),
            _Section(
              icon: Icons.insights_rounded,
              title: l10n.healthReportTitle,
              children: [HealthReportBody(summary: summary, now: now)],
            ),
            const SizedBox(height: 16),
            _SafetySection(home: home, link: current, now: now),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.navy,
                minimumSize: const Size.fromHeight(60),
              ),
              onPressed: () async {
                final locale = Localizations.localeOf(context).languageCode;
                final shared = await home.shareReport(
                  title: l10n.reportTitle(name),
                  subtitle: l10n.reportPeriod(
                    DateFormat.yMMMd(locale)
                        .format(now.subtract(WellbeingSummary.window)),
                    DateFormat.yMMMd(locale).format(now),
                  ),
                  sections: weeklyReportSections(
                    l10n: l10n,
                    locale: locale,
                    link: current,
                    summary: summary,
                    alerts: home.weekAlertsOf(current, now),
                    now: now,
                  ),
                  footer: l10n.reportFooter(
                    DateFormat.yMMMd(locale).add_jm().format(now),
                  ),
                  chartsTitle: l10n.healthReportCharts,
                  charts: [
                    for (final chart in healthCharts(summary, now))
                      reportChartOf(l10n, locale, chart),
                  ],
                  fileName:
                      'PulseChat-${name.replaceAll(RegExp(r'[^A-Za-z0-9]'), '')}'
                      '-${DateFormat('yyyyMMdd').format(now)}.pdf',
                );
                if (!shared && context.mounted) {
                  showAppSnackBar(context, l10n.errorGeneric, isError: true);
                }
              },
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text(l10n.reportButton),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.wellbeingUpdated(
                ReminderText.when(context, summary.updatedAt),
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                Icon(icon, color: AppTheme.navy),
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
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppTheme.mutedText, fontSize: 18),
    ),
  );
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({
    required this.link,
    required this.summary,
    required this.now,
  });

  final CaregiverLink link;
  final WellbeingSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inactive = summary.isInactive(now);
    return _Section(
      icon: Icons.phone_android_rounded,
      title: l10n.wellbeingActivityTitle,
      children: [
        Row(
          children: [
            Icon(
              inactive ? Icons.error_rounded : Icons.check_circle_rounded,
              color: inactive ? AppTheme.sosRed : AppTheme.safeGreen,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                activityText(l10n, summary, now, link.elderlyName),
                style: TextStyle(
                  color: inactive ? AppTheme.sosRed : AppTheme.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (summary.checkInHour case final hour?) ...[
          const SizedBox(height: 10),
          _CheckInLine(summary: summary, hour: hour, now: now),
        ],
        if (inactive && link.elderlyPhone.isNotEmpty) ...[
          const SizedBox(height: 12),
          CallElderlyButton(link: link),
        ],
      ],
    );
  }
}

/// The daily check-in: "Checked in today at 9:12", or not yet (late once
/// the check-in time has passed).
class _CheckInLine extends StatelessWidget {
  const _CheckInLine({
    required this.summary,
    required this.hour,
    required this.now,
  });

  final WellbeingSummary summary;
  final int hour;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A check-in day starts at 5 a.m. (as on the elderly user's phone).
    var dayStart = DateTime(now.year, now.month, now.day, 5);
    if (now.isBefore(dayStart)) {
      dayStart = dayStart.subtract(const Duration(days: 1));
    }
    final last = summary.lastCheckInAt;
    final done = last != null && !last.isBefore(dayStart);
    final deadline = DateTime(
      dayStart.year,
      dayStart.month,
      dayStart.day,
      hour,
    );
    final late = !done && !now.isBefore(deadline);
    final time = '${hour.toString().padLeft(2, '0')}:00';
    final colour = done
        ? AppTheme.safeGreen
        : late
        ? AppTheme.sosRed
        : AppTheme.mutedText;
    return Row(
      children: [
        Icon(
          done ? Icons.waving_hand_rounded : Icons.schedule_rounded,
          color: colour,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            done
                ? l10n.checkInDoneAt(
                    DateFormat.jm(Localizations.localeOf(context).languageCode)
                        .format(last),
                  )
                : late
                ? l10n.checkInLate(time)
                : l10n.checkInNotYet(time),
            style: TextStyle(
              color: late ? AppTheme.sosRed : AppTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MoodSection extends StatelessWidget {
  const _MoodSection({required this.summary, required this.name});

  final WellbeingSummary summary;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final distressAt = summary.lastDistressAt;
    return _Section(
      icon: Icons.favorite_rounded,
      title: l10n.wellbeingMoodTitle,
      children: [
        if (distressAt != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.sosSurface,
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Text(
              l10n.distressWarning(ReminderText.when(context, distressAt)),
              style: const TextStyle(
                color: AppTheme.sosRed,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (summary.moods.isEmpty)
          Text(l10n.moodNone, style: const TextStyle(fontSize: 17))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (emotion, count) in summary.moodCounts)
                Chip(
                  avatar: Icon(
                    _moodLook(emotion).$1,
                    color: _moodLook(emotion).$2,
                  ),
                  label: Text(
                    '${moodLabel(l10n, emotion)} × $count',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 10),
        Text(
          l10n.moodPrivacyNote(name),
          style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
        ),
      ],
    );
  }
}

class _RemindersSection extends StatelessWidget {
  const _RemindersSection({required this.summary});

  final WellbeingSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final missed = summary.reminders
        .where((r) => r.outcome == ReminderOutcome.missed)
        .take(5);
    return _Section(
      icon: Icons.medication_rounded,
      title: l10n.wellbeingRemindersTitle,
      children: [
        if (summary.reminders.isEmpty)
          Text(l10n.remindersNone, style: const TextStyle(fontSize: 17))
        else ...[
          Row(
            children: [
              _Count(
                l10n.remindersDone,
                summary.countOf(ReminderOutcome.done),
                AppTheme.safeGreen,
              ),
              _Count(
                l10n.remindersMissed,
                summary.countOf(ReminderOutcome.missed),
                AppTheme.sosRed,
              ),
              _Count(
                l10n.remindersSnoozed,
                summary.countOf(ReminderOutcome.snoozed),
                AppTheme.orangeDark,
              ),
            ],
          ),
          for (final r in missed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.missedAt(
                  r.title,
                  ReminderText.when(context, r.scheduledAt),
                ),
                style: const TextStyle(color: AppTheme.sosRed, fontSize: 16),
              ),
            ),
        ],
      ],
    );
  }
}

class _SafetySection extends StatelessWidget {
  const _SafetySection({
    required this.home,
    required this.link,
    required this.now,
  });

  final CaregiverHomeViewModel home;
  final CaregiverLink link;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final week = home.weekAlertsOf(link, now);
    int count(SafetyEventType type) =>
        week.where((a) => a.eventType == type).length;
    return _Section(
      icon: Icons.shield_rounded,
      title: l10n.wellbeingSafetyTitle,
      children: [
        Row(
          children: [
            _Count(
              l10n.safetySos,
              count(SafetyEventType.manualEmergency),
              AppTheme.sosRed,
            ),
            _Count(
              l10n.safetyFalls,
              count(SafetyEventType.fallEmergency),
              AppTheme.sosRed,
            ),
            _Count(
              l10n.safetyZoneExits,
              count(SafetyEventType.safeZoneExit),
              AppTheme.orangeDark,
            ),
          ],
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.count, this.colour);

  final String label;
  final int count;
  final Color colour;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label: $count',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: count == 0 ? AppTheme.mutedText : colour,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
          ),
        ],
      ),
    ),
  );
}

/// The latest health reading of each kind from the last two weeks, with
/// its warning colour.
class _HealthSection extends StatelessWidget {
  const _HealthSection({required this.summary});

  final WellbeingSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    return _Section(
      icon: Icons.monitor_heart_rounded,
      title: l10n.healthTitle,
      children: [
        for (final type in HealthType.values)
          if (summary.healthReadings.where((r) => r.type == type).firstOrNull
              case final latest?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    healthIcon(type),
                    color: healthFlagLook(l10n, latest.flag).$1,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      [
                        '${healthTypeLabel(l10n, type)}: '
                            '${latest.display} ${healthUnit(type)}',
                        DateFormat.MMMd(locale)
                            .add_jm()
                            .format(latest.measuredAt),
                        ?healthFlagLook(l10n, latest.flag).$2,
                      ].join(' · '),
                      style: TextStyle(
                        color: latest.flag == HealthFlag.normal
                            ? AppTheme.navy
                            : healthFlagLook(l10n, latest.flag).$1,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
