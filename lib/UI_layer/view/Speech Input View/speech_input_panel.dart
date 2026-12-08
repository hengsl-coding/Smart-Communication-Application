import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';

/// "Tap to speak" (Heng Siang Lun, UC-01, Figure 4.5.9 and Table 3.1):
/// a large microphone button, the recognised words, and the result or retry
/// message. [onRecognised] receives the final text.
class SpeechInputPanel extends StatelessWidget {
  const SpeechInputPanel({super.key, required this.onRecognised});

  final void Function(String text) onRecognised;

  static String? messageFor(AppLocalizations l10n, SpeechInputViewModel s) {
    if (s.recognised) return l10n.speechRecognised;
    return switch (s.failure) {
      SpeechFailure.permissionDenied => l10n.micPermissionDenied,
      SpeechFailure.unclear => l10n.speechUnclear,
      SpeechFailure.captureFailed => l10n.micCaptureFailed,
      SpeechFailure.unavailable => l10n.speechUnavailable,
      SpeechFailure.noSpeech => l10n.noSpeechDetected,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final speech = context.watch<SpeechInputViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final listening = speech.isListening;
    final message = messageFor(l10n, speech);
    final isError = speech.failure != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(80),
            backgroundColor: listening ? scheme.error : scheme.primary,
            textStyle: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: listening ? speech.stop : () => speech.start(onRecognised),
          icon: Icon(listening ? Icons.stop_circle : Icons.mic, size: 36),
          label: Text(listening ? l10n.listeningTapToStop : l10n.tapToSpeak),
        ),
        if (listening) ...[
          const SizedBox(height: 16),
          _ListeningRings(wordCount: speech.words.split(' ').length),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              speech.words.isEmpty ? l10n.listeningHint : '"${speech.words}"',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
        if (!listening && message != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isError ? Icons.error_outline : Icons.check_circle,
                  color: isError ? scheme.error : scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
          if (speech.failure == SpeechFailure.permissionDenied)
            TextButton.icon(
              onPressed: () => context
                  .read<UserProfileViewModel>()
                  .requestPermission(AppPermission.microphone),
              icon: const Icon(Icons.settings),
              label: Text(l10n.openSettingsButton),
            ),
        ],
      ],
    );
  }
}

/// Design's listening picture: teal rings around a microphone. The rings
/// grow a little as words arrive (feedback that the app hears the user)
/// instead of looping, which suits users sensitive to motion.
class _ListeningRings extends StatelessWidget {
  const _ListeningRings({required this.wordCount});

  final int wordCount;

  @override
  Widget build(BuildContext context) {
    final grow = (wordCount.clamp(0, 6)) * 4.0;
    Widget ring(double size, double alpha) => AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size + grow,
      height: size + grow,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.tealDark.withValues(alpha: alpha),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: 150,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ring(120, 0.10),
            ring(92, 0.18),
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.tealDark,
              ),
              child: const Icon(
                Icons.mic_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
