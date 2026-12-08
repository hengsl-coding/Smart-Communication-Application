import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'widgets/morning_briefing_card.dart';
import '../Check In View/check_request_card.dart';
import '../Check In View/check_in_card.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Caregiver Link View/friend_request_card.dart';
import '../Caregiver Link View/link_request_card.dart';
import '../Chatbot View/chatbot_view.dart';
import '../Contact Management View/contact_list_view.dart';
import '../Emergency View/emergency_view.dart';
import '../Emergency View/fall_detection_view.dart';
import '../Messaging View/conversation_view.dart';
import '../Safe Zone View/safe_zone_text.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Settings View/profile_view.dart';
import '../Daily Health View/health_tab.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Smart Reminder View/reminder_alert_view.dart';
import '../Smart Reminder View/reminder_list_view.dart';
import '../Smart Reminder View/reminder_text.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../Smart Reminder View/widgets/due_reminder_card.dart';
import '../Shared Widgets/haptics.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/empty_state.dart';
import 'widgets/sos_hold_button.dart';

/// Elderly home (design frame 05): bottom navigation with Chats, Contacts,
/// Reminders and Profile, a persistent "Tap to speak" pill and, on Chats,
/// the separate Well-being Chat button.
class ElderlyHomeView extends StatefulWidget {
  /// The floating AI Assistant button (its label hides while scrolled).
  static const assistantButtonKey = ValueKey('assistant-button');

  const ElderlyHomeView({super.key});

  /// Whether this screen is mounted; with nothing pushed on top, its own
  /// "Tap to speak" pill replaces the app-wide voice command bar.
  static final ValueNotifier<bool> isShown = ValueNotifier(false);

  @override
  State<ElderlyHomeView> createState() => _ElderlyHomeViewState();
}

class _ElderlyHomeViewState extends State<ElderlyHomeView> {
  late final ReminderViewModel _reminders;
  late final EmergencyViewModel _emergency;
  bool _isEmergencyViewOpen = false;
  int _tab = 0;

  /// Swipe left and right between Chats, Contacts, Health and Profile, as
  /// well as tapping the bar.
  final _pages = PageController();

  /// Tapping the bar slides to that tab (or jumps there when it is far,
  /// or when the phone asks for less motion).
  void _goTo(int index) {
    if (index == _tab) return;
    Haptics.select();
    final far = (index - _tab).abs() > 1;
    setState(() {
      _tab = index;
      _assistantExpanded = true;
    });
    if (far || MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(index, duration: Motion.medium, curve: Motion.curve);
    }
  }

  /// A swipe settled on another tab.
  void _onPageChanged(int index) {
    if (index == _tab) return;
    Haptics.select();
    setState(() {
      _tab = index;
      _assistantExpanded = true;
    });
  }

  /// The AI Assistant button shows its label at the top of a page and
  /// shrinks to its round icon once the page is scrolled, so it covers
  /// less of what is being read.
  bool _assistantExpanded = true;

