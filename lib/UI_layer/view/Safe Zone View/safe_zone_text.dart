import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_problem.dart';

/// Localised wording, icons and colours for the Safe Zone.
abstract final class SafeZoneText {
  /// "200 m" or "1 km".
  static String distance(num metres) => metres >= 1000
      ? '${(metres / 1000).toStringAsFixed(metres % 1000 == 0 ? 0 : 1)} km'
      : '${metres.round()} m';

  static String status(
    BuildContext context,
    SafeZone zone,
    SafeZoneStatus status,
  ) {
    final l10n = context.l10n;
    if (!zone.monitoringEnabled) return l10n.monitoringOffHint;
    return switch (status) {
      SafeZoneStatus.inside => l10n.statusInside(zone.name),
      SafeZoneStatus.leaving => l10n.statusLeaving(zone.name),
      SafeZoneStatus.outsideAlerted => l10n.statusOutside(zone.name),
      SafeZoneStatus.unknown => l10n.statusWaiting,
    };
  }

  static IconData icon(SafeZoneStatus status, {required bool enabled}) {
    if (!enabled) return Icons.location_off;
    return switch (status) {
      SafeZoneStatus.inside => Icons.home,
      SafeZoneStatus.leaving => Icons.directions_walk,
      SafeZoneStatus.outsideAlerted => Icons.warning_amber_rounded,
      SafeZoneStatus.unknown => Icons.location_searching,
    };
  }

  static Color color(
    BuildContext context,
    SafeZoneStatus status, {
    required bool enabled,
  }) {
    if (!enabled) return Theme.of(context).colorScheme.outline;
    return switch (status) {
      SafeZoneStatus.inside => AppTheme.safeGreen,
      SafeZoneStatus.leaving => Colors.orange.shade800,
      SafeZoneStatus.outsideAlerted => AppTheme.sosRed,
      SafeZoneStatus.unknown => Theme.of(context).colorScheme.primary,
    };
  }

  static String problem(BuildContext context, SafeZoneProblem problem) {
    final l10n = context.l10n;
    return switch (problem) {
      SafeZoneProblem.permissionDenied ||
      SafeZoneProblem.permissionDeniedForever =>
        l10n.locationPermissionRequired,
      SafeZoneProblem.serviceDisabled => l10n.locationServiceOff,
      SafeZoneProblem.inaccurateLocation => l10n.locationInaccurate,
      SafeZoneProblem.locationUnavailable => l10n.locationUnavailable,
    };
  }

  static String problemAction(BuildContext context, SafeZoneProblem problem) {
    final l10n = context.l10n;
    return switch (problem) {
      SafeZoneProblem.permissionDenied => l10n.grantPermissionButton,
      SafeZoneProblem.permissionDeniedForever ||
      SafeZoneProblem.serviceDisabled => l10n.openSettingsButton,
      SafeZoneProblem.inaccurateLocation ||
      SafeZoneProblem.locationUnavailable => l10n.checkNowButton,
    };
  }
}
