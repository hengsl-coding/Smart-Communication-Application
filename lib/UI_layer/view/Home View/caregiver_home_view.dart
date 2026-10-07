import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Messaging View/messages_view.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../Settings View/settings_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Smart Reminder View/reminder_text.dart';

/// Caregiver / family-member home: invitations to accept or decline, the
/// people they look after, and safety alerts to acknowledge (FR1.14,
/// FR4.14). Needs cloud sync (Firebase).
class CaregiverHomeView extends StatelessWidget {
  const CaregiverHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final home = context.watch<CaregiverHomeViewModel>();
    final textTheme = Theme.of(context).textTheme;

    final scheme = Theme.of(context).colorScheme;
    final unread = context.watch<MessagingViewModel>().unreadCount;
    final today = DateFormat.MMMMEEEEd(
      Localizations.localeOf(context).languageCode,
    ).format(DateTime.now());
    final openAlerts = home.openAlerts.length;

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text, style: textTheme.titleLarge),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.caregiverHomeTitle} · $today',
                        style: textTheme.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.homeGreeting(user?.name ?? ''),
                          style: textTheme.headlineMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                // The label says how many messages are unread; the badge
                // itself is not read out.
                Semantics(
                  button: true,
                  label: unread > 0
                      ? '${l10n.messagesTitle}: ${l10n.unreadMessages(unread)}'
                      : l10n.messagesTitle,
                  excludeSemantics: true,
                  child: IconButton.filledTonal(
                    iconSize: 30,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(56, 56),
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
                IconButton.filledTonal(
                  iconSize: 30,
                  style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
                  tooltip: l10n.settingsTitle,
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsView(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!home.isAvailable)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.caregiverNeedsCloud),
                ),
              )
            else ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _StatCard(
                        colors: openAlerts > 0
                            ? AppTheme.scam
                            : AppTheme.safeZone,
                        icon: openAlerts > 0
                            ? Icons.notification_important_rounded
                            : Icons.verified_user_rounded,
                        value: '$openAlerts',
                        label: l10n.openAlertsLabel,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _StatCard(
                        colors: AppTheme.contacts,
                        icon: Icons.diversity_1_rounded,
                        value: '${home.linkedElderly.length}',
                        label: l10n.linkedElderlyTitle,
                      ),
                    ),
                  ],
                ),
              ),
              if (!home.pushRegistered)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    l10n.pushNotRegistered,
                    style: textTheme.bodyMedium?.copyWith(color: scheme.error),
                  ),
                ),
              if (home.invitations.isNotEmpty) ...[
                sectionTitle(l10n.invitationsTitle),
                for (final invitation in home.invitations)
                  _InvitationCard(invitation),
              ],
              sectionTitle(l10n.safetyAlertsTitle),
              if (home.alerts.isEmpty)
                Text(l10n.noSafetyAlerts, style: textTheme.bodyLarge),
              for (final alert in home.alerts) _AlertCard(alert),
              sectionTitle(l10n.linkedElderlyTitle),
              if (home.linkedElderly.isEmpty)
                Text(l10n.noLinkedElderly, style: textTheme.bodyLarge),
              for (final link in home.linkedElderly) _LinkedElderlyCard(link),
            ],
          ],
        ),
      ),
    );
  }
}

/// A number with a label, on a feature colour.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.colors,
    required this.icon,
    required this.value,
    required this.label,
  });

  final FeatureColors colors;
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.container,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.accent, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: colors.onContainer,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: colors.onContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard(this.invitation);

  final CaregiverLink invitation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.read<CaregiverHomeViewModel>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.invitationText(
                invitation.elderlyName,
                invitation.relationshipType,
              ),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => home.respond(invitation, accept: false),
                    child: Text(l10n.declineButton),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => home.respond(invitation, accept: true),
                    child: Text(l10n.acceptButton),
                  ),
                ),
              ],
            ),
          ],
        ),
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
            Row(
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
              ],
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
            if (!alert.isAcknowledged) ...[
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
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1'
      '&query=${alert.latitude},${alert.longitude}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showAppSnackBar(context, context.l10n.errorGeneric, isError: true);
    }
  }
}

class _LinkedElderlyCard extends StatelessWidget {
  const _LinkedElderlyCard(this.link);

  final CaregiverLink link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.read<CaregiverHomeViewModel>();
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.contacts.accent,
              child: Text(
                link.elderlyName.isEmpty
                    ? '?'
                    : link.elderlyName.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(link.elderlyName),
            subtitle: Text(l10n.linkedAsRelationship(link.relationshipType)),
          ),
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
    );
  }
}
