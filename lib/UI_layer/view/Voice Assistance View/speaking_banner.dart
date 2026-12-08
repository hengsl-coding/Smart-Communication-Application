import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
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

    // Hidden while the keyboard is open (it would sit behind it).
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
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

    // One slim row, so it hides little of the screen: what is (or was)
    // said, then Replay, Stop and Close as large round buttons. No
    // tooltips: this panel is outside the Navigator's Overlay.
    final text = voice.panelText ?? '';
    return _Panel(
      color: AppTheme.navy,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppTheme.tealDark,
              shape: BoxShape.circle,
            ),
            child: Icon(
              voice.isSpeaking
                  ? Icons.graphic_eq_rounded
                  : Icons.volume_up_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voice.isSpeaking ? l10n.speakingNow : l10n.spokenLast,
                  style: const TextStyle(
                    color: AppTheme.headerMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (text.isNotEmpty)
                  Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          _RoundButton(
            icon: Icons.replay_rounded,
            label: l10n.replayButton,
            onPressed: voice.replay,
          ),
          // Kept (disabled) after speech ends, so nothing moves.
          _RoundButton(
            icon: Icons.stop_rounded,
            label: l10n.stopButton,
            filled: true,
            onPressed: voice.isSpeaking ? voice.stop : null,
          ),
          // Close: stops speaking and hides the panel.
          _RoundButton(
            icon: Icons.close_rounded,
            label: l10n.closeButton,
            onPressed: voice.closePanel,
          ),
        ],
      ),
    );
  }
}

/// A 48 dp round icon button on the navy panel.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => IconButton(
    color: Colors.white,
    disabledColor: Colors.white38,
    iconSize: 26,
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      backgroundColor: filled ? AppTheme.tealDark : AppTheme.navyLight,
      disabledBackgroundColor: AppTheme.navyLight,
    ),
    icon: Icon(icon, semanticLabel: label),
    onPressed: onPressed,
  );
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
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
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
