import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Home View/caregiver_alert_view.dart';
import '../Messaging View/conversation_view.dart';
import '../Safe Zone View/safe_zone_text.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Smart Reminder View/reminder_alert_view.dart';
import '../Smart Reminder View/reminder_list_view.dart';

/// One thing happening right now, shown in the [LiveIsland].
class LiveActivity {
  const LiveActivity({
    required this.icon,
    required this.color,
    required this.label,
    required this.title,
    this.trailing,
    this.detail,
    this.actionLabel,
    this.action,
  });

  final IconData icon;
  final Color color;

  /// Short text for the collapsed island.
  final String label;
  final String? trailing;

  /// Text for the expanded island.
  final String title;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? action;
}

/// "Dynamic Island" for Android phones: a black pill at the top centre, next
/// to the camera, that shows what is happening right now (listening,
/// speaking, a reminder that is due, a new message, a caregiver alert, the
/// Safe Zone) and opens into a card with details and an action when tapped.
///
/// Drawn by the app itself, so it works on every Android phone, whether the
/// camera is a punch-hole, a notch or none, and needs no extra permission. It hides
/// when nothing is happening and during an emergency, whose own screen
/// takes over.
class LiveIsland extends StatefulWidget {
  const LiveIsland({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  /// How long a new message is shown before the island shrinks back.
  static const messagePeek = Duration(seconds: 10);

  /// How long the expanded island stays open without a tap.
  static const autoCollapse = Duration(seconds: 6);

  @override
  State<LiveIsland> createState() => _LiveIslandState();
}

class _LiveIslandState extends State<LiveIsland> {
  bool _expanded = false;
  Timer? _collapseTimer;
  Timer? _peekTimer;
  int _lastAnnounced = 0;
  String? _baselineUser;
  Conversation? _peek;

  /// Refreshes a reminder countdown ("In 8 min") every 10 s while it is
  /// shown, so it reaches "Now" when the reminder goes off.
  Timer? _tick;

  void _keepTicking(bool countdownShown) {
    if (countdownShown && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted) setState(() {});
      });
    } else if (!countdownShown && _tick != null) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _collapseTimer?.cancel();
    _peekTimer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  NavigatorState? get _navigator => widget.navigatorKey.currentState;

  void _setExpanded(bool value) {
    if (_expanded == value) return;
    if (value) HapticFeedback.lightImpact();
    setState(() => _expanded = value);
    _collapseTimer?.cancel();
    if (value) {
      _collapseTimer = Timer(LiveIsland.autoCollapse, () {
        if (mounted) setState(() => _expanded = false);
      });
    }
  }

  /// Ends a message peek, but not while the user is reading it.
  void _endPeek() {
    if (!mounted) return;
    if (_expanded) {
      _peekTimer = Timer(const Duration(seconds: 2), _endPeek);
      return;
    }
    setState(() => _peek = null);
  }

  void _run(VoidCallback? action) {
    _setExpanded(false);
    action?.call();
  }

  /// A new message briefly takes over the island, as on a phone call.
  void _watchMessages(MessagingViewModel messaging, String userId) {
    // Only messages the messaging logic announces as new (never history,
    // e.g. messages that arrived while the app was closed).
    final count = messaging.announcedCount;
    if (_baselineUser != userId) {
      _baselineUser = userId;
      _lastAnnounced = count;
      _peek = null;
      return;
    }
    if (count > _lastAnnounced) {
      final linkId = messaging.lastAnnounced?.linkId;
      final conversation = messaging.conversations
          .where((c) => c.link.linkId == linkId)
          .firstOrNull;
      if (conversation != null) {
        _peek = conversation;
        _peekTimer?.cancel();
        _peekTimer = Timer(LiveIsland.messagePeek, _endPeek);
      }
    }
    _lastAnnounced = count;
  }

