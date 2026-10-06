import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../Smart Reminder View/reminder_text.dart';
import 'safe_zone_form_view.dart';
import 'safe_zone_text.dart';
import 'widgets/location_problem_card.dart';

/// Safe-Zone status and monitoring control (Figure 4.5.4). Shows an
/// understandable status instead of raw coordinates and keeps no history of
/// where the user has been.
class SafeZoneView extends StatelessWidget {
  const SafeZoneView({super.key, required this.elderlyUserId});

  final String elderlyUserId;

  /// Who receives a Safe-Zone alert (FR2.9, FR2.10).
  static String _caregiverAlertText(BuildContext context) {
    final l10n = context.l10n;
    final links = context.watch<CaregiverLinkViewModel>();
    if (!links.isAvailable) return l10n.caregiverAlertsPending;
    final names = [
      for (final link in links.links)
        if (link.isAccepted && link.safeZoneAlertEnabled) link.caregiverName,
    ];
    return names.isEmpty
        ? l10n.safeZoneNoCaregiverAlerts
        : l10n.safeZoneCaregiverAlerts(names.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<SafeZoneViewModel>();
    final zone = viewModel.zone;
    final textTheme = Theme.of(context).textTheme;

    if (zone == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tileSafeZone)),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.share_location, size: 96),
            const SizedBox(height: 16),
            Text(
              l10n.noSafeZone,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () =>
                  openSafeZoneForm(context, elderlyUserId: elderlyUserId),
              icon: const Icon(Icons.add_location_alt),
              label: Text(l10n.setUpSafeZoneButton),
            ),
          ],
        ),
      );
    }

    final enabled = zone.monitoringEnabled;
    final color = SafeZoneText.color(
      context,
      viewModel.status,
      enabled: enabled,
    );
    final lastChecked = viewModel.lastCheckedAt;
    final distance = viewModel.distanceMetres;

    return Scaffold(
      appBar: AppBar(title: Text(zone.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(
              side: BorderSide(color: color, width: 3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    SafeZoneText.icon(viewModel.status, enabled: enabled),
                    size: 80,
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    SafeZoneText.status(context, zone, viewModel.status),
                    style: textTheme.titleLarge?.copyWith(color: color),
                    textAlign: TextAlign.center,
                  ),
                  if (enabled && distance != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.distanceFromCentre(SafeZoneText.distance(distance)),
                      style: textTheme.bodyLarge,
                    ),
                  ],
                  if (enabled && lastChecked != null)
                    Text(
                      l10n.lastChecked(ReminderText.when(context, lastChecked)),
                      style: textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
          if (viewModel.problem != null) ...[
            const SizedBox(height: 8),
            LocationProblemCard(
              problem: viewModel.problem!,
              onResolve: viewModel.resolveProblem,
            ),
          ],
          const SizedBox(height: 8),
          SwitchListTile(
            title: Text(l10n.monitoringSwitch),
            subtitle: Text(
              enabled ? l10n.monitoringOnHint : l10n.monitoringOffHint,
            ),
            value: enabled,
            onChanged: viewModel.setMonitoringEnabled,
          ),
          if (enabled) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: viewModel.isChecking ? null : viewModel.checkNow,
              icon: viewModel.isChecking
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : const Icon(Icons.my_location),
              label: Text(l10n.checkNowButton),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => openSafeZoneForm(
              context,
              elderlyUserId: elderlyUserId,
              existing: zone,
            ),
            icon: const Icon(Icons.edit_location_alt),
            label: Text(l10n.editSafeZoneButton),
          ),
          const SizedBox(height: 16),
          Text(
            '${l10n.safeZoneRadiusLabel}: '
            '${SafeZoneText.distance(zone.radiusMetres)}',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(_caregiverAlertText(context), style: textTheme.bodyMedium),
          if (viewModel.exitEvents.isNotEmpty) ...[
            const Divider(height: 32),
            Text(l10n.safeZoneHistoryTitle, style: textTheme.titleMedium),
            for (final event in viewModel.exitEvents.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text(
                  l10n.safeZoneExitAt(
                    ReminderText.when(context, event.triggeredAt),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
