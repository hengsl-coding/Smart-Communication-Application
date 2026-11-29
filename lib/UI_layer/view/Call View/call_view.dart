import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Call ViewModel/call_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Opens the call screen over everything (see `main.dart`).
Future<void> openCallView(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const CallView(),
  ),
);

/// A voice or video call, laid out like familiar chat apps: the other
/// person's picture (or photo and name), how the call is going, and large
/// labelled buttons. It closes by itself when the call is over.
class CallView extends StatefulWidget {
  const CallView({super.key});

  /// Whether the call screen is open (so it is not opened twice).
  static bool isOpen = false;

  @override
  State<CallView> createState() => _CallViewState();
}

class _CallViewState extends State<CallView> {
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    CallView.isOpen = true;
  }

  @override
  void dispose() {
    CallView.isOpen = false;
    super.dispose();
  }

  /// Takes this screen away once the call is over, even if another screen
  /// (for example a fall alert) opened on top of it in the meantime.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null || !route.isActive) return;
      final navigator = Navigator.of(context);
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    });
  }

  Future<void> _accept() async {
    final l10n = context.l10n;
    final result = await context.read<CallViewModel>().accept();
    if (!mounted) return;
    switch (result) {
      case CallStartResult.permissionDenied:
        showAppSnackBar(context, l10n.callPermissionNeeded, isError: true);
      case CallStartResult.started:
      case CallStartResult.busy:
      case CallStartResult.unavailable:
      case CallStartResult.failed:
        break;
    }
  }

  static String _status(AppLocalizations l10n, CallViewModel call) =>
      switch (call.phase) {
        CallPhase.outgoing =>
          call.isRinging ? l10n.callRinging : l10n.callCalling,
        CallPhase.incoming =>
          call.isVideo ? l10n.callIncomingVideo : l10n.callIncomingVoice,
        CallPhase.connecting => l10n.callConnecting,
        CallPhase.connected => formatVoiceLength(call.talkTime),
        CallPhase.ended || CallPhase.idle => switch (call.endReason) {
          CallEndReason.declined => l10n.callDeclined,
          CallEndReason.noAnswer => l10n.callNoAnswer,
          CallEndReason.missed => l10n.callMissed,
          CallEndReason.failed => l10n.callConnectFailed,
          CallEndReason.ended || null => l10n.callEnded,
        },
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final call = context.watch<CallViewModel>();
    if (call.phase == CallPhase.idle) {
      _close();
      return const ColoredBox(color: _background);
    }
    final live =
        call.phase == CallPhase.outgoing ||
        call.phase == CallPhase.connecting ||
        call.phase == CallPhase.connected;
    final remote = call.remoteView;
    final local = call.localView;
    final showRemote =
        call.isVideo && call.phase == CallPhase.connected && remote != null;
    final showLocal = call.isVideo && live && call.isCameraOn && local != null;
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 8)];

    return PopScope(
      // The back button never drops a call by accident.
      canPop: false,
      child: Scaffold(
        backgroundColor: _background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (showRemote)
              RTCVideoView(
                remote!,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              )
            else
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0E4D4A), _background],
                  ),
                ),
              ),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  if (!showRemote) ...[
                    InitialAvatar(
                      name: call.otherName,
                      userId: call.otherUserId,
                      color: AppTheme.tealDark,
                      radius: 64,
                    ),
                    const SizedBox(height: 24),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      call.otherName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        shadows: shadow,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _status(l10n, call),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xDDFFFFFF),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                        shadows: shadow,
                      ),
                    ),
                  ),
                  // "Mei Ling turned on video" / "... switched to voice".
                  if (call.switchedByOther && live) ...[
                    const SizedBox(height: 8),
                    Text(
                      call.isVideo
                          ? l10n.callOtherTurnedOnVideo(call.otherName)
                          : l10n.callOtherSwitchedToVoice(call.otherName),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        shadows: shadow,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (call.phase == CallPhase.incoming)
                    _IncomingButtons(
                      video: call.isVideo,
                      onDecline: call.decline,
                      onAccept: _accept,
                    )
                  else if (live)
                    _CallButtons(call: call)
                  else if (call.offersPhoneCall)
                    // Not answered: the same person by phone.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (call.phoneCallFailed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                l10n.callPhoneFailed(call.fallbackPhone ?? ''),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (call.switchingToPhone)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                l10n.callSwitchingToPhone,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF2E7D32),
                              minimumSize: const Size.fromHeight(60),
                            ),
                            onPressed: call.callByPhone,
                            icon: const Icon(Icons.phone_rounded),
                            label: Text(
                              call.phoneCallFailed
                                  ? l10n.callPhoneTryAgain
                                  : l10n.callByPhoneInstead,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                            ),
                            onPressed: call.closeEnded,
                            child: Text(l10n.closeButton),
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(height: 120),
                  const SizedBox(height: 32),
                ],
              ),
            ),
            if (showLocal)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 16,
                right: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 110,
                    height: 160,
                    child: RTCVideoView(
                      local!,
                      mirror: call.isFrontCamera,
                      objectFit:
                          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const Color _background = Color(0xFF0B2B2E);
}