  bool _onScroll(ScrollUpdateNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final expanded = n.metrics.pixels < 24;
    if (expanded != _assistantExpanded) {
      setState(() => _assistantExpanded = expanded);
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    // Told after the frame: this runs while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ElderlyHomeView.isShown.value = mounted,
    );
    // Open the reminder the user tapped in a notification.
    _reminders = context.read<ReminderViewModel>()
      ..addListener(_openPendingAlert);
    // A possible fall or an SOS opens the emergency view from any screen.
    _emergency = context.read<EmergencyViewModel>()
      ..addListener(_openEmergencyView);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openPendingAlert();
      _openEmergencyView();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ElderlyHomeView.isShown.value = false,
    );
    _reminders.removeListener(_openPendingAlert);
    _emergency.removeListener(_openEmergencyView);
    _pages.dispose();
    super.dispose();
  }

  void _openEmergencyView() {
    if (!mounted ||
        _isEmergencyViewOpen ||
        _emergency.phase == EmergencyPhase.idle) {
      return;
    }
    _isEmergencyViewOpen = true;
    openEmergencyView(context).whenComplete(() => _isEmergencyViewOpen = false);
  }

  void _openPendingAlert() {
    if (!mounted || _reminders.pendingAlert == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final slot = _reminders.takePendingAlert();
      if (slot != null && mounted) openReminderAlert(context, slot);
    });
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tabs = [
      _ChatsTab(onOpen: _open, onSos: _sos, onProfile: () => _goTo(3)),
      const ContactListView(),
      // Reminders open from the reminder bar on the home page.
      const HealthTab(),
      const ProfileView(),
    ];

    return Scaffold(
      // Navy behind the status bar, so scrolled content never slides
      // under the clock and icons.
      appBar: PreferredSize(
        preferredSize: Size.zero,
        child: AppBar(backgroundColor: AppTheme.navy),
      ),
      body: Stack(
        children: [
          NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: PageView(
              controller: _pages,
              onPageChanged: _onPageChanged,
              children: tabs,
            ),
          ),
          // The AI Assistant on every tab: one place to talk or ask for a
          // task.
          Positioned(
            right: 16,
            bottom: 12,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 32,
              ),
              child: _AssistantButton(
                key: ElderlyHomeView.assistantButtonKey,
                expanded: _assistantExpanded,
                onTap: () => openChatbotView(Navigator.of(context)),
              ),
            ),
          ),
        ],
      ),
      // The tab labels sit under their icons: they grow with the phone's
      // text size up to 130 %, so five still fit side by side.
      // Built where the bar is (inside the Scaffold), so it keeps the
      // Scaffold's padding: copying this screen's MediaQuery brought back
      // the status bar's top inset and made the bar much taller.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _goTo,
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible:
                    context.watch<MessagingViewModel>().unreadCount > 0,
                label: Text(
                  '${context.watch<MessagingViewModel>().unreadCount}',
                ),
                child: const Icon(Icons.forum_outlined),
              ),
              selectedIcon: const Icon(Icons.forum_rounded),
              label: l10n.navChats,
            ),
            NavigationDestination(
              icon: const Icon(Icons.contacts_outlined),
              selectedIcon: const Icon(Icons.contacts_rounded),
              label: l10n.tileContacts,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_outline_rounded),
              selectedIcon: const Icon(Icons.favorite_rounded),
              label: l10n.navHealth,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }

  void _sos() {
    // Reopens the view when an emergency is already active.
    _openEmergencyView();
    _emergency.triggerManualSos();
  }
}

/// Chats tab (design frame 05): navy header with the greeting, SOS and the
/// next reminder; Safe-Zone status; safety tools; the conversation list.
class _ChatsTab extends StatelessWidget {
  const _ChatsTab({
    required this.onOpen,
    required this.onSos,
    required this.onProfile,
  });

  final void Function(Widget screen) onOpen;
  final VoidCallback onSos;

  /// The own photo at the top opens the Profile tab.
  final VoidCallback onProfile;

