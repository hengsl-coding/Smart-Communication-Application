import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Check In View/check_request_card.dart';
import '../../../app_theme.dart';
import '../Wellbeing View/wellbeing_summary_view.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/outing_text.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../Caregiver Link View/link_caregiver_view.dart';
import '../Messaging View/conversation_view.dart';
import 'caregiver_alert_view.dart';
import '../Messaging View/messages_view.dart';
import '../Settings View/profile_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Smart Reminder View/reminder_text.dart';
import '../Shared Widgets/empty_state.dart';

/// Caregiver / family-member home (design frame "Caregiver Home"): a navy
/// greeting header, link requests to elderly users (sent from here, waiting
/// for their approval), the people they look after and the safety alerts
/// to acknowledge (FR1.14, FR4.13). Needs cloud sync (Firebase).
class CaregiverHomeView extends StatelessWidget {
  const CaregiverHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final home = context.watch<CaregiverHomeViewModel>();
    final unread = context.watch<MessagingViewModel>().unreadCount;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l10n.greetingMorning
        : hour < 18
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            color: AppTheme.navy,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );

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
          // Header.
          Container(
            color: AppTheme.navy,
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // The label says how many messages are unread; the badge
                // itself is not read out.
                Semantics(
                  container: true,
                  button: true,
                  label: unread > 0
                      ? '${l10n.messagesTitle}: ${l10n.unreadMessages(unread)}'
                      : l10n.messagesTitle,
                  excludeSemantics: true,
                  child: IconButton(
                    iconSize: 30,
                    color: Colors.white,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(56, 56),
                      backgroundColor: AppTheme.navyLight,
                    ),
                    icon: Badge(
                      isLabelVisible: unread > 0,
                      label: Text('$unread'),
                      child: const Icon(Icons.forum_rounded),
                    ),
                    onPressed: () => openMessagesView(Navigator.of(context)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 30,
                  color: Colors.white,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(56, 56),
                    backgroundColor: AppTheme.navyLight,
                  ),
                  tooltip: l10n.navProfile,
                  icon: const Icon(Icons.account_circle_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProfileView(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                  if (home.pendingRequests.isNotEmpty) ...[
                    sectionTitle(l10n.pendingRequestsTitle),
                    for (final request in home.pendingRequests)
                      _PendingRequestCard(request),
                  ],
                  sectionTitle(l10n.linkedElderlyTitle),
                  if (home.linkedElderly.isEmpty)
                    EmptyState(
                      icon: Icons.person_add_alt_1_rounded,
                      title: l10n.emptyLinkedTitle,
                      message: l10n.emptyLinkedBody,
                    ),
                  for (final link in home.linkedElderly)
                    _LinkedElderlyCard(
                      link,
                      openAlerts: home.openAlerts
                          .where((a) => a.caregiverLinkId == link.linkId)
                          .length,
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: () => openLinkElderlyView(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(l10n.linkElderlyButton),
                  ),
                  sectionTitle(l10n.safetyAlertsTitle),
                  if (home.alerts.isEmpty)
                    EmptyState(
                      icon: Icons.verified_user_rounded,
                      colour: AppTheme.safeGreen,
                      title: l10n.noSafetyAlerts,
                      message: l10n.emptyAlertsBody,
                    ),
                  for (final alert in home.alerts) _AlertCard(alert),
                ],
              ],
            ),
          ),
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
class _LinkedElderlyCard extends StatelessWidget {
  const _LinkedElderlyCard(this.link, {required this.openAlerts});

  final CaregiverLink link;
  final int openAlerts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.read<CaregiverHomeViewModel>();
    final conversation = context
        .watch<MessagingViewModel>()
        .conversations
        .where((c) => c.link.linkId == link.linkId)
        .firstOrNull;
    final attention = openAlerts > 0;
    final statusColor = attention ? AppTheme.sosRed : AppTheme.safeGreen;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                          fontSize: 16,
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
                            color: statusColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              attention
                                  ? '${l10n.openAlertsLabel}: $openAlerts'
                                  : l10n.noOpenAlerts,
                              style: TextStyle(
                                color: statusColor,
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
              ],
            ),
            if (link.isBackup) ...[
              const SizedBox(height: 10),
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
            // "I'm out": what they said, and where they are.
            if (context.watch<CaregiverHomeViewModel>().outingOf(
                  link.elderlyUserId,
                )
                case final out?) ...[
              const SizedBox(height: 10),
              _OutingGlance(name: link.elderlyName, live: out),
            ],
            // What they share: activity at a glance, the rest one tap away.
            if (link.wellbeingSharingEnabled) ...[
              const SizedBox(height: 10),
              _WellbeingGlance(link: link),
            ],
            if (link.elderlyPhone.isNotEmpty) ...[
              const SizedBox(height: 12),
              CallElderlyButton(link: link),
            ],
            const SizedBox(height: 12),
            AskAreYouOkButton(link: link),
            if (conversation != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    openConversationView(Navigator.of(context), conversation),
                icon: const Icon(Icons.chat_rounded),
                label: Text(l10n.messagesTitle),
              ),
            ],
            const Divider(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.emergencyAlertsSwitch),
              value: link.emergencyAlertEnabled,
              onChanged: (value) =>
                  home.setAlertPreferences(link, emergencyAlerts: value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.safeZoneAlertsSwitch),
              value: link.safeZoneAlertEnabled,
              onChanged: (value) =>
                  home.setAlertPreferences(link, safeZoneAlerts: value),
            ),
          ],
        ),
      ),
    );
  }
}

/// Green "Call Ah Kow": opens the phone's dialler with the number the
/// elderly user shared when approving.
class CallElderlyButton extends StatelessWidget {
  const CallElderlyButton({super.key, required this.link, this.height = 56});

  final CaregiverLink link;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.safeGreen,
        minimumSize: Size.fromHeight(height),
      ),
      onPressed: () async {
        final opened = await context.read<CaregiverHomeViewModel>().callElderly(
          link,
        );
        if (!opened && context.mounted) {
          showAppSnackBar(context, l10n.callFailed, isError: true);
        }
      },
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
            l10n.caregiverOutDetail(
              until == null ? '-' : time.format(until),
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