  List<LiveActivity> _activities(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    if (user == null) {
      // Signed out: nothing to show, and no countdown left ticking.
      _keepTicking(false);
      return const [];
    }
    final voice = context.watch<VoiceAssistanceViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final messaging = context.watch<MessagingViewModel>();
    _watchMessages(messaging, user.userId);
    var countdownShown = false;

    final activities = <LiveActivity>[
      if (speech.isListening)
        LiveActivity(
          icon: Icons.mic_rounded,
          color: AppTheme.teal,
          label: l10n.islandListening,
          title: l10n.islandListening,
          detail: speech.words.isEmpty ? l10n.listeningHint : speech.words,
          actionLabel: l10n.stopButton,
          action: speech.stop,
        ),
      if (voice.isSpeaking)
        LiveActivity(
          icon: Icons.graphic_eq_rounded,
          color: AppTheme.teal,
          label: l10n.speakingNow,
          title: l10n.speakingNow,
          detail: voice.currentText,
          actionLabel: l10n.stopButton,
          action: voice.stop,
        ),
      // Not while that conversation is already on screen.
      if (_peek case final peek? when peek.link.linkId != messaging.openLinkId)
        LiveActivity(
          icon: Icons.chat_bubble_rounded,
          color: const Color(0xFF6E8BFF),
          label: peek.otherName,
          trailing: l10n.islandNew,
          title: l10n.islandNewMessageFrom(peek.otherName),
          detail: peek.lastIncoming?.preview(l10n),
          actionLabel: l10n.islandOpen,
          action: () {
            final navigator = _navigator;
            if (navigator != null) openConversationView(navigator, peek);
          },
        ),
    ];

    if (user.isElderly) {
      final reminders = context.watch<ReminderViewModel>();
      final safeZone = context.watch<SafeZoneViewModel>();
      final emergency = context.watch<EmergencyViewModel>();
      final due = reminders.dueNow;
      final next = reminders.nextUpcoming;
      if (due.isNotEmpty) {
        final slot = due.first;
        activities.add(
          LiveActivity(
            icon: Icons.notifications_active_rounded,
            color: AppTheme.orange,
            label: slot.reminder.title,
            trailing: l10n.islandNow,
            title: slot.reminder.title,
            detail: slot.reminder.category.label(l10n),
            actionLabel: l10n.islandOpen,
            action: () => _navigator?.push(
              MaterialPageRoute<void>(
                builder: (_) => ReminderAlertView(
                  reminderId: slot.reminder.reminderId,
                  scheduledAt: slot.scheduledAt,
                ),
              ),
            ),
          ),
        );
      } else if (next != null) {
        final left = next.scheduledAt.difference(DateTime.now());
        // Rounded up, so the last minute reads "In 1 min", not "In 0 min".
        final minutes = (left.inSeconds / 60).ceil();
        if (!left.isNegative && minutes <= 15) {
          countdownShown = true;
          activities.add(
            LiveActivity(
              icon: Icons.alarm_rounded,
              color: AppTheme.orange,
              label: next.reminder.title,
              trailing: l10n.islandInMinutes(minutes),
              title: next.reminder.title,
              detail: l10n.islandInMinutes(minutes),
              actionLabel: l10n.islandOpen,
              action: () => _navigator?.push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReminderListView(),
                ),
              ),
            ),
          );
        }
      }
      final zone = safeZone.zone;
      if (zone != null && zone.monitoringEnabled) {
        final outside =
            safeZone.status == SafeZoneStatus.leaving ||
            safeZone.status == SafeZoneStatus.outsideAlerted;
        if (outside) {
          activities.add(
            LiveActivity(
              icon: Icons.wrong_location_rounded,
              color: const Color(0xFFFF6B6B),
              // Until three readings confirm it, the exit is only possible.
              label: safeZone.status == SafeZoneStatus.leaving
                  ? l10n.islandLeaving(zone.name)
                  : l10n.islandOutside(zone.name),
              title: SafeZoneText.status(context, zone, safeZone.status),
              actionLabel: l10n.islandOpen,
              action: () => _openSafeZone(user.userId),
            ),
          );
        }
      }
      // Quiet background protection: icons only when nothing else is on.
      if (activities.isEmpty) {
        final protections = <String>[
          if (zone != null && zone.monitoringEnabled)
            SafeZoneText.status(context, zone, safeZone.status),
          if (emergency.fallDetectionEnabled) l10n.islandFallOn,
        ];
        if (protections.isNotEmpty) {
          activities.add(
            LiveActivity(
              icon: Icons.verified_user_rounded,
              color: const Color(0xFF4CD18A),
              label: l10n.islandProtected,
              title: l10n.islandProtectedTitle,
              detail: protections.join('\n'),
              actionLabel: zone != null ? l10n.islandOpen : null,
              action: zone != null ? () => _openSafeZone(user.userId) : null,
            ),
          );
        }
      }
    } else {
      final home = context.watch<CaregiverHomeViewModel>();
      final open = home.openAlerts;
      if (open.isNotEmpty) {
        activities.insert(
          0,
          LiveActivity(
            icon: Icons.notification_important_rounded,
            color: const Color(0xFFFF6B6B),
            label: l10n.islandOpenAlerts(open.length),
            title: CaregiverHomeViewModel.alertTitle(l10n, open.first),
            detail: l10n.islandOpenAlerts(open.length),
            actionLabel: l10n.islandOpen,
            action: () {
              final navigator = _navigator;
              if (navigator != null) {
                openCaregiverAlertView(navigator, open.first);
              }
            },
          ),
        );
      }
    }
    _keepTicking(countdownShown);
    return activities;
  }

  void _openSafeZone(String userId) => _navigator?.push(
    MaterialPageRoute<void>(
      builder: (_) => SafeZoneView(elderlyUserId: userId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final emergency = context.watch<EmergencyViewModel>();
    final activities = _activities(context);
    // The emergency screens take over the whole display.
    final hidden = activities.isEmpty || emergency.phase != EmergencyPhase.idle;
    if (hidden && _expanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _setExpanded(false));
    }

    final media = MediaQuery.of(context);
    final width = media.size.width;
    final statusBar = media.padding.top;
    final camera = frontCamera(media);
    // Like a phone's own island, the pill sits inside the status bar,
    // between the clock and the battery, wrapped around the front camera
    // (or at the top centre on a phone without a camera hole).
    // A punch hole is round, but many phones (e.g. vivo) report it as a
    // strip as tall as the status bar: its width is the hole's size, and
    // the hole is then in the middle of the status bar.
    final hole = camera == null ? 0.0 : math.min(camera.width, camera.height);
    final pillHeight = (camera == null ? statusBar - 8 : hole + 6)
        .clamp(22.0, math.max(22.0, statusBar - 4))
        .toDouble();
    final centreY = camera == null || camera.height > camera.width * 1.3
        ? statusBar / 2
        : camera.center.dy;
    final top = math.max(0.0, centreY - pillHeight / 2);
    // The camera sits in the gap between the two halves of the pill.
    final cameraGap = camera == null ? 0.0 : camera.width + 10;
    final pillWidth = math.max(
      (width - 24) * 0.44,
      cameraGap + 2 * pillHeight + 40,
    );
    // Moves the collapsed pill sideways onto a camera that is off centre.
    final shift = camera == null ? 0.0 : camera.center.dx - width / 2;
    final main = hidden ? null : activities.first;

    // Outside the Navigator, so it brings its own Material for text styles.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Tapping anywhere else closes the expanded island.
          if (_expanded && !hidden)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _setExpanded(false),
              ),
            ),
          Positioned(
            top: top,
            left: 0,
            right: 0,
            child: Transform.translate(
              offset: Offset(_expanded ? 0 : shift, 0),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: main == null
                      ? const SizedBox.shrink()
                      : MediaQuery(
                          // Fixed size like the system UI it imitates; the
                          // expanded card still grows with large text a little.
                          data: media.copyWith(
                            textScaler: _expanded
                                ? media.textScaler.clamp(maxScaleFactor: 1.4)
                                // Must fit the status bar, as system icons do.
                                : TextScaler.noScaling,
                          ),
                          child: _Island(
                            key: const ValueKey('island'),
                            activities: activities,
                            expanded: _expanded,
                            maxWidth: width - 24,
                            pillWidth: pillWidth,
                            cameraGap: cameraGap,
                            pillHeight: pillHeight,
                            // Keeps the open card's content below the clock.
                            statusBarGap: (media.padding.top - top).clamp(
                              0.0,
                              60.0,
                            ),
                            onTap: () => _setExpanded(!_expanded),
                            onAction: _run,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The front camera hole in the status bar, as Android reports it, or
/// `null` (no hole, a wide notch, or not reported).
@visibleForTesting
Rect? frontCamera(MediaQueryData media) => media.displayFeatures
    .where(
      (f) =>
          f.type == DisplayFeatureType.cutout &&
          f.bounds.top < media.padding.top &&
          f.bounds.width < media.size.width / 3,
    )
    .map((f) => f.bounds)
    .firstOrNull;

class _Island extends StatelessWidget {
  const _Island({
    super.key,
    required this.activities,
    required this.expanded,
    required this.maxWidth,
    required this.pillWidth,
    required this.cameraGap,
    required this.statusBarGap,
    required this.pillHeight,
    required this.onTap,
    required this.onAction,
  });

  final List<LiveActivity> activities;
  final bool expanded;
  final double maxWidth;
  final double statusBarGap;

  /// Width of the collapsed pill.
  final double pillWidth;

  /// Room left free in the middle of the pill for the front camera.
  final double cameraGap;

  /// Height of the collapsed pill (fits the status bar).
  final double pillHeight;
  final VoidCallback onTap;
  final void Function(VoidCallback? action) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final main = activities.first;
    final others = activities.skip(1).take(2).toList();

    return Semantics(
      container: true,
      liveRegion: true,
      button: true,
      expanded: expanded,
      label: [main.label, ?main.trailing].join(', '),
      hint: expanded ? null : l10n.islandExpandHint,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              constraints: BoxConstraints(
                // Collapsed, a fixed width centred on the camera, between the
                // clock and notification icons on the left and the status
                // icons on the right.
                minWidth: expanded ? 128 : pillWidth,
                maxWidth: expanded ? maxWidth : pillWidth,
                minHeight: expanded ? 36 : pillHeight,
                maxHeight: expanded ? double.infinity : pillHeight,
              ),
              padding: expanded
                  ? EdgeInsets.fromLTRB(18, 8 + statusBarGap, 18, 16)
                  : EdgeInsets.symmetric(horizontal: pillHeight * 0.3),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(
                  expanded ? 32 : pillHeight / 2,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 12),
                ],
              ),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: expanded
                    ? _Expanded(activities: activities, onAction: onAction)
                    : _Collapsed(
                        main: main,
                        others: others,
                        height: pillHeight,
                        cameraGap: cameraGap,
                      ),
              ),
            ),
          ),
          // Android keeps touches in the status bar for itself, so the
          // collapsed island also answers taps on a strip just below it (no
          // wider than the pill, so header buttons beside it still work).
          if (!expanded)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: SizedBox(width: pillWidth, height: 28),
            ),
        ],
      ),
    );
  }
}