  String _greeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    return hour < 12
        ? l10n.greetingMorning
        : hour < 18
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final name =
        context.watch<UserProfileViewModel>().preferredName ?? user?.name ?? '';
    final reminders = context.watch<ReminderViewModel>();
    final safeZone = context.watch<SafeZoneViewModel>();
    final emergency = context.watch<EmergencyViewModel>();
    final messaging = context.watch<MessagingViewModel>();
    final next = reminders.nextUpcoming;
    // The next appointment this week, when the bar above shows something
    // else (usually a daily routine task).
    final appointment = reminders
        .upcomingAppointments(days: 7)
        .where(
          (a) =>
              a.reminder.reminderId != next?.reminder.reminderId ||
              a.scheduledAt != next?.scheduledAt,
        )
        .firstOrNull;
    final due = reminders.dueNow;
    final zone = safeZone.zone;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Navy header.
        Container(
          color: AppTheme.navy,
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // Own photo (set in Profile): tapping it opens Profile.
                  if (user != null) ...[
                    Semantics(
                      button: true,
                      label: l10n.openMyProfile,
                      excludeSemantics: true,
                      child: Tooltip(
                        message: l10n.openMyProfile,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onProfile,
                          // A comfortable target around the 56 dp photo.
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: InitialAvatar(
                              name: name,
                              userId: user.userId,
                              color: AppTheme.tealDark,
                              radius: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    // "Good morning, Ah Kow" is read as one heading.
                    child: MergeSemantics(
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(l10n),
                              style: const TextStyle(
                                color: AppTheme.headerMuted,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              name,
                              style: const TextStyle(
                                fontFamily: AppTheme.displayFont,
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SosHoldButton(
                    label: l10n.sosLabel,
                    hint: l10n.sosHoldHint,
                    size: 88,
                    showHint: false,
                    onActivated: onSos,
                  ),
                ],
              ),
              // Always here: the way into the reminders (there is no
              // Reminders tab).
              const SizedBox(height: 12),
              _NextReminderBanner(
                slot: next,
                onTap: () => onOpen(const ReminderListView()),
              ),
              if (appointment != null) ...[
                const SizedBox(height: 8),
                _NextReminderBanner(
                  slot: appointment,
                  label: l10n.nextAppointmentTitle,
                  appointment: true,
                  onTap: () => onOpen(const ReminderListView()),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final slot in due) DueReminderCard(slot: slot),
              // Left the Safe Zone: "Going out?" to tell the family why.
              if (safeZone.showOutingCard) ...[
                const OutingCard(),
                const SizedBox(height: 12),
              ],
              // Caregivers waiting for approval to link (UC-04 A10).
              const LinkRequestsSection(),
              const FriendRequestsSection(),
              // A caregiver asks "Are you OK?".
              const CheckRequestCards(),
              // "I'm OK today" until checked in.
              const CheckInCard(),
              // In the morning: today's plan, read aloud on a tap.
              const MorningBriefingCard(),
              // Safety at a glance: Safe Zone, fall detection and scam
              // check side by side, each opening its own screen.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _QuickTile(
                        colors:
                            zone != null &&
                                (safeZone.status == SafeZoneStatus.leaving ||
                                    safeZone.status ==
                                        SafeZoneStatus.outsideAlerted)
                            ? AppTheme.scam
                            : AppTheme.safeZone,
                        icon: zone == null
                            ? Icons.share_location_rounded
                            : SafeZoneText.icon(
                                safeZone.status,
                                enabled: zone.monitoringEnabled,
                              ),
                        label: l10n.tileSafeZone,
                        status: zone == null
                            ? null
                            : SafeZoneText.status(
                                context,
                                zone,
                                safeZone.status,
                                placeName: safeZone.insidePlaceName,
                              ),
                        spoken: zone == null
                            ? l10n.homeSafeZoneNotSet
                            : '${l10n.tileSafeZone}: '
                                  '${SafeZoneText.status(context, zone, safeZone.status, placeName: safeZone.insidePlaceName)}',
                        onTap: () => onOpen(
                          SafeZoneView(elderlyUserId: user?.userId ?? ''),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickTile(
                        colors: AppTheme.fall,
                        icon: emergency.fallDetectionEnabled
                            ? Icons.personal_injury_rounded
                            : Icons.personal_injury_outlined,
                        label: l10n.tileFallDetection,
                        status: emergency.fallDetectionEnabled
                            ? l10n.statusOn
                            : l10n.statusOff,
                        onTap: () => onOpen(const FallDetectionView()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickTile(
                        colors: AppTheme.scam,
                        icon: Icons.gpp_maybe_rounded,
                        label: l10n.tileScamCheck,
                        onTap: () => openScamCheckView(Navigator.of(context)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                container: true,
                header: true,
                child: Text(l10n.navChats, style: textTheme.titleLarge),
              ),
              const SizedBox(height: 8),
              if (!messaging.isAvailable || messaging.conversations.isEmpty)
                messaging.isAvailable
                    ? EmptyState(
                        icon: Icons.forum_rounded,
                        title: l10n.emptyChatsTitle,
                        message: l10n.emptyChatsBody,
                      )
                    : EmptyState(
                        icon: Icons.cloud_off_rounded,
                        colour: AppTheme.mutedText,
                        title: l10n.emptyChatsTitle,
                        message: l10n.messagesNeedCloud,
                      )
              else
                for (final conversation in messaging.conversations)
                  _ChatTile(conversation),
            ],
          ),
        ),
      ],
    );
  }
}

/// Orange "Medicine in …" card of the header, and the way into the
/// reminders. With nothing coming up it says so and still opens them.
class _NextReminderBanner extends StatelessWidget {
  const _NextReminderBanner({
    required this.slot,
    required this.onTap,
    this.label,
    this.appointment = false,
  });

  final ReminderSlot? slot;
  final VoidCallback onTap;

  /// "Next appointment" instead of "Next reminder".
  final String? label;

  /// In the appointment blue (the calendar's colour) instead of orange.
  final bool appointment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slot = this.slot;
    // Its own TalkBack item, not merged into the header.
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: appointment ? const Color(0xFFE6EEFA) : AppTheme.orangeSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: appointment
                      ? ReminderText.color(ReminderCategory.appointment)
                      : AppTheme.orange,
                  width: 5,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                IconBadge(
                  icon: slot == null
                      ? Icons.medication_rounded
                      : ReminderText.icon(slot.reminder.category),
                  color: appointment
                      ? ReminderText.color(ReminderCategory.appointment)
                      : AppTheme.reminders.accent,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot?.reminder.title ?? l10n.tileReminders,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        slot == null
                            ? l10n.remindersBannerEmpty
                            : '${label ?? l10n.nextReminderTitle} · '
                                  '${ReminderText.when(context, slot.scheduledAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.reminders.onContainer,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.reminders.onContainer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.colors,
    required this.icon,
    required this.label,
    required this.onTap,
    this.status,
    this.spoken,
  });

  final FeatureColors colors;
  final IconData icon;
  final String label;
  final String? status;

  /// What TalkBack reads; the name and status by default.
  final String? spoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Its own TalkBack item, not merged with the heading below.
    return Semantics(
      container: true,
      button: true,
      label: spoken ?? [label, ?status].join(': '),
      // The inner InkWell is excluded with the text, so the tap action is
      // given here (TalkBack double-tap).
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.container,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: colors.accent, width: 1.2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: colors.accent, size: 28),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onContainer,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                if (status != null) ...[
                  const SizedBox(height: 2),
                  SmoothSwitch(
                    child: Text(
                      status!,
                      key: ValueKey(status),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One conversation in the familiar chat-list layout.
class _ChatTile extends StatelessWidget {
  const _ChatTile(this.conversation);

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = conversation.lastIncoming;
    final unread = conversation.unread;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => openConversationView(Navigator.of(context), conversation),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              InitialAvatar(
                name: conversation.otherName,
                userId: conversation.otherUserId,
                color: AppTheme.tealDark,
                radius: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.otherName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                        ),
                        if (last != null)
                          Text(
                            ReminderText.time(context, last.sentAt),
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppTheme.mutedText,
                            ),
                          ),
                      ],
                    ),
                    if (context.watch<CaregiverLinkViewModel>().accountMissing(
                      conversation.link.linkId,
                    ))
                      Text(
                        l10n.contactAccountMissing,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.orangeDark,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      Text(
                        conversation.link.relationshipType,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (last != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              last.preview(l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                color: AppTheme.mutedText,
                              ),
                            ),
                          ),
                          if (unread > 0)
                            Semantics(
                              label: l10n.unreadMessages(unread),
                              excludeSemantics: true,
                              child: CircleAvatar(
                                radius: 14,
                                backgroundColor: AppTheme.tealDark,
                                child: Text(
                                  '$unread',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Orange "AI Assistant" button: talk about feelings, or ask for a task
/// (it asks before doing anything).
class _AssistantButton extends StatelessWidget {
  const _AssistantButton({
    super.key,
    required this.onTap,
    this.expanded = true,
  });

  final VoidCallback onTap;

  /// With its label; otherwise just the round icon.
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A small teal pill in the app's chat colours, like a chat app's
    // floating button: it covers little of the screen.
    return Semantics(
      button: true,
      label: l10n.wellbeingChatLabel,
      hint: l10n.wellbeingChatSubtitle,
      child: Material(
        elevation: 4,
        shadowColor: AppTheme.tealDark.withValues(alpha: 0.5),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              // Dark enough for white text to stay readable (WCAG 4.5:1).
              colors: [AppTheme.tealDark, Color(0xFF065F55)],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: AnimatedPadding(
              duration: Motion.of(context, Motion.short),
              curve: Motion.curve,
              padding: EdgeInsets.fromLTRB(6, 6, expanded ? 16 : 6, 6),
              // Already the label and hint; the InkWell keeps its tap action.
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.assistant_rounded,
                        color: AppTheme.tealDark,
                        size: 24,
                      ),
                    ),
                    // Wraps at very large text sizes instead of overflowing;
                    // slides away when the page is scrolled.
                    Flexible(
                      child: AnimatedSize(
                        duration: Motion.of(context, Motion.short),
                        curve: Motion.curve,
                        alignment: Alignment.centerLeft,
                        child: !expanded
                            ? const SizedBox(height: 40)
                            : Padding(
                                padding: const EdgeInsets.only(left: 10),
                                child: Text(
                                  l10n.wellbeingChatLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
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
    );
  }
}
