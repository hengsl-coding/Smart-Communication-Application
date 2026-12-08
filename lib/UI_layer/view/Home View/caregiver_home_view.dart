import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Check In View/check_request_card.dart';
import '../Shared Widgets/app_theme.dart';
import '../Wellbeing View/wellbeing_summary_view.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Daily Health Repository/watch_data.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Call ViewModel/call_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/outing_text.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../Caregiver Link View/link_caregiver_view.dart';
import '../Messaging View/conversation_view.dart';
import 'caregiver_alert_view.dart';
import '../Messaging View/messages_view.dart';
import '../Chatbot View/caregiver_chat_view.dart';
import '../../viewmodel/Caregiver Chat ViewModel/caregiver_chat_viewmodel.dart';
import '../Settings View/profile_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Smart Reminder View/reminder_text.dart';
import '../Shared Widgets/empty_state.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/haptics.dart';

/// Caregiver / family-member home, laid out like the elderly user's: four
/// tabs to swipe or tap (Home, Chats, Alerts, Profile), each in the same
/// place as its counterpart on the elderly home.
/// - Home: a navy header with the caregiver's photo (opens Profile), a
///   greeting and how everyone is ("Everyone is OK" or "2 alerts need
///   you"); open alerts first; link requests waiting for approval; and the
///   people they look after, each a short card with Call, Chat and Details.
/// - Details (one page per person): "Are you OK?", the reports (well-being
///   summary), their alerts and which alerts the caregiver gets.
/// - Alerts: every safety alert to acknowledge (FR1.14, FR4.13).
/// Needs cloud sync (Firebase).
class CaregiverHomeView extends StatefulWidget {
  const CaregiverHomeView({super.key});

  @override
  State<CaregiverHomeView> createState() => _CaregiverHomeViewState();
}

