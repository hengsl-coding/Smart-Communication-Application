import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../Shared Widgets/feature_widgets.dart';
import '../../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../Shared Widgets/more_info.dart';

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
    this.onRevokeLink,
    this.onAlertPreferencesChanged,
  });

  final TrustedContact contact;
  final VoidCallback onCall;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onSetPrimary;
  final VoidCallback onReadName;

  /// The caregiver-account link for this contact, if any. Caregivers send
  /// link requests from their own app; approving one sets this.
  final CaregiverLink? link;
  final VoidCallback? onRevokeLink;

  /// Changes which alerts an accepted caregiver receives (FR4.6) and
  /// whether they see the well-being summary.
  final void Function({
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
    bool? wellbeingSharing,
    bool? backup,
  })?
  onAlertPreferencesChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final link = this.link;
    final isLinked = link != null && link.isAccepted;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Card(
      // The primary contact (called first in an emergency) stands out.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        side: contact.isPrimary
            ? const BorderSide(color: AppTheme.sosRed, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (contact.isPrimary)
                  _Badge(
                    l10n.primaryBadge,
                    Icons.star_rounded,
                    AppTheme.sosRed,
                  ),
                if (contact.isEmergencyContact)
                  _Badge(
                    l10n.emergencyBadge,
                    Icons.emergency_rounded,
                    const Color(0xFFB23A00),
                  ),
                // A phone-only contact can be called but gets no app alerts.
                if (link != null && link.isAccepted)
                  _Badge(
                    l10n.caregiverLinkedBadge,
                    Icons.notifications_active_rounded,
                    AppTheme.safeGreen,
                  )
                else
                  _Badge(
                    l10n.phoneOnlyBadge,
                    Icons.phone_rounded,
                    AppTheme.mutedText,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                InitialAvatar(
                  name: contact.name,
                  // A linked caregiver's own photo.
                  userId: link != null && link.isAccepted
                      ? link.caregiverUserId
                      : null,
                  color: AppTheme.navy,
                  radius: 30,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          color: AppTheme.navy,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        contact.relationshipLabel,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        contact.phoneNumber,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (link != null &&
                link.isAccepted &&
                onAlertPreferencesChanged != null) ...[
              const SizedBox(height: 4),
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.shareWellbeingSwitch(contact.name)),
                subtitle: MoreInfo(
                  summary: l10n.shareWellbeingShort,
                  details: l10n.shareWellbeingDetail,
                ),
                value: link.wellbeingSharingEnabled,
                onChanged: (value) =>
                    onAlertPreferencesChanged!(wellbeingSharing: value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.backupCaregiverSwitch),
                subtitle: Text(l10n.backupCaregiverDetail),
                value: link.isBackup,
                onChanged: (value) => onAlertPreferencesChanged!(backup: value),
              ),
            ],
            const SizedBox(height: 14),
            // The main actions, as in the design: Call and Edit (stacked
            // when the text is very large).
            Flex(
              direction: largeText ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: largeText
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                _MaybeExpanded(
                  expand: !largeText,
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: onCall,
                    icon: const Icon(Icons.call_rounded),
                    label: Text(l10n.callButton),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.safeGreen,
                      minimumSize: const Size.fromHeight(60),
                    ),
                  ),
                ),
                const SizedBox(width: 10, height: 10),
                _MaybeExpanded(
                  expand: !largeText,
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(l10n.editButton),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Less frequent actions, lighter so they do not compete.
            Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                _SmallAction(
                  icon: Icons.volume_up_rounded,
                  label: l10n.readNameButton,
                  onPressed: onReadName,
                ),
                if (!contact.isPrimary)
                  _SmallAction(
                    icon: Icons.star_outline_rounded,
                    label: l10n.setPrimaryButton,
                    onPressed: onSetPrimary,
                  ),
                if (onRevokeLink != null && isLinked)
                  _SmallAction(
                    icon: Icons.link_off_rounded,
                    label: l10n.revokeLinkButton,
                    onPressed: onRevokeLink!,
                  ),
                _SmallAction(
                  icon: Icons.delete_outline_rounded,
                  label: l10n.removeButton,
                  onPressed: onRemove,
                  color: AppTheme.sosRed,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = AppTheme.navy,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, color: color),
    label: Text(label, style: TextStyle(color: color, fontSize: 17)),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  );
}

/// Soft pill (design: tinted background, coloured text).
class _Badge extends StatelessWidget {
  const _Badge(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

/// [Expanded] in a row, as-is in a column.
class _MaybeExpanded extends StatelessWidget {
  const _MaybeExpanded({
    required this.expand,
    required this.flex,
    required this.child,
  });

  final bool expand;
  final int flex;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      expand ? Expanded(flex: flex, child: child) : child;
}
