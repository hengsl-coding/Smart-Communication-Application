import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../Shared Widgets/feature_widgets.dart';
import '../../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../../Data_layer/repository/Contact Repository/trusted_contact.dart';

class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.contact,
    required this.onCall,
    required this.onEdit,
    required this.onRemove,
    required this.onSetPrimary,
    required this.onReadName,
    this.link,
    this.onLinkCaregiver,
    this.onRevokeLink,
    this.onAlertPreferencesChanged,
  });

  final TrustedContact contact;
  final VoidCallback onCall;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onSetPrimary;
  final VoidCallback onReadName;

  /// The caregiver-account link for this contact, if any.
  final CaregiverLink? link;

  /// `null` when caregiver linking is unavailable (on-device mode).
  final VoidCallback? onLinkCaregiver;
  final VoidCallback? onRevokeLink;

  /// Changes which alerts an accepted caregiver receives (FR4.6).
  final void Function({bool? emergencyAlerts, bool? safeZoneAlerts})?
  onAlertPreferencesChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final link = this.link;
    final isLinked = link != null && (link.isAccepted || link.isPending);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InitialAvatar(
                  name: contact.name,
                  color: AppTheme.contacts.accent,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(contact.name, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${contact.relationshipLabel} • ${contact.phoneNumber}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (contact.isPrimary)
                  _Badge(l10n.primaryBadge, Icons.star, AppTheme.sosRed),
                if (contact.isEmergencyContact)
                  _Badge(
                    l10n.emergencyBadge,
                    Icons.emergency,
                    Colors.deepOrange.shade900,
                  ),
                // A phone-only contact can be called but gets no app alerts.
                if (link != null && link.isAccepted)
                  _Badge(
                    l10n.caregiverLinkedBadge,
                    Icons.notifications_active,
                    AppTheme.safeGreen,
                  )
                else if (link != null && link.isPending)
                  _Badge(
                    l10n.invitationPendingBadge,
                    Icons.hourglass_top,
                    Colors.blueGrey.shade700,
                  )
                else
                  _Badge(
                    l10n.phoneOnlyBadge,
                    Icons.phone,
                    Colors.blueGrey.shade700,
                  ),
              ],
            ),
            if (link != null &&
                link.isAccepted &&
                onAlertPreferencesChanged != null) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.emergencyAlertsSwitch),
                value: link.emergencyAlertEnabled,
                onChanged: (value) =>
                    onAlertPreferencesChanged!(emergencyAlerts: value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.safeZoneAlertsSwitch),
                value: link.safeZoneAlertEnabled,
                onChanged: (value) =>
                    onAlertPreferencesChanged!(safeZoneAlerts: value),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onCall,
              icon: const Icon(Icons.call),
              label: Text(l10n.callButton),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.safeGreen,
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onReadName,
                  icon: const Icon(Icons.volume_up),
                  label: Text(l10n.readNameButton),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                  label: Text(l10n.editButton),
                ),
                if (!contact.isPrimary)
                  OutlinedButton.icon(
                    onPressed: onSetPrimary,
                    icon: const Icon(Icons.star_outline),
                    label: Text(l10n.setPrimaryButton),
                  ),
                OutlinedButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.removeButton),
                ),
                if (onLinkCaregiver != null && !isLinked)
                  OutlinedButton.icon(
                    onPressed: onLinkCaregiver,
                    icon: const Icon(Icons.link),
                    label: Text(l10n.linkCaregiverButton),
                  ),
                if (onRevokeLink != null && isLinked)
                  OutlinedButton.icon(
                    onPressed: onRevokeLink,
                    icon: const Icon(Icons.link_off),
                    label: Text(l10n.revokeLinkButton),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 18, color: Colors.white),
    label: Text(
      label,
      style: const TextStyle(color: Colors.white, fontSize: 16),
    ),
    backgroundColor: color,
    side: BorderSide.none,
    visualDensity: VisualDensity.compact,
  );
}
