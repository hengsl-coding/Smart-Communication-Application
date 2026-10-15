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
    final l10n = context.l10n;

    // The same "Tap to speak" pill as on the home screen, in a slim strip
    // below the screen, so the voice assistant looks alike everywhere.
    return Semantics(
      // Its own semantics node: outside the Navigator there is no route to
      // contain it, so it would otherwise merge into the app's root node.
      container: true,
      button: true,
      label: l10n.tapToSpeak,
      hint: l10n.voiceCommandButton,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: const Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: SafeArea(
          top: false,
          bottom: !bannerShown,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Center(
              child: Material(
                color: highContrast ? scheme.primary : AppTheme.navy,
                elevation: 3,
                shadowColor: AppTheme.navy.withValues(alpha: 0.35),
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () {
                    final navigator = navigatorKey.currentState;
                    if (navigator != null) openVoiceCommandView(navigator);
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppTheme.tealDark,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mic_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            l10n.tapToSpeak,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              color: Colors.white,
                              fontSize: 19,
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
    );
  }
}
