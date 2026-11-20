import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'calibration_trials_view.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/more_info.dart';

/// Turns automatic possible-fall detection on or off (FR1.3) and shows live
/// motion levels, which support the threshold calibration trials of
/// Chapter 3 §3.1.1.
class FallDetectionView extends StatelessWidget {
  const FallDetectionView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final emergency = context.watch<EmergencyViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fallDetectionTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(
                l10n.fallDetectionSwitch,
                style: textTheme.titleMedium,
              ),
              value: emergency.fallDetectionEnabled,
              onChanged: emergency.setFallDetectionEnabled,
            ),
          ),
          if (emergency.sensorsUnavailable) ...[
            const SizedBox(height: 8),
            Text(
              l10n.motionSensorsUnavailable,
              style: textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FeatureBanner(
            colors: AppTheme.fall,
            icon: Icons.personal_injury_rounded,
            text: l10n.fallDetectionShort,
            trailing: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MoreInfo(
                    details: l10n.fallDetectionHint,
                    colour: AppTheme.fall.onContainer,
                  ),
                  Text(
                    l10n.fallDetectionDisclaimer,
                    style: TextStyle(
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                      color: AppTheme.fall.onContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(l10n.motionCheckTitle, icon: Icons.sensors_rounded),
          const SizedBox(height: 4),
          Text(l10n.motionCheckHint, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          if (emergency.isMonitoringFalls)
            _MotionLevelsCard(levels: emergency.motionLevels)
          else
            Text(l10n.turnOnToSeeLevels, style: textTheme.bodyLarge),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => openCalibrationTrials(context),
            icon: const Icon(Icons.science_outlined),
            label: Text(l10n.calibrationTitle),
          ),
        ],
      ),
    );
  }
}

class _MotionLevelsCard extends StatefulWidget {
  const _MotionLevelsCard({required this.levels});

  final Stream<MotionLevels> levels;

  @override
  State<_MotionLevelsCard> createState() => _MotionLevelsCardState();
}

class _MotionLevelsCardState extends State<_MotionLevelsCard> {
  double _peakAcceleration = 0;
  double _peakRotation = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<MotionLevels>(
          stream: widget.levels,
          builder: (context, snapshot) {
            final levels = snapshot.data;
            if (levels != null) {
              if (levels.acceleration > _peakAcceleration) {
                _peakAcceleration = levels.acceleration;
              }
              if (levels.rotation > _peakRotation) {
                _peakRotation = levels.rotation;
              }
            }
            String format(double? value) => (value ?? 0).toStringAsFixed(1);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.accelerationLevel(format(levels?.acceleration)),
                  style: textTheme.bodyLarge,
                ),
                Text(
                  l10n.rotationLevel(format(levels?.rotation)),
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.peakLevels(
                    format(_peakAcceleration),
                    format(_peakRotation),
                  ),
                  style: textTheme.bodyMedium,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _peakAcceleration = 0;
                      _peakRotation = 0;
                    }),
                    child: Text(l10n.resetPeaksButton),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