class _CaregiverHomeViewState extends State<CaregiverHomeView> {
  int _tab = 0;
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Tapping the bar slides to that tab (or jumps there when it is far,
  /// or when the phone asks for less motion).
  void _goTo(int index) {
    if (index == _tab) return;
    Haptics.select();
    final far = (index - _tab).abs() > 1;
    setState(() => _tab = index);
    if (far || MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(index, duration: Motion.medium, curve: Motion.curve);
    }
  }

  void _onPageChanged(int index) {
    if (index == _tab) return;
    Haptics.select();
    setState(() {
      _tab = index;
      _assistantExpanded = true;
    });
  }

  /// The AI Assistant button shows its label at the top of a page and
  /// shrinks to its round icon once the page is scrolled, as on the
  /// elderly home.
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
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final unread = context.watch<MessagingViewModel>().unreadCount;
    final open = home.isAvailable ? home.openAlerts.length : 0;
    final chat = context.watch<CaregiverChatViewModel>();
    return Scaffold(
      body: Stack(
        children: [
          NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: PageView(
              controller: _pages,
              onPageChanged: _onPageChanged,
              children: [
                // Each place does the same job as on the elderly home: the main
                // page, then messages, the role's own tab (Alerts here, Health
                // there), and Profile last.
                _CareHomeTab(
                  onProfile: () => _goTo(3),
                  onAlerts: () => _goTo(2),
                ),
                const MessagesView(),
                const _AlertsTab(),
                const ProfileView(),
              ],
            ),
          ),
          // The AI Assistant (a plain chat) on every tab, where it is on
          // the elderly home.
          if (chat.isAvailable)
            Positioned(
              right: 16,
              bottom: 12,
              child: _CareAssistantButton(
                expanded: _assistantExpanded,
                onTap: () => openCaregiverChatView(Navigator.of(context)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _goTo,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: l10n.careNavHome,
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.forum_outlined),
              ),
              selectedIcon: const Icon(Icons.forum_rounded),
              label: l10n.navChats,
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: open > 0,
                label: Text('$open'),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: const Icon(Icons.notifications_rounded),
              label: l10n.careNavAlerts,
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
}

/// The teal "AI Assistant" pill, like the elderly home's.
class _CareAssistantButton extends StatelessWidget {
  const _CareAssistantButton({required this.onTap, this.expanded = true});

  final VoidCallback onTap;

  /// With its label; otherwise just the round icon.
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: l10n.wellbeingChatLabel,
      hint: l10n.careChatButtonHint,
      child: Material(
        elevation: 4,
        shadowColor: AppTheme.tealDark.withValues(alpha: 0.5),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.tealDark, Color(0xFF065F55)],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: AnimatedPadding(
                duration: Motion.of(context, Motion.short),
                curve: Motion.curve,
                padding: EdgeInsets.fromLTRB(6, 6, expanded ? 16 : 6, 6),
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
                    // Slides away while the page is scrolled.
                    AnimatedSize(
                      duration: Motion.of(context, Motion.short),
                      curve: Motion.curve,
                      alignment: Alignment.centerLeft,
                      child: !expanded
                          ? const SizedBox(height: 40)
                          : Padding(
                              padding: const EdgeInsets.only(left: 10),
                              child: Text(
                                l10n.wellbeingChatLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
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

/// The caregiver's main page.
class _CareHomeTab extends StatelessWidget {
  const _CareHomeTab({required this.onProfile, required this.onAlerts});

  final VoidCallback onProfile;
  final VoidCallback onAlerts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final home = context.watch<CaregiverHomeViewModel>();
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l10n.greetingMorning
        : hour < 18
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;
    final open = home.isAvailable ? home.openAlerts : const <AlertDelivery>[];

    return Scaffold(
      // Navy behind the status bar, so scrolled content never slides
      // under the clock and icons.
      appBar: PreferredSize(
        preferredSize: Size.zero,
        child: AppBar(backgroundColor: AppTheme.navy),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Navy header, as on the elderly home.
          Container(
            color: AppTheme.navy,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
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
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: InitialAvatar(
                                name: user.name,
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
                      // One heading: "Good morning, Mei Ling, Caregiver".
                      child: MergeSemantics(
                        child: Semantics(
                          container: true,
                          header: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                greeting,
                                style: const TextStyle(
                                  color: AppTheme.headerMuted,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                user?.name ?? '',
                                style: const TextStyle(
                                  fontFamily: AppTheme.displayFont,
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                l10n.caregiverHomeTitle,
                                style: const TextStyle(
                                  color: AppTheme.headerMuted,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (home.isAvailable) ...[
                  const SizedBox(height: 12),
                  _CareStatusBar(openAlerts: open.length, onTap: onAlerts),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!home.isAvailable)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _EmptyCard(l10n.caregiverNeedsCloud),
                  )
                else ...[
                  if (!home.pushRegistered)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        l10n.pushNotRegistered,
                        style: const TextStyle(
                          color: AppTheme.sosRed,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  // What needs the caregiver now comes first.
                  if (open.isNotEmpty) ...[
                    _careSection(
                      l10n.careNeedsAttention,
                      colour: AppTheme.sosRed,
                    ),
                    for (final alert in open) _AlertCard(alert),
                  ],
                  // Elderly users who invited this caregiver.
                  if (home.invitations.isNotEmpty) ...[
                    _careSection(l10n.invitationsTitle),
                    for (final invitation in home.invitations)
                      _InvitationCard(invitation),
                  ],
                  if (home.pendingRequests.isNotEmpty) ...[
                    _careSection(l10n.pendingRequestsTitle),
                    for (final request in home.pendingRequests)
                      _PendingRequestCard(request),
                  ],
                  _careSection(l10n.linkedElderlyTitle),
                  if (home.linkedElderly.isEmpty)
                    EmptyState(
                      icon: Icons.person_add_alt_1_rounded,
                      title: l10n.emptyLinkedTitle,
                      message: l10n.emptyLinkedBody,
                    ),
                  for (final link in home.linkedElderly)
                    _PersonCard(
                      link,
                      openAlerts: open
                          .where((a) => a.caregiverLinkId == link.linkId)
                          .length,
                    ),
                  // Someone deleted their account: they are gone from the
                  // list above, and this says why.
                  for (final gone in home.deletedAccounts)
                    _DeletedAccountNotice(gone),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: () => openLinkElderlyView(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(l10n.linkElderlyButton),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading on the caregiver's pages.
Widget _careSection(String text, {Color colour = AppTheme.navy}) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 10),
  child: Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontFamily: AppTheme.displayFont,
        color: colour,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
  ),
);

/// In the header, like the elderly home's reminder bar: green "Everyone is
/// OK" or red "2 alerts need you", which opens the Alerts tab.
class _CareStatusBar extends StatelessWidget {
  const _CareStatusBar({required this.openAlerts, required this.onTap});

  final int openAlerts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alert = openAlerts > 0;
    final colour = alert ? AppTheme.sosRed : AppTheme.safeGreen;
    final radius = BorderRadius.circular(AppTheme.radius);
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: alert ? const Color(0xFFFDECEC) : AppTheme.safeSurface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: colour, width: 5)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                IconBadge(
                  icon: alert
                      ? Icons.notification_important_rounded
                      : Icons.verified_user_rounded,
                  color: colour,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert
                            ? l10n.careAlertsNeedYou(openAlerts)
                            : l10n.careAllWell,
                        style: TextStyle(
                          color: alert ? AppTheme.sosRed : AppTheme.navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        alert ? l10n.careTapToSee : l10n.noOpenAlerts,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colour),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Every safety alert, newest first, to open and acknowledge.
class _AlertsTab extends StatelessWidget {
  const _AlertsTab();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.safetyAlertsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (!home.isAvailable)
            _EmptyCard(l10n.caregiverNeedsCloud)
          else if (home.alerts.isEmpty)
            EmptyState(
              icon: Icons.verified_user_rounded,
              colour: AppTheme.safeGreen,
              title: l10n.noSafetyAlerts,
              message: l10n.emptyAlertsBody,
            )
          else
            for (final alert in home.alerts) _AlertCard(alert),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: const TextStyle(fontSize: 17, color: AppTheme.mutedText),
        ),
      ),
    );
  }
}

/// Orange card (design "Pending Invitations"): a request the elderly user
/// has not approved yet.
/// "Soon wants you as their caregiver", with Accept and Decline.
class _InvitationCard extends StatefulWidget {
  const _InvitationCard(this.link);

  final CaregiverLink link;

  @override
  State<_InvitationCard> createState() => _InvitationCardState();
}

class _InvitationCardState extends State<_InvitationCard> {
  bool _busy = false;

  Future<void> _answer(bool accept) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    final done = await context.read<CaregiverHomeViewModel>().answerInvitation(
      widget.link,
      accept: accept,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!done) {
      showAppSnackBar(context, l10n.invitationFailed, isError: true);
    } else if (accept) {
      Haptics.confirm();
      showAppSnackBar(
        context,
        l10n.invitationAccepted(widget.link.elderlyName),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final link = widget.link;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.teal.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppTheme.teal, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialAvatar(
                name: link.elderlyName,
                userId: link.elderlyUserId,
                color: AppTheme.navy,
                radius: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.careInvitedYou(link.elderlyName),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.invitationDetail,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _busy ? null : () => _answer(false),
                  child: Text(l10n.invitationDecline),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _busy ? null : () => _answer(true),
                  child: Text(l10n.invitationAccept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PendingRequestCard extends StatelessWidget {
  const _PendingRequestCard(this.request);

  final CaregiverLink request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.orangeSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.orange, width: 1.5),
      ),
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.hourglass_top_rounded,
            color: Color(0xFFD86A00),
            size: 48,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              l10n.pendingRequestText(request.elderlyName),
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard(this.alert);

  final AlertDelivery alert;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.read<CaregiverHomeViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final isOpen = !alert.isAcknowledged && alert.eventResolvedAt == null;
    final acknowledgedAt = alert.acknowledgedAt;

    final (colors, icon) = switch (alert.eventType) {
      SafetyEventType.manualEmergency => (AppTheme.scam, Icons.sos_rounded),
      SafetyEventType.fallEmergency => (
        AppTheme.fall,
        Icons.personal_injury_rounded,
      ),
      SafetyEventType.safeZoneExit => (
        AppTheme.reminders,
        Icons.wrong_location_rounded,
      ),
      SafetyEventType.missedMedication => (
        AppTheme.reminders,
        Icons.medication_rounded,
      ),
      SafetyEventType.noCheckIn => (
        AppTheme.reminders,
        Icons.person_search_rounded,
      ),
      SafetyEventType.medicineRunningLow => (
        AppTheme.reminders,
        Icons.medication_liquid_rounded,
      ),
      SafetyEventType.lowBattery => (
        AppTheme.reminders,
        Icons.battery_alert_rounded,
      ),
      SafetyEventType.noMovement => (
        AppTheme.reminders,
        Icons.airline_seat_flat_rounded,
      ),
      // Red, like the other health emergencies.
      SafetyEventType.highHeartRate => (
        AppTheme.fall,
        Icons.monitor_heart_rounded,
      ),
      SafetyEventType.lowBloodOxygen => (AppTheme.fall, Icons.air_rounded),
    };

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: isOpen ? AppTheme.sosRed : Colors.transparent,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tap for the full alert page.
            InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              onTap: () => openCaregiverAlertView(Navigator.of(context), alert),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Icon(icon, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          CaregiverHomeViewModel.alertTitle(l10n, alert),
                          style: textTheme.titleMedium?.copyWith(
                            color: isOpen ? AppTheme.sosRed : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ReminderText.when(context, alert.triggeredAt),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.mutedText,
                    size: 30,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (alert.eventResolvedAt != null)
              Text(l10n.alertMarkedSafe, style: textTheme.bodyMedium),
            if (acknowledgedAt != null)
              Text(
                l10n.acknowledgedAtLabel(
                  ReminderText.time(context, acknowledgedAt),
                ),
                style: textTheme.bodyMedium,
              ),
            const SizedBox(height: 8),
            if (alert.hasLocation)
              OutlinedButton.icon(
                onPressed: () => _openMap(context, alert),
                icon: const Icon(Icons.map),
                label: Text(l10n.openLocationButton),
              )
            else
              Text(l10n.noLocationLabel, style: textTheme.bodyMedium),
            // Resolved alerts can still be acknowledged on the alert page.
            if (isOpen) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () async {
                  await home.acknowledge(alert);
                  if (context.mounted) {
                    showAppSnackBar(context, l10n.alertAcknowledgedSnack);
                  }
                },
                icon: const Icon(Icons.done_all),
                label: Text(l10n.acknowledgeButton),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Opens the location in the phone's maps app (no map API key needed).
  Future<void> _openMap(BuildContext context, AlertDelivery alert) async {
    final opened = await context.read<CaregiverHomeViewModel>().openLocation(
      alert,
    );
    if (!opened && context.mounted) {
      showAppSnackBar(context, context.l10n.errorGeneric, isError: true);
    }
  }
}

/// A person the caregiver looks after (design "Linked Elderly User"):
/// status, a Message button and the alert switches.
/// One person the caregiver looks after, kept short on the main page:
/// photo, name, how they are (alerts or OK), their "I'm out" note, when
/// they last used the app, and Call, Chat and Details. The rest (reports,
/// their alerts, which alerts are sent) is on the Details page.
class _PersonCard extends StatelessWidget {
  const _PersonCard(this.link, {required this.openAlerts});

  final CaregiverLink link;
  final int openAlerts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final conversation = context
        .watch<MessagingViewModel>()
        .conversations
        .where((c) => c.link.linkId == link.linkId)
        .firstOrNull;
    // The app's voice call, as from the chat (video can be turned on
    // during the call). Never the phone dialler.
    final calls = context.watch<CallViewModel?>();
    final canAppCall =
        calls != null &&
        calls.isAvailable &&
        conversation != null &&
        conversation.link.isAccepted;
    final attention = openAlerts > 0;
    final statusColour = attention ? AppTheme.sosRed : AppTheme.safeGreen;
    final summary = link.wellbeingSharingEnabled
        ? home.wellbeingOf(link)
        : null;
    final now = DateTime.now();
    final inactive = summary?.isInactive(now) ?? false;
    final radius = BorderRadius.circular(AppTheme.radiusLarge);

    void details() => openPersonDetails(context, link);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: attention ? AppTheme.sosRed : const Color(0xFFDCE3E1),
            width: attention ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: details,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    InitialAvatar(
                      name: link.elderlyName,
                      userId: link.elderlyUserId,
                      color: AppTheme.navy,
                      radius: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            link.elderlyName,
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              color: AppTheme.navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.linkedAsRelationship(link.relationshipType),
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                attention
                                    ? Icons.error_rounded
                                    : Icons.check_circle_rounded,
                                size: 18,
                                color: statusColour,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  attention
                                      ? '${l10n.openAlertsLabel}: $openAlerts'
                                      : l10n.noOpenAlerts,
                                  style: TextStyle(
                                    color: statusColour,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.mutedText,
                    ),
                  ],
                ),
                // "I'm out": what they said, and where they are.
                if (home.outingOf(link.elderlyUserId) case final out?) ...[
                  const SizedBox(height: 10),
                  _OutingGlance(name: link.elderlyName, live: out),
                ],
                // One line: when they last used the app (red after a gap).
                if (summary != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: inactive ? AppTheme.sosRed : AppTheme.mutedText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          activityText(l10n, summary, now, link.elderlyName),
                          style: TextStyle(
                            color: inactive
                                ? AppTheme.sosRed
                                : AppTheme.mutedText,
                            fontSize: 15,
                            fontWeight: inactive
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                // Quick actions, side by side.
                Row(
                  children: [
                    if (canAppCall) ...[
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.call_rounded,
                          label: l10n.careCall,
                          colour: AppTheme.safeGreen,
                          onTap: () => _appCall(context, calls, conversation),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (conversation != null) ...[
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.chat_rounded,
                          label: l10n.careChat,
                          colour: AppTheme.tealDark,
                          onTap: () => openConversationView(
                            Navigator.of(context),
                            conversation,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.insights_rounded,
                        label: l10n.careDetails,
                        colour: AppTheme.navy,
                        onTap: details,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rings [conversation]'s elderly person on the app's voice call (either
/// of them can turn video on during it).
Future<void> _appCall(
  BuildContext context,
  CallViewModel calls,
  Conversation conversation,
) async {
  final l10n = context.l10n;
  final result = await calls.startCall(conversation, video: false);
  if (!context.mounted) return;
  switch (result) {
    case CallStartResult.permissionDenied:
      showAppSnackBar(context, l10n.callPermissionNeeded, isError: true);
    case CallStartResult.busy:
      showAppSnackBar(context, l10n.callBusy, isError: true);
    case CallStartResult.unavailable:
    case CallStartResult.failed:
      showAppSnackBar(context, l10n.callConnectFailed, isError: true);
    case CallStartResult.started:
      break;
  }
}

/// Calls [link]'s person on the app's voice (or [video]) call; says so
/// when the app cannot call. Never the phone dialler.
Future<void> callElderlyFromApp(
  BuildContext context,
  CaregiverLink link, {
  bool video = false,
}) async {
  final calls = context.read<CallViewModel?>();
  final conversation = context
      .read<MessagingViewModel>()
      .conversations
      .where((c) => c.link.linkId == link.linkId)
      .firstOrNull;
  if (calls != null &&
      calls.isAvailable &&
      conversation != null &&
      conversation.link.isAccepted) {
    if (!video) return _appCall(context, calls, conversation);
    final result = await calls.startCall(conversation, video: true);
    if (!context.mounted || result == CallStartResult.started) return;
    showAppSnackBar(
      context,
      result == CallStartResult.permissionDenied
          ? context.l10n.callPermissionNeeded
          : context.l10n.callConnectFailed,
      isError: true,
    );
    return;
  }
  showAppSnackBar(context, context.l10n.callConnectFailed, isError: true);
}

/// "Soon deleted their PulseChat account and is no longer linked", with
/// OK to put it away.
class _DeletedAccountNotice extends StatelessWidget {
  const _DeletedAccountNotice(this.link);

  final CaregiverLink link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: AppTheme.orangeDark.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppTheme.orangeDark.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          InitialAvatar(
            name: link.elderlyName,
            userId: link.elderlyUserId,
            color: AppTheme.mutedText,
            radius: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.careAccountDeleted(link.elderlyName),
              style: const TextStyle(fontSize: 16, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: () =>
                context.read<CaregiverHomeViewModel>().dismissDeleted(link),
            child: Text(l10n.careDismiss, style: const TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

/// A square action on a person's card: an icon over a short word.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.colour,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      child: Material(
        color: colour.withValues(alpha: 0.1),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: colour, size: 26),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colour,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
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

/// Opens a person's Details page.
Future<void> openPersonDetails(BuildContext context, CaregiverLink link) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PersonDetailsView(linkId: link.linkId),
      ),
    );

/// Everything about one person, a tap from the main page: how they are,
/// Call / Chat / "Are you OK?", the reports (well-being summary), their
/// alerts, and which alerts the caregiver gets.
class _PersonDetailsView extends StatelessWidget {
  const _PersonDetailsView({required this.linkId});

  final String linkId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final link = home.linkedElderly
        .where((l) => l.linkId == linkId)
        .firstOrNull;
    if (link == null) {
      // No longer linked.
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.noOpenAlerts)),
      );
    }
    final conversation = context
        .watch<MessagingViewModel>()
        .conversations
        .where((c) => c.link.linkId == link.linkId)
        .firstOrNull;
    final alerts = home.alerts
        .where((a) => a.caregiverLinkId == link.linkId)
        .toList();
    final open = alerts
        .where((a) => !a.isAcknowledged && a.eventResolvedAt == null)
        .length;

    return Scaffold(
      appBar: AppBar(title: Text(link.elderlyName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              InitialAvatar(
                name: link.elderlyName,
                userId: link.elderlyUserId,
                color: AppTheme.navy,
                radius: 36,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.elderlyName,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: AppTheme.navy,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l10n.linkedAsRelationship(link.relationshipType),
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      open > 0
                          ? '${l10n.openAlertsLabel}: $open'
                          : l10n.noOpenAlerts,
                      style: TextStyle(
                        color: open > 0 ? AppTheme.sosRed : AppTheme.safeGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (link.isBackup) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.shield_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.backupCaregiverNote,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ],
          if (home.outingOf(link.elderlyUserId) case final out?) ...[
            const SizedBox(height: 12),
            _OutingGlance(name: link.elderlyName, live: out),
          ],
          const SizedBox(height: 16),
          if (link.elderlyPhone.isNotEmpty || conversation != null) ...[
            CallElderlyButton(link: link),
            const SizedBox(height: 10),
          ],
          if (conversation != null) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () =>
                  openConversationView(Navigator.of(context), conversation),
              icon: const Icon(Icons.chat_rounded),
              label: Text(l10n.messagesTitle),
            ),
            const SizedBox(height: 10),
          ],
          AskAreYouOkButton(link: link),
          // The reports.
          _careSection(l10n.careReportsTitle),
          if (link.wellbeingSharingEnabled)
            _WellbeingGlance(link: link)
          else
            Text(
              l10n.careNotSharing(link.elderlyName),
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 16),
            ),
          // Their alerts.
          _careSection(l10n.careAlertsFor(link.elderlyName)),
          if (alerts.isEmpty)
            Text(
              l10n.noSafetyAlerts,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 16),
            )
          else
            for (final alert in alerts.take(10)) _AlertCard(alert),
          // Which alerts are sent to this caregiver.
          _careSection(l10n.careAlertSettings),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(l10n.emergencyAlertsSwitch),
                  value: link.emergencyAlertEnabled,
                  onChanged: (value) =>
                      home.setAlertPreferences(link, emergencyAlerts: value),
                ),
                SwitchListTile(
                  title: Text(l10n.safeZoneAlertsSwitch),
                  value: link.safeZoneAlertEnabled,
                  onChanged: (value) =>
                      home.setAlertPreferences(link, safeZoneAlerts: value),
                ),
              ],
            ),
          ),
          // Stop looking after this person.
          const SizedBox(height: 28),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.sosRed,
              side: const BorderSide(color: AppTheme.sosRed, width: 1.5),
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: () => _removeElderly(context, home, link),
            icon: const Icon(Icons.person_remove_rounded),
            label: Text(l10n.careRemoveButton(link.elderlyName)),
          ),
        ],
      ),
    );
  }
}

/// Asks first, then removes [link]'s person and goes back to the main page.
Future<void> _removeElderly(
  BuildContext context,
  CaregiverHomeViewModel home,
  CaregiverLink link,
) async {
  final l10n = context.l10n;
  final name = link.elderlyName;
  final sure = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.careRemoveTitle(name)),
      content: Text(l10n.careRemoveBody(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.sosRed),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(l10n.careRemoveConfirm),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return;
  final navigator = Navigator.of(context);
  final removed = await home.removeElderly(link);
  if (!context.mounted) return;
  if (removed) {
    showAppSnackBar(context, l10n.careRemoved(name));
    navigator.pop();
  } else {
    showAppSnackBar(context, l10n.errorGeneric, isError: true);
  }
}

/// Green "Call Ah Kow": rings them on the app's voice call (video can be
/// turned on during it). Hidden when the app cannot call them; the phone
/// dialler is never used.
class CallElderlyButton extends StatelessWidget {
  const CallElderlyButton({super.key, required this.link, this.height = 56});

  final CaregiverLink link;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calls = context.watch<CallViewModel?>();
    final conversation = context
        .watch<MessagingViewModel>()
        .conversations
        .where((c) => c.link.linkId == link.linkId)
        .firstOrNull;
    final appCall =
        calls != null &&
        calls.isAvailable &&
        conversation != null &&
        conversation.link.isAccepted;
    if (!appCall) return const SizedBox.shrink();
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.safeGreen,
        minimumSize: Size.fromHeight(height),
      ),
      onPressed: () => _appCall(context, calls, conversation),
      icon: const Icon(Icons.call_rounded),
      label: Text(l10n.callPrimaryButton(link.elderlyName)),
    );
  }
}

/// One line on the linked-person card ("Last used the app 3 h ago", in red
/// after a long gap) and the button to the full well-being summary.
class _WellbeingGlance extends StatelessWidget {
  const _WellbeingGlance({required this.link});

  final CaregiverLink link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = context.watch<CaregiverHomeViewModel>().wellbeingOf(link);
    final now = DateTime.now();
    final inactive = summary?.isInactive(now) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary?.activityOn(now) case final today?
            when today.steps != null || today.sleepMinutes != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              [
                if (today.steps != null)
                  l10n.careStepsToday(
                    NumberFormat.decimalPattern(
                      Localizations.localeOf(context).languageCode,
                    ).format(today.steps),
                  ),
                if (today.sleepMinutes != null)
                  l10n.careSlept(
                    today.sleepMinutes! ~/ 60,
                    today.sleepMinutes! % 60,
                  ),
              ].join(' · '),
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (summary?.watch case SharedWatch(
          heartRate: final bpm?,
          :final heartRateAt,
          :final syncedAt,
        ))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFFD0384E),
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${l10n.watchHeartRate} ${l10n.watchBpm('$bpm')} · '
                    '${l10n.watchMeasuredAt(MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(heartRateAt ?? syncedAt)))}',
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (summary != null)
          Text(
            activityText(l10n, summary, now, link.elderlyName),
            style: TextStyle(
              color: inactive ? AppTheme.sosRed : AppTheme.mutedText,
              fontSize: 16,
              fontWeight: inactive ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: () =>
              openWellbeingSummaryView(Navigator.of(context), link),
          icon: const Icon(Icons.insights_rounded),
          label: Text(l10n.wellbeingButton),
        ),
      ],
    );
  }
}

/// "Ah Kow is out: Eating with friends" with until when, when it was
/// last updated, where they are, and a button to open the map.
class _OutingGlance extends StatelessWidget {
  const _OutingGlance({required this.name, required this.live});

  final String name;
  final LiveLocation live;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final time = DateFormat.jm(locale);
    final until = live.outingUntil;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.orangeSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.orange),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.directions_walk_rounded,
                color: AppTheme.orangeDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.caregiverOutNow(
                    name,
                    OutingText.label(l10n, live.outing!),
                  ),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            until == null
                ? l10n.caregiverOutUntilBack(time.format(live.updatedAt))
                : l10n.caregiverOutDetail(
                    time.format(until),
                    time.format(live.updatedAt),
                  ),
            style: const TextStyle(color: AppTheme.navy, fontSize: 15),
          ),
          if (live.placeName case final place? when place.isNotEmpty)
            Text(
              l10n.zoneAtPlace(place),
              style: const TextStyle(color: AppTheme.navy, fontSize: 15),
            ),
          SelectableText(
            '${live.latitude.toStringAsFixed(5)}, '
            '${live.longitude.toStringAsFixed(5)}',
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 14),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context
                .read<CaregiverHomeViewModel>()
                .openLiveLocation(live.elderlyUserId),
            icon: const Icon(Icons.map_rounded),
            label: Text(l10n.openLocationButton),
          ),
        ],
      ),
    );
  }
}
