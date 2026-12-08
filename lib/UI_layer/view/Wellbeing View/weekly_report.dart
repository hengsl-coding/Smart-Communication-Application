import 'package:intl/intl.dart';

import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import '../../../Data_layer/service/Report Service/report.dart';
import '../../../l10n/app_localizations.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../Health View/health_view.dart';
import 'health_charts.dart';
import 'wellbeing_summary_view.dart';

/// The weekly report's sections for [link]'s elderly user: reminders and
/// medicines, check-ins, mood, health readings, alerts and app use, from
/// the well-being summary they share and the caregiver's alerts.
List<ReportSection> weeklyReportSections({
  required AppLocalizations l10n,
  required String locale,
  required CaregiverLink link,
  required WellbeingSummary summary,
  required List<AlertDelivery> alerts,
  required DateTime now,
}) {
  final day = DateFormat.MMMd(locale);
  final dayTime = DateFormat.MMMd(locale).add_jm();
  final missed = [
    for (final r in summary.reminders)
      if (r.outcome == ReminderOutcome.missed) r,
  ];
  final latestHealth = [
    for (final type in HealthType.values)
      ?summary.healthReadings.where((r) => r.type == type).firstOrNull,
  ];
  final highlights = healthHighlightLines(
    l10n,
    HealthHighlights.of(summary, now),
  );
  return [
    if (highlights.isNotEmpty)
      (heading: l10n.healthReportHighlights, lines: highlights),
    (
      heading: l10n.reportReminders,
      lines: [
        l10n.reportReminderCounts(
          summary.countOf(ReminderOutcome.done),
          summary.countOf(ReminderOutcome.snoozed),
          summary.countOf(ReminderOutcome.missed),
        ),
        for (final r in missed.take(10))
          l10n.reportMissed(r.title, dayTime.format(r.scheduledAt)),
      ],
    ),
    (
      heading: l10n.checkInSettingsTitle,
      lines: [
        if (summary.checkInHour == null)
          l10n.reportCheckInOff
        else if (summary.lastCheckInAt case final last?)
          l10n.reportLastCheckIn(dayTime.format(last))
        else
          l10n.reportNoCheckIn,
        activityText(l10n, summary, now, link.elderlyName),
      ],
    ),
    (
      heading: l10n.reportMood,
      lines: summary.moodCounts.isEmpty
          ? [l10n.reportNoMood]
          : [
              for (final (emotion, count) in summary.moodCounts)
                '${moodLabel(l10n, emotion)} × $count',
            ],
    ),
    (
      heading: l10n.healthTitle,
      lines: latestHealth.isEmpty
          ? [l10n.healthNone]
          : [
              for (final r in latestHealth)
                [
                  '${healthTypeLabel(l10n, r.type)}: ${r.display} '
                      '${healthUnit(r.type)}',
                  day.format(r.measuredAt),
                  ?healthFlagLook(l10n, r.flag).$2,
                ].join(' · '),
            ],
    ),
    if (summary.watch case final watch?)
      (
        heading: l10n.watchTitle,
        lines: [
          if (watch.heartRate case final bpm?)
            [
              '${l10n.watchHeartRate}: ${l10n.watchBpm('$bpm')}',
              if (watch.heartRateAt case final at?) dayTime.format(at),
            ].join(' · '),
          if (watch.restingHeartRate case final r?)
            '${l10n.watchResting}: ${l10n.watchBpm('$r')}',
          if ((watch.lowestToday, watch.highestToday) case (
            final low?,
            final high?,
          ))
            l10n.watchRangeToday('$low', '$high'),
          if (watch.oxygen case final o?)
            '${l10n.watchOxygen}: ${l10n.watchPercent('$o')}',
          if (watch.sleepMinutes case final m?)
            '${l10n.watchSleepStages}: ${m ~/ 60} h ${m % 60} min',
          if (watch.source case final app?)
            l10n.watchFrom(app, dayTime.format(watch.syncedAt))
          else
            l10n.watchUpdated(dayTime.format(watch.syncedAt)),
        ],
      ),
    (
      heading: l10n.reportAlerts,
      lines: alerts.isEmpty
          ? [l10n.reportNoAlerts]
          : [
              for (final a in alerts.take(15))
                '${dayTime.format(a.triggeredAt)}: '
                    '${CaregiverHomeViewModel.alertTitle(l10n, a)}',
            ],
    ),
  ];
}
