import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Messaging View/messages_view.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.caregiverHomeTitle),
        actions: [
          Builder(
            builder: (context) {
              final unread = context.watch<MessagingViewModel>().unreadCount;
              return IconButton(
                iconSize: 32,
                tooltip: unread > 0
                    ? '${l10n.messagesTitle}: ${l10n.unreadMessages(unread)}'
                    : l10n.messagesTitle,
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.forum),
                ),
                onPressed: () => openMessagesView(Navigator.of(context)),
              );
            },
          ),
          IconButton(
            iconSize: 32,
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsView()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.homeGreeting(user?.name ?? ''),
            style: textTheme.titleLarge,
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
            if (!home.pushRegistered)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  l10n.pushNotRegistered,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            if (home.invitations.isNotEmpty) ...[
              Text(l10n.invitationsTitle, style: textTheme.titleMedium),
              for (final invitation in home.invitations)
                _InvitationCard(invitation),
              const SizedBox(height: 16),
            ],
            Text(l10n.safetyAlertsTitle, style: textTheme.titleMedium),
            if (home.alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l10n.noSafetyAlerts, style: textTheme.bodyLarge),
              ),
            for (final alert in home.alerts) _AlertCard(alert),
            const SizedBox(height: 16),
            Text(l10n.linkedElderlyTitle, style: textTheme.titleMedium),
            if (home.linkedElderly.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l10n.noLinkedElderly, style: textTheme.bodyLarge),
              ),
            for (final link in home.linkedElderly) _LinkedElderlyCard(link),
          ],
        ],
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

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: isOpen ? AppTheme.sosRed : Colors.transparent,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              CaregiverHomeViewModel.alertTitle(l10n, alert),
              style: textTheme.titleMedium?.copyWith(
                color: isOpen ? AppTheme.sosRed : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ReminderText.when(context, alert.triggeredAt),
              style: textTheme.bodyMedium,
            ),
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
            leading: const Icon(Icons.elderly, size: 36),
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