class _Collapsed extends StatelessWidget {
  const _Collapsed({
    required this.main,
    required this.others,
    required this.height,
    required this.cameraGap,
  });

  final double height;
  final double cameraGap;

  final LiveActivity main;
  final List<LiveActivity> others;

  @override
  Widget build(BuildContext context) {
    final fontSize = (height * 0.6).clamp(13.0, 16.0);
    final dot = _Dot(icon: main.icon, color: main.color, size: height - 4);
    final label = Flexible(
      child: Text(
        main.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    // Kept whole ("Now", "In 5 min"); only the title shrinks. Scaled down
    // only if the pill is extremely narrow.
    final trailing = main.trailing == null
        ? null
        : Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                main.trailing!,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: main.color,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          );
    // Other ongoing activities as small icons, like the split island.
    final extras = [
      for (final other in others) ...[
        const SizedBox(width: 6),
        Icon(other.icon, color: other.color, size: height * 0.7),
      ],
    ];

    if (cameraGap == 0) {
      return ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            dot,
            const SizedBox(width: 8),
            label,
            if (trailing != null) ...[const SizedBox(width: 10), trailing],
            ...extras,
          ],
        ),
      );
    }

    // Split around the camera, like a phone's own island: the icon (and
    // the name) on the left, the time or the name on the right.
    final right = [?trailing, ...extras];
    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: right.isEmpty
                  ? [dot]
                  : [dot, const SizedBox(width: 6), label],
            ),
          ),
          SizedBox(width: cameraGap),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: right.isEmpty ? [label] : right,
            ),
          ),
        ],
      ),
    );
  }
}

class _Expanded extends StatelessWidget {
  const _Expanded({required this.activities, required this.onAction});

  final List<LiveActivity> activities;
  final void Function(VoidCallback? action) onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, activity) in activities.take(3).indexed) ...[
          if (index > 0) const Divider(color: Color(0x33FFFFFF), height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Dot(icon: activity.icon, color: activity.color, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (activity.detail case final detail?
                        when detail.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          detail,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD0D6E2),
                            fontSize: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (activity.actionLabel case final label?) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: activity.color,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(120, 48),
                ),
                onPressed: () => onAction(activity.action),
                child: Text(label),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.icon, required this.color, this.size = 26});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.6),
    );
  }
}
