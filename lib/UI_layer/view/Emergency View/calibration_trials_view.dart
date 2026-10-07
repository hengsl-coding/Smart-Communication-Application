import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app_dependencies.dart';
import '../../../app_theme.dart';
import '../../../Data_layer/repository/Emergency Repository/calibration_trial.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Emergency ViewModel/calibration_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';

Future<void> openCalibrationTrials(BuildContext context) {
  final dependencies = context.read<AppDependencies>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => dependencies.createCalibrationViewModel(),
        child: const CalibrationTrialsView(),
      ),
    ),
  );
}

/// Records the controlled fall-detection trials of Chapter 3 §3.1.1 and
/// shows the detection and false-alarm rates for each set. For development
/// testers only; elderly participants never perform simulated falls.
class CalibrationTrialsView extends StatelessWidget {
  const CalibrationTrialsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final vm = context.watch<CalibrationViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final last = vm.lastTrial;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.calibrationTitle),
        actions: [
          IconButton(
            tooltip: l10n.copyCsvButton,
            icon: const Icon(Icons.copy_all),
            onPressed: vm.trials.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: vm.toCsv()));
                    if (context.mounted) {
                      showAppSnackBar(context, l10n.csvCopied);
                    }
                  },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.calibrationIntro, style: textTheme.bodyMedium),
          const SizedBox(height: 16),
          SegmentedButton<TrialSet>(
            // The navy fill shows the choice; a tick would squeeze the words.
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: TrialSet.calibration,
                label: Text(l10n.trialSetCalibration),
              ),
              ButtonSegment(
                value: TrialSet.validation,
                label: Text(l10n.trialSetValidation),
              ),
            ],
            selected: {vm.set},
            onSelectionChanged: vm.isRecording
                ? null
                : (value) => vm.select(set: value.single),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<TrialActivity>(
            initialValue: vm.activity,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.trialActivityLabel,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final a in TrialActivity.values)
                DropdownMenuItem(value: a, child: Text(activityLabel(l10n, a))),
            ],
            onChanged: vm.isRecording ? null : (a) => vm.select(activity: a),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<PhonePlacement>(
            initialValue: vm.placement,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.trialPlacementLabel,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final p in PhonePlacement.values)
                DropdownMenuItem(
                  value: p,
                  child: Text(placementLabel(l10n, p)),
                ),
            ],
            onChanged: vm.isRecording ? null : (p) => vm.select(placement: p),
          ),
          const SizedBox(height: 16),
          if (!vm.isRecording && !vm.canRecord)
            Text(
              l10n.turnOnToSeeLevels,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
            ),
            onPressed: vm.canRecord ? vm.record : null,
            icon: Icon(
              vm.isRecording ? Icons.sensors : Icons.fiber_manual_record,
            ),
            label: Text(
              vm.isRecording
                  ? l10n.trialRecording(vm.secondsLeft)
                  : l10n.recordTrialButton(
                      CalibrationViewModel.recordingSeconds,
                    ),
            ),
          ),
          if (last != null) ...[
            const SizedBox(height: 12),
            Card(
              color: last.isCorrect
                  ? AppTheme.safeGreen.withValues(alpha: 0.12)
                  : Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(
                  last.isCorrect ? Icons.check_circle : Icons.cancel,
                  color: last.isCorrect
                      ? AppTheme.safeGreen
                      : Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  last.detected ? l10n.trialDetected : l10n.trialNotDetected,
                ),
                subtitle: Text(
                  l10n.trialPeaks(
                    last.peakAcceleration.toStringAsFixed(1),
                    last.peakRotation.toStringAsFixed(1),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          for (final set in TrialSet.values)
            _SummaryCard(set: set, summary: vm.summaryFor(set)),
          const SizedBox(height: 16),
          Text(l10n.trialHistoryTitle, style: textTheme.titleMedium),
          for (final (i, trial) in vm.trials.indexed.toList().reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                trial.isCorrect ? Icons.check : Icons.close,
                color: trial.isCorrect
                    ? AppTheme.safeGreen
                    : Theme.of(context).colorScheme.error,
              ),
              title: Text('${i + 1}. ${activityLabel(l10n, trial.activity)}'),
              subtitle: Text(
                '${trial.set == TrialSet.calibration ? l10n.trialSetCalibration : l10n.trialSetValidation}'
                ' • ${placementLabel(l10n, trial.placement)} • '
                '${l10n.trialPeaks(trial.peakAcceleration.toStringAsFixed(1), trial.peakRotation.toStringAsFixed(1))}',
              ),
              trailing: IconButton(
                tooltip: l10n.removeButton,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => vm.delete(trial),
              ),
            ),
        ],
      ),
    );
  }

  static String activityLabel(AppLocalizations l10n, TrialActivity a) =>
      switch (a) {
        TrialActivity.walking => l10n.activityWalking,
        TrialActivity.sittingDown => l10n.activitySittingDown,
        TrialActivity.standingUp => l10n.activityStandingUp,
        TrialActivity.lyingDown => l10n.activityLyingDown,
        TrialActivity.phoneMoved => l10n.activityPhoneMoved,
        TrialActivity.phonePutDown => l10n.activityPhonePutDown,
        TrialActivity.simulatedFallForward => l10n.activityFallForward,
        TrialActivity.simulatedFallBackward => l10n.activityFallBackward,
        TrialActivity.simulatedFallSideways => l10n.activityFallSideways,
      };

  static String placementLabel(AppLocalizations l10n, PhonePlacement p) =>
      switch (p) {
        PhonePlacement.trouserPocket => l10n.placementTrouserPocket,
        PhonePlacement.hand => l10n.placementHand,
        PhonePlacement.waistBag => l10n.placementWaistBag,
        PhonePlacement.shirtPocket => l10n.placementShirtPocket,
      };
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.set, required this.summary});

  final TrialSet set;
  final TrialSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String percent(double? rate) =>
        rate == null ? '–' : '${(rate * 100).toStringAsFixed(0)}%';
    Widget line(String text, bool ok) => Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 20,
          color: ok
              ? AppTheme.safeGreen
              : Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              set == TrialSet.calibration
                  ? l10n.trialSetCalibration
                  : l10n.trialSetValidation,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            line(
              l10n.summaryDetection(
                summary.fallsDetected,
                summary.falls,
                percent(summary.detectionRate),
              ),
              summary.meetsDetectionTarget,
            ),
            line(
              l10n.summaryFalseAlarms(
                summary.falseAlarms,
                summary.normal,
                percent(summary.falseAlarmRate),
              ),
              summary.meetsFalseAlarmLimit,
            ),
            line(
              l10n.summaryTrialCount(
                summary.falls,
                TrialSummary.minimumFalls,
                summary.normal,
                TrialSummary.minimumNormal,
              ),
              summary.hasEnoughTrials,
            ),
          ],
        ),
      ),
    );
  }
}
