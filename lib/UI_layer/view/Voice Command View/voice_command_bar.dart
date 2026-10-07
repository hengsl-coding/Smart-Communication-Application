import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import 'voice_command_view.dart';

/// Persistent microphone button below every screen for a signed-in elderly
/// user (Chapter 3 §3.2.5). It opens the global voice assistant only when
/// tapped; nothing listens in the background.
///
/// It sits outside the Navigator (in `MaterialApp.builder`), so it opens
/// the assistant through [navigatorKey] and uses no tooltip.
class VoiceCommandBar extends StatelessWidget {
  const VoiceCommandBar({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthenticationViewModel>().currentUser;
    if (user == null || !user.isElderly) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    // The speaking bar below, when shown, keeps clear of the system
    // navigation area instead.
    final voice = context.watch<VoiceAssistanceViewModel>();
    final bannerShown = voice.isSpeaking || voice.showUnavailableNotice;

    final highContrast = context.watch<UserProfileViewModel>().highContrast;
    final radius = BorderRadius.circular(AppTheme.radiusLarge);

    // Its own semantics node: outside the Navigator there is no route to
    // contain it, so it would otherwise merge into the app's root node.
    return Semantics(
      container: true,
      button: true,
      child: ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          bottom: !bannerShown,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Material(
              color: Colors.transparent,
              elevation: 3,
              shadowColor: scheme.primary.withValues(alpha: 0.4),
              borderRadius: radius,
              child: Ink(
                decoration: BoxDecoration(
                  color: highContrast ? scheme.primary : null,
                  gradient: highContrast
                      ? null
                      : const LinearGradient(colors: AppTheme.brandGradient),
                  borderRadius: radius,
                ),
                child: InkWell(
                  borderRadius: radius,
                  onTap: () {
                    final navigator = navigatorKey.currentState;
                    if (navigator != null) openVoiceCommandView(navigator);
                  },
                  // Grows with large system text instead of clipping.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.mic_rounded,
                              color: scheme.onPrimary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              context.l10n.voiceCommandButton,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppTheme.displayFont,
                                color: scheme.onPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
