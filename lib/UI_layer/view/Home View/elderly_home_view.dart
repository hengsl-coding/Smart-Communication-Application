import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Caregiver Link View/link_request_card.dart';
import '../Chatbot View/chatbot_view.dart';
import '../Contact Management View/contact_list_view.dart';
import '../Emergency View/emergency_view.dart';
import '../Emergency View/fall_detection_view.dart';
import '../Messaging View/conversation_view.dart';
import '../Safe Zone View/safe_zone_text.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Settings View/settings_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Smart Reminder View/reminder_alert_view.dart';
import '../Smart Reminder View/reminder_list_view.dart';
import '../Smart Reminder View/reminder_text.dart';
import '../Smart Reminder View/widgets/due_reminder_card.dart';
import '../Voice Command View/voice_command_view.dart';
import 'widgets/sos_hold_button.dart';

/// Elderly home (design frame 05): bottom navigation with Chats, Contacts,
/// Reminders and Profile, a persistent "Tap to speak" pill and, on Chats,
/// the separate Well-being Chat button.
class ElderlyHomeView extends StatefulWidget {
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
      _ChatsTab(onOpen: _open, onSos: _sos),
      const ContactListView(),
      const ReminderListView(),
      const SettingsView(),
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
          IndexedStack(index: _tab, children: tabs),
          // "Tap to speak" on every tab (the global bar is hidden here) and,
          // on Chats, the well-being chat kept apart from it. One row, so
          // they share the width instead of overlapping on narrow phones.
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  flex: 3,
                  child: _TapToSpeakPill(
                    onTap: () => openVoiceCommandView(Navigator.of(context)),
                  ),
                ),
                if (_tab == 0) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    flex: 2,
                    child: _WellbeingChatButton(
                      onTap: () => openChatbotView(Navigator.of(context)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          setState(() => _tab = index);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible:
                  context.watch<MessagingViewModel>().unreadCount > 0,
              label: Text('${context.watch<MessagingViewModel>().unreadCount}'),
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
            icon: const Icon(Icons.medication_outlined),
            selectedIcon: const Icon(Icons.medication_rounded),
            label: l10n.tileReminders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.navProfile,
          ),
        ],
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
  const _ChatsTab({required this.onOpen, required this.onSos});

  final void Function(Widget screen) onOpen;
  final VoidCallback onSos;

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
    final contacts = context.watch<ContactListViewModel>();
    final reminders = context.watch<ReminderViewModel>();
    final safeZone = context.watch<SafeZoneViewModel>();
    final emergency = context.watch<EmergencyViewModel>();
    final messaging = context.watch<MessagingViewModel>();
    final primary = contacts.primaryContact;
    final next = reminders.nextUpcoming;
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
                  // Own photo (set in Profile).
                  if (user != null) ...[
                    InitialAvatar(
                      name: name,
                      userId: user.userId,
                      color: AppTheme.tealDark,
                      radius: 28,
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
              if (next != null) ...[
                const SizedBox(height: 16),
                _NextReminderBanner(
                  slot: next,
                  onTap: () => onOpen(const ReminderListView()),
                ),
              ],
              if (primary != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.safeGreen,
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: () async {
                    final opened = await contacts.call(primary);
                    if (!opened && context.mounted) {
                      showAppSnackBar(context, l10n.dialFailed, isError: true);
                    }
                  },
                  icon: const Icon(Icons.call_rounded),
                  label: Text(l10n.callPrimaryButton(primary.name)),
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
              // Caregivers waiting for approval to link (UC-04 A10).
              const LinkRequestsSection(),
              // Safe-Zone status (design: "Safe-zone monitoring active").
              _StatusCard(
                colors:
                    zone != null &&
                        (safeZone.status == SafeZoneStatus.leaving ||
                            safeZone.status == SafeZoneStatus.outsideAlerted)
                    ? AppTheme.scam
                    : AppTheme.safeZone,
                icon: zone == null
                    ? Icons.share_location_rounded
                    : SafeZoneText.icon(
                        safeZone.status,
                        enabled: zone.monitoringEnabled,
                      ),
                text: zone == null
                    ? l10n.homeSafeZoneNotSet
                    : '${l10n.tileSafeZone}: '
                          '${SafeZoneText.status(context, zone, safeZone.status)}',
                onTap: () =>
                    onOpen(SafeZoneView(elderlyUserId: user?.userId ?? '')),
              ),
              const SizedBox(height: 10),
              // Safety tools the design has no tile for.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ToolCard(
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ToolCard(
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
                Card(
                  semanticContainer: true,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      messaging.isAvailable
                          ? l10n.messagesNoneElderly
                          : l10n.messagesNeedCloud,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ),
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

/// Orange "Medicine in …" card of the header.
class _NextReminderBanner extends StatelessWidget {
  const _NextReminderBanner({required this.slot, required this.onTap});

  final ReminderSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Its own TalkBack item, not merged into the header.
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: AppTheme.orangeSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppTheme.orange, width: 5),
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconBadge(
                  icon: ReminderText.icon(slot.reminder.category),
                  color: AppTheme.reminders.accent,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.nextReminderTitle.toUpperCase(),
                        style: TextStyle(
                          color: AppTheme.reminders.onContainer,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        slot.reminder.title,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        ReminderText.when(context, slot.scheduledAt),
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.colors,
    required this.icon,
    required this.text,
    required this.onTap,
  });

  final FeatureColors colors;
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Its own TalkBack item, not merged with the heading below.
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: colors.container,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: colors.accent, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(icon, color: colors.accent, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colors.onContainer,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.status,
  });

  final IconData icon;
  final String label;
  final String? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconBadge(icon: icon, color: AppTheme.navy, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    if (status != null)
                      Text(
                        status!,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.mutedText,
                        ),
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

/// Navy "Tap to speak" pill with a teal microphone (design frame 05).
class _TapToSpeakPill extends StatelessWidget {
  const _TapToSpeakPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: l10n.tapToSpeak,
      hint: l10n.tapToSpeakSubtitle,
      child: Material(
        color: AppTheme.navy,
        elevation: 4,
        shadowColor: AppTheme.navy.withValues(alpha: 0.4),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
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
                const SizedBox(width: 10),
                // Command mode (Module 2): the second line says it does tasks,
                // unlike the well-being chat beside it.
                // The texts are already the button label and hint; leaving
                // them out keeps the InkWell tap action on the button.
                Flexible(
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tapToSpeak,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.tapToSpeakSubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFCFE3EA),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Orange "Well-being Chat" button (design frame 05).
class _WellbeingChatButton extends StatelessWidget {
  const _WellbeingChatButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.wellbeingChatLabel,
      hint: context.l10n.wellbeingChatSubtitle,
      child: Material(
        color: AppTheme.orangeDark,
        elevation: 4,
        shadowColor: AppTheme.orange.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            // Already the label and hint; the InkWell keeps its tap action.
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  Text(
                    context.l10n.wellbeingChatLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  // Conversation mode (Module 3): talks, never does tasks.
                  Text(
                    context.l10n.wellbeingChatSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFFE6CC),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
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
