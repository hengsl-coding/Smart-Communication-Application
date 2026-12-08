import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import 'contact_detail_view.dart';

Future<void> openSharingSettings(BuildContext context, String linkId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SharingSettingsView(linkId: linkId),
      ),
    );

/// What one linked caregiver may see and which alerts they get, each
/// choice on its own card with when it happens and exactly what is sent,
/// so the elderly user can decide calmly. Changes are saved at once.
class SharingSettingsView extends StatelessWidget {
  const SharingSettingsView({super.key, required this.linkId});

  final String linkId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final links = context.watch<CaregiverLinkViewModel>();
    final link = links.links
        .where((l) => l.linkId == linkId && l.isAccepted)
        .firstOrNull;
    if (link == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.sharingPageTitle)),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.sharingLinkEnded,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    }
    final name = link.caregiverName;

    Future<void> set({
      bool? emergencyAlerts,
      bool? safeZoneAlerts,
      bool? wellbeingSharing,
      bool? backup,
    }) async {
      final error = await links.setAlertPreferences(
        link,
        emergencyAlerts: emergencyAlerts,
        safeZoneAlerts: safeZoneAlerts,
        wellbeingSharing: wellbeingSharing,
        backup: backup,
      );
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        error == null ? l10n.sharingSaved : l10n.linkErrorUnavailable,
        isError: error != null,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.sharingPageTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Row(
            children: [
              InitialAvatar(
                name: name,
                userId: link.caregiverUserId,
                color: AppTheme.tealDark,
                radius: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.sharingIntro(name),
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ChoiceCard(
            icon: Icons.sos_rounded,
            colour: AppTheme.sosRed,
            title: l10n.emergencyAlertsSwitch,
            value: link.emergencyAlertEnabled,
            onChanged: (v) => set(emergencyAlerts: v),
            when: l10n.sharingEmergencyWhen,
            sends: [
              l10n.sharingEmergencyItemAlert,
              l10n.sharingEmergencyItemLocation,
              l10n.sharingEmergencyItemCall,
            ],
            offNote: l10n.sharingEmergencyOffNote(name),
          ),
          _ChoiceCard(
            icon: Icons.location_on_rounded,
            colour: AppTheme.tealDark,
            title: l10n.safeZoneAlertsSwitch,
            value: link.safeZoneAlertEnabled,
            onChanged: (v) => set(safeZoneAlerts: v),
            when: l10n.sharingSafeZoneWhen,
            sends: [
              l10n.sharingSafeZoneItemZone,
              l10n.sharingSafeZoneItemLocation,
            ],
          ),
          _ChoiceCard(
            icon: Icons.favorite_rounded,
            colour: AppTheme.orangeDark,
            title: l10n.sharingWellbeingTitle,
            value: link.wellbeingSharingEnabled,
            onChanged: (v) => set(wellbeingSharing: v),
            when: l10n.sharingWellbeingWhen,
            sends: [
              l10n.sharingItemMood,
              l10n.sharingItemReminders,
              l10n.sharingItemCheckIn,
              l10n.sharingItemActivity,
              l10n.sharingItemScreen,
              l10n.sharingItemHealth,
              l10n.sharingItemReport,
            ],
          ),
          _ChoiceCard(
            icon: Icons.group_add_rounded,
            colour: AppTheme.navy,
            title: l10n.backupCaregiverSwitch,
            value: link.isBackup,
            onChanged: (v) => set(backup: v),
            when: l10n.backupCaregiverDetail,
            sends: const [],
          ),
          const SizedBox(height: 4),
          const _NeverShared(),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.sosRed,
              side: const BorderSide(color: AppTheme.sosRed),
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: () => revokeCaregiverLink(context, link),
            icon: const Icon(Icons.link_off_rounded),
            label: Text(l10n.sharingStopAll(name)),
          ),
        ],
      ),
    );
  }
}

/// One choice: a switch, when it happens and what exactly is sent.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.colour,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.when,
    required this.sends,
    this.offNote,
  });

  final IconData icon;
  final Color colour;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String when;
  final List<String> sends;

  /// Shown while the switch is off (e.g. what that means in an emergency).
  final String? offNote;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offNote = this.offNote;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Row(
                children: [
                  IconBadge(icon: icon, color: colour, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          value ? l10n.sharingOn : l10n.sharingOff,
                          style: TextStyle(
                            color: value
                                ? AppTheme.safeGreen
                                : AppTheme.mutedText,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(value: value, onChanged: onChanged),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              when,
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 16,
                height: 1.35,
              ),
            ),
            if (sends.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.sharingTheyGet,
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              for (final item in sends)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          value
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: value ? AppTheme.safeGreen : AppTheme.border,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (!value && offNote != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.sosSurface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Text(
                  offNote,
                  style: const TextStyle(
                    color: Color(0xFFB71C1C),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What is never shared, whatever the switches say.
class _NeverShared extends StatelessWidget {
  const _NeverShared();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_rounded, color: AppTheme.navy),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.sharingNeverTitle,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.sharingNeverBody,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 16,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
