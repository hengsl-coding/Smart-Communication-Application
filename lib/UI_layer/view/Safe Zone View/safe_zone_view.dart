import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../Smart Reminder View/reminder_text.dart';
import 'safe_zone_form_view.dart';
import 'safe_zone_text.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'widgets/location_problem_card.dart';
import 'widgets/safe_zone_map.dart';

/// Safe-Zone status and monitoring control (Figure 4.5.4). Shows an
/// understandable status instead of raw coordinates and keeps no history of
/// where the user has been.
class SafeZoneView extends StatelessWidget {
  const SafeZoneView({super.key, required this.elderlyUserId});

  final String elderlyUserId;

  /// Who receives a Safe-Zone alert (FR2.9, FR2.10).
  static String _caregiverAlertText(
    BuildContext context, {
    bool alerted = false,
  }) {
    final l10n = context.l10n;
    final links = context.watch<CaregiverLinkViewModel>();
    if (!links.isAvailable) return l10n.caregiverAlertsPending;
    final names = [
      for (final link in links.links)
        if (link.isAccepted && link.safeZoneAlertEnabled) link.caregiverName,
    ];
    return names.isEmpty
        ? l10n.safeZoneNoCaregiverAlerts
        : alerted
        ? l10n.safeZoneCaregiversAlerted(names.join(', '))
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
          padding: const EdgeInsets.all(16),
          children: [
            FeatureBanner(
              colors: AppTheme.safeZone,
              icon: Icons.share_location_rounded,
              text: l10n.noSafeZone,
            ),
            const SizedBox(height: 20),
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
    final outside =
        enabled &&
        (viewModel.status == SafeZoneStatus.leaving ||
            viewModel.status == SafeZoneStatus.outsideAlerted);

    return Scaffold(
      appBar: AppBar(title: Text(zone.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status banner in the status colour (inside / outside / off).
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border(left: BorderSide(color: color, width: 6)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      SafeZoneText.icon(viewModel.status, enabled: enabled),
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SafeZoneText.status(context, zone, viewModel.status),
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: color,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (outside)
                          Text(
                            _caregiverAlertText(
                              context,
                              alerted:
                                  viewModel.status ==
                                  SafeZoneStatus.outsideAlerted,
                            ),
                            style: const TextStyle(
                              color: AppTheme.sosRed,
                              fontSize: 16,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (enabled) ...[
            const SizedBox(height: 12),
            SafeZoneMap(
              centreLatitude: zone.centreLatitude,
              centreLongitude: zone.centreLongitude,
              radiusMetres: zone.radiusMetres.toDouble(),
              radiusLabel: SafeZoneText.distance(zone.radiusMetres),
              latitude: viewModel.latitude,
              longitude: viewModel.longitude,
              outside: outside,
              semanticLabel: [
                SafeZoneText.status(context, zone, viewModel.status),
                if (distance != null)
                  l10n.distanceFromCentre(SafeZoneText.distance(distance)),
              ].join('. '),
            ),
          ],
          const SizedBox(height: 12),
          // Details grid (design: SAFE ZONE / RADIUS / LAST CHECKED / ...).
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                runSpacing: 14,
                children: [
                  _Detail(l10n.detailPlaceLabel, zone.name),
                  _Detail(
                    l10n.detailSizeLabel,
                    SafeZoneText.distance(zone.radiusMetres),
                  ),
                  if (enabled && distance != null)
                    _Detail(
                      l10n.distanceLabel,
                      SafeZoneText.distance(distance),
                    ),
                  if (enabled && lastChecked != null)
                    _Detail(
                      l10n.lastCheckedLabel,
                      ReminderText.when(context, lastChecked),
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
          const SizedBox(height: 12),
          GroupCard(
            children: [
              SwitchListTile(
                secondary: IconBadge(
                  icon: Icons.radar_rounded,
                  color: AppTheme.safeZone.accent,
                  size: 44,
                ),
                title: Text(l10n.monitoringSwitch),
                subtitle: Text(
                  enabled ? l10n.monitoringOnHint : l10n.monitoringOffHint,
                ),
                value: enabled,
                onChanged: viewModel.setMonitoringEnabled,
              ),
            ],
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
          const SizedBox(height: 12),
          GroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.family_restroom_rounded, size: 30),
                title: Text(
                  _caregiverAlertText(context),
                  style: textTheme.bodyLarge,
                ),
              ),
            ],
          ),
          if (viewModel.exitEvents.isNotEmpty) ...[
            SectionHeader(
              l10n.safeZoneHistoryTitle,
              icon: Icons.history_rounded,
            ),
            GroupCard(
              children: [
                for (final event in viewModel.exitEvents.take(5))
                  ListTile(
                    leading: Icon(
                      Icons.wrong_location_rounded,
                      color: AppTheme.reminders.accent,
                      size: 30,
                    ),
                    title: Text(
                      l10n.safeZoneExitAt(
                        ReminderText.when(context, event.triggeredAt),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One labelled value in the details grid, half the width.
class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: constraints.maxWidth / 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                value,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
