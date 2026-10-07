import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Speech rate, automatic reading and a voice test (FR5.8, FR5.13).
class VoiceSettingsSection extends StatelessWidget {
  const VoiceSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final voice = context.watch<VoiceAssistanceViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.voiceSettingsTitle,
          icon: Icons.record_voice_over_rounded,
        ),
        GroupCard(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.speechRateLabel, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<SpeechRate>(
              // The navy fill shows the choice; a tick would squeeze the words.
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: SpeechRate.slow,
                  label: Text(l10n.speechRateSlow),
                ),
                ButtonSegment(
                  value: SpeechRate.normal,
                  label: Text(l10n.speechRateNormal),
                ),
                ButtonSegment(
                  value: SpeechRate.fast,
                  label: Text(l10n.speechRateFast),
                ),
              ],
              selected: {voice.speechRate},
              onSelectionChanged: (selection) async {
                await voice.setSpeechRate(selection.first);
                if (!context.mounted) return;
                showAppSnackBar(context, l10n.speechRateUpdated);
                voice.speak(l10n.testVoicePhrase);
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoReadSwitch),
              subtitle: Text(l10n.autoReadHint),
              value: voice.automaticReadingEnabled,
              onChanged: voice.setAutomaticReading,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => voice.speak(l10n.testVoicePhrase),
              icon: const Icon(Icons.volume_up),
              label: Text(l10n.testVoiceButton),
            ),
          ],
        ),
      ],
    );
  }
}
