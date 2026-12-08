import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import '../../viewmodel/Health Report ViewModel/health_report_viewmodel.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../../viewmodel/Screen Time ViewModel/screen_time_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Wellbeing View/health_charts.dart';
import '../Shared Widgets/more_info.dart';

Future<void> openHealthReport(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const HealthReportView()),
);

/// The elderly user's health report: this week's highlights and a chart for
/// steps, sleep, screen time, food and each kind of reading, with a button
/// to share it all as a PDF.
class HealthReportView extends StatefulWidget {
  const HealthReportView({super.key});

  @override
  State<HealthReportView> createState() => _HealthReportViewState();
}

class _HealthReportViewState extends State<HealthReportView> {
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    // Screen time loads when the Health tab first shows; start it here too.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ScreenTimeViewModel>().start();
    });
  }

  Future<void> _share() async {
    final l10n = context.l10n;
    final report = context.read<HealthReportViewModel>();
    final stepGoal = context.read<DailyHealthViewModel>().stepGoal;
    final summary = report.summary();
    if (summary == null) return;
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final day = DateFormat.yMMMd(locale);
    final highlights = healthHighlightLines(
      l10n,
      HealthHighlights.of(summary, now),
    );
    setState(() => _sharing = true);
    final shared = await report.share(
      title: l10n.healthReportTitle,
      subtitle: l10n.reportPeriod(
        day.format(DateTime(now.year, now.month, now.day - 6)),
        day.format(now),
      ),
      sections: [
        if (highlights.isNotEmpty)
          (heading: l10n.healthReportHighlights, lines: highlights),
      ],
      chartsTitle: l10n.healthReportCharts,
      charts: [
        for (final chart in healthCharts(summary, now, stepGoal: stepGoal))
          reportChartOf(l10n, locale, chart),
      ],
      footer: l10n.reportFooter(day.add_jm().format(now)),
      fileName:
          'PulseChat-HealthReport-${DateFormat('yyyyMMdd').format(now)}.pdf',
    );
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!shared) showAppSnackBar(context, l10n.errorGeneric, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Rebuilt when any of the health data changes.
    final daily = context.watch<DailyHealthViewModel>();
    context
      ..watch<HealthViewModel>()
      ..watch<ScreenTimeViewModel>();
    final summary = context.read<HealthReportViewModel>().summary();
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthReportTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          MoreInfo(
            summary: l10n.healthReportShort,
            details: l10n.healthReportIntro,
            summaryStyle: const TextStyle(
              color: AppTheme.mutedText,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: summary == null
                  ? Text(
                      l10n.healthReportEmpty,
                      style: const TextStyle(fontSize: 17),
                    )
                  : HealthReportBody(
                      summary: summary,
                      now: now,
                      stepGoal: daily.stepGoal,
                    ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.navy,
              minimumSize: const Size.fromHeight(60),
            ),
            onPressed: summary == null || _sharing ? null : _share,
            icon: _sharing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_rounded),
            label: Text(l10n.healthReportShare),
          ),
        ],
      ),
    );
  }
}