/// Decline (red) and answer (green), far apart so the wrong one is not
/// pressed by mistake.
class _IncomingButtons extends StatelessWidget {
  const _IncomingButtons({
    required this.video,
    required this.onDecline,
    required this.onAccept,
  });

  final bool video;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _RoundButton(
          icon: Icons.call_end_rounded,
          label: l10n.callDecline,
          background: AppTheme.sosRed,
          size: 84,
          onPressed: onDecline,
        ),
        _RoundButton(
          icon: video ? Icons.videocam_rounded : Icons.call_rounded,
          label: l10n.callAccept,
          background: AppTheme.safeGreen,
          size: 84,
          onPressed: onAccept,
        ),
      ],
    );
  }
}

/// During a call: microphone, voice ↔ video, speaker, camera (video
/// calls) and end.
class _CallButtons extends StatelessWidget {
  const _CallButtons({required this.call});

  final CallViewModel call;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const off = Color(0x33FFFFFF);
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 16,
          children: [
            _RoundButton(
              icon: call.isMicrophoneOn
                  ? Icons.mic_rounded
                  : Icons.mic_off_rounded,
              label: call.isMicrophoneOn ? l10n.callMute : l10n.callUnmute,
              background: call.isMicrophoneOn ? off : Colors.white,
              foreground: call.isMicrophoneOn ? Colors.white : AppTheme.navy,
              onPressed: call.toggleMicrophone,
            ),
            // Voice ↔ video, for both people (the caller also while it
            // rings).
            if (call.phase == CallPhase.connected ||
                call.phase == CallPhase.connecting ||
                call.isRinging)
              _RoundButton(
                icon: call.isVideo
                    ? Icons.call_rounded
                    : Icons.videocam_rounded,
                label: call.isVideo ? l10n.callToVoice : l10n.callToVideo,
                background: off,
                onPressed: call.canSwitchMode
                    ? () async {
                        final switched = await call.setVideo(!call.isVideo);
                        if (!switched && context.mounted) {
                          showAppSnackBar(
                            context,
                            call.switchFailed
                                ? l10n.callSwitchFailed
                                : l10n.callPermissionNeeded,
                            isError: true,
                          );
                        }
                      }
                    : null,
              ),
            _RoundButton(
              icon: Icons.volume_up_rounded,
              label: l10n.callSpeaker,
              background: call.isSpeakerOn ? Colors.white : off,
              foreground: call.isSpeakerOn ? AppTheme.navy : Colors.white,
              onPressed: call.toggleSpeaker,
            ),
            if (call.isVideo) ...[
              _RoundButton(
                icon: call.isCameraOn
                    ? Icons.videocam_rounded
                    : Icons.videocam_off_rounded,
                label: call.isCameraOn ? l10n.callCameraOff : l10n.callCameraOn,
                background: call.isCameraOn ? off : Colors.white,
                foreground: call.isCameraOn ? Colors.white : AppTheme.navy,
                onPressed: call.toggleCamera,
              ),
              _RoundButton(
                icon: Icons.cameraswitch_rounded,
                label: l10n.callSwitchCamera,
                background: off,
                onPressed: call.isCameraOn ? call.switchCamera : null,
              ),
            ],
          ],
        ),
        const SizedBox(height: 28),
        _RoundButton(
          icon: Icons.call_end_rounded,
          label: l10n.callEnd,
          background: AppTheme.sosRed,
          size: 80,
          onPressed: () {
            final call = context.read<CallViewModel>();
            call.hangUp().catchError((Object _) {
              if (context.mounted) {
                showAppSnackBar(context, l10n.callConnectFailed, isError: true);
              }
            });
          },
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.onPressed,
    this.foreground = Colors.white,
    this.size = 68,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filled(
            tooltip: label,
            iconSize: size * 0.45,
            style: IconButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              disabledBackgroundColor: const Color(0x1AFFFFFF),
              minimumSize: Size(size, size),
            ),
            onPressed: onPressed,
            icon: Icon(icon),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
