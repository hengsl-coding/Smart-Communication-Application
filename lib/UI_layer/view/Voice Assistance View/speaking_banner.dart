import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

/// Shown below every screen while the app is speaking, with Stop and Replay
/// (FR5.6, FR5.7), or when spoken output is unavailable (UC-05 E1).
class SpeakingBanner extends StatelessWidget {
  const SpeakingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceAssistanceViewModel>();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    if (voice.showUnavailableNotice) {
      return _Bar(
        color: scheme.errorContainer,
        foreground: scheme.onErrorContainer,
        icon: Icons.volume_off,
        message: l10n.voiceUnavailable,
        actions: [
          // No tooltip: this bar is outside the Navigator's Overlay.
          IconButton(
            color: scheme.onErrorContainer,
            icon: Icon(Icons.close, semanticLabel: l10n.closeButton),
            onPressed: voice.dismissUnavailableNotice,
          ),
        ],
      );
    }
    if (!voice.isSpeaking) return const SizedBox.shrink();

    return _Bar(
      color: scheme.inverseSurface,
      foreground: scheme.onInverseSurface,
      icon: Icons.record_voice_over,
      message: '${l10n.speakingNow} ${voice.currentText ?? ''}',
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: scheme.onInverseSurface),
          onPressed: voice.replay,
          icon: const Icon(Icons.replay),
          label: Text(l10n.replayButton),
        ),
        FilledButton.icon(
          onPressed: voice.stop,
          icon: const Icon(Icons.stop),
          label: Text(l10n.stopButton),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.message,
    required this.actions,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    // Own semantics node (outside the Navigator, see VoiceCommandBar).
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        color: color,
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Icon(icon, color: foreground, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: foreground, fontSize: 18),
                  ),
                ),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
