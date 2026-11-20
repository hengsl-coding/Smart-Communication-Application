import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/motion.dart';

/// Shown below every screen while the app is speaking, with Stop and Replay
/// (FR5.6, FR5.7), or when spoken output is unavailable (UC-05 E1). Styled
/// as the design's "Reading aloud" panel.
class SpeakingBanner extends StatelessWidget {
  const SpeakingBanner({super.key});

  @override
  Widget build(BuildContext context) => AnimatedSize(
    // Grows and shrinks smoothly instead of popping in and out.
    duration: Motion.of(context, Motion.short),
    curve: Motion.curve,
    alignment: Alignment.topCenter,
    child: _panel(context),
  );

  Widget _panel(BuildContext context) {
    final voice = context.watch<VoiceAssistanceViewModel>();
    final l10n = context.l10n;

    if (voice.showUnavailableNotice) {
      return _UnavailableCard(onClose: voice.dismissUnavailableNotice);
    }
    if (!voice.showPanel) return const SizedBox.shrink();
    // During the fall countdown the panel would push "I am OK" up while
    // speaking and let it jump back down when speech ends, under the
    // user's finger. The countdown screen shows the same words.
    if (context.select<EmergencyViewModel, bool>(
      (e) => e.phase == EmergencyPhase.confirmingFall,
    )) {
      return const SizedBox.shrink();
    }

    return _Panel(
      color: AppTheme.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppTheme.tealDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  voice.isSpeaking ? l10n.speakingNow : l10n.spokenLast,
                  style: const TextStyle(
                    color: AppTheme.headerMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              // Close: stops speaking and hides the panel. No tooltip: this
              // panel is outside the Navigator's Overlay.
              IconButton(
                color: Colors.white,
                iconSize: 26,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: AppTheme.navyLight,
                ),
                icon: Icon(
                  Icons.close_rounded,
                  semanticLabel: l10n.closeButton,
                ),
                onPressed: voice.closePanel,
              ),
            ],
          ),
          if (voice.panelText case final text? when text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: Colors.white, width: 2),
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: voice.replay,
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(l10n.replayButton),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.tealDark,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  // Kept (disabled) after speech ends, so nothing moves.
                  onPressed: voice.isSpeaking ? voice.stop : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: Text(l10n.stopButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Own semantics node (outside the Navigator, see VoiceCommandBar).
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        color: color,
        elevation: 8,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// "Voice is not available" (UC-05 E1): a small floating card in the app's
/// card style. Amber, not red: nothing is wrong with the user's safety, the
/// phone just cannot speak right now.
class _UnavailableCard extends StatelessWidget {
  const _UnavailableCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The page colour around the card (it sits below the screen).
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Semantics(
          container: true,
          liveRegion: true,
          label: l10n.voiceUnavailable,
          child: Material(
            color: Colors.white,
            elevation: 6,
            shadowColor: AppTheme.navy.withValues(alpha: 0.25),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              side: const BorderSide(color: AppTheme.border),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppTheme.orangeSurface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.volume_off_rounded,
                        color: AppTheme.orangeDark,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.voiceUnavailableTitle,
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              color: AppTheme.navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.voiceUnavailableBody,
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // No tooltip: this card is outside the Navigator's Overlay.
                  IconButton(
                    color: AppTheme.mutedText,
                    iconSize: 26,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      semanticLabel: l10n.closeButton,
                    ),
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
