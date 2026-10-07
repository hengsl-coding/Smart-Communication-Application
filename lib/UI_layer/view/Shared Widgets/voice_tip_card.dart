import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Voice Command View/voice_command_view.dart';

/// "Try saying" card (design: indigo card with a navy microphone) that
/// teaches the voice command for the screen it is on. Tapping it runs the
/// phrase in the voice assistant, so it is also a shortcut.
class VoiceTipCard extends StatelessWidget {
  const VoiceTipCard({super.key, required this.phrase});

  final String phrase;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radius = BorderRadius.circular(AppTheme.radius);
    return Semantics(
      button: true,
      label: '${l10n.tryExamplesTitle}: "$phrase"',
      excludeSemantics: true,
      child: Material(
        color: AppTheme.indigoSurface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => openVoiceCommandView(Navigator.of(context), say: phrase),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppTheme.navy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tryExamplesTitle,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '"$phrase"',
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: AppTheme.tealDark,
                  size: 32,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
