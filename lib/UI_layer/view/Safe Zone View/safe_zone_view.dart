import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/dialog_controllers.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/outing_text.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../Smart Reminder View/reminder_text.dart';
import 'location_picker_view.dart';
import 'safe_zone_form_view.dart';
import 'safe_zone_text.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../Shared Widgets/more_info.dart';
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
    final status = viewModel.status;
    final color = SafeZoneText.color(context, status, enabled: enabled);
    final lastChecked = viewModel.lastCheckedAt;
    final distance = viewModel.distanceMetres;
    final outside =
        enabled &&
        (status == SafeZoneStatus.leaving ||
            status == SafeZoneStatus.outsideAlerted);
    final statusText = SafeZoneText.status(
      context,
      zone,
      status,
      placeName: viewModel.insidePlaceName,
    );
    // Short, for the pill on the map.
    final mapLabel = !enabled
        ? l10n.mapStatusOff
        : switch (status) {
            SafeZoneStatus.inside => l10n.mapStatusInside(
              viewModel.insidePlaceName ?? zone.name,
            ),
            SafeZoneStatus.leaving => l10n.mapStatusLeaving(zone.name),
            SafeZoneStatus.outsideAlerted => l10n.mapStatusOutside(zone.name),
            SafeZoneStatus.unknown => l10n.mapStatusChecking,
          };
    final nearest = viewModel.nearestSafePlace;
    final shown = enabled ? nearest : null;
    final atPlace = viewModel.insidePlaceName;
    final detail = [
      if (enabled && atPlace != null)
        l10n.zoneAtPlace(atPlace)
      else if (enabled && status != SafeZoneStatus.inside && nearest != null)
        l10n.zoneNearest(nearest.name, SafeZoneText.distance(nearest.metres)),
      if (enabled && lastChecked != null)
        l10n.zoneCheckedAt(ReminderText.when(context, lastChecked)),
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(zone.name),
        actions: [
          IconButton(
            tooltip: l10n.editSafeZoneButton,
            iconSize: 28,
            onPressed: () => openSafeZoneForm(
              context,
              elderlyUserId: elderlyUserId,
              existing: zone,
            ),
            icon: const Icon(Icons.edit_location_alt_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // The map first: where home is, the other safe places, and
          // where the user is now, with the status on top.
          // Only the nearest safe place and where the user is (the zone
          // itself before the position is known).
          SafeZoneMap(
            centreLatitude: shown?.latitude ?? zone.centreLatitude,
            centreLongitude: shown?.longitude ?? zone.centreLongitude,
            radiusMetres: (shown?.radiusMetres ?? zone.radiusMetres).toDouble(),
            radiusLabel: SafeZoneText.distance(
              shown?.radiusMetres ?? zone.radiusMetres,
            ),
            centreIsHome: shown?.isZone ?? true,
            latitude: enabled ? viewModel.latitude : null,
            longitude: enabled ? viewModel.longitude : null,
            outside: outside,
            statusLabel: mapLabel,
            statusColour: color,
            statusIcon: SafeZoneText.icon(status, enabled: enabled),
            onCheck: enabled ? viewModel.checkNow : null,
            isChecking: viewModel.isChecking,
            semanticLabel: [
              statusText,
              if (distance != null)
                l10n.distanceFromCentre(SafeZoneText.distance(distance)),
            ].join('. '),
          ),
          const SizedBox(height: 12),
          // The status in words, how far and when it was checked.
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          SafeZoneText.icon(status, enabled: enabled),
                          size: 30,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                statusText,
                                style: TextStyle(
                                  fontFamily: AppTheme.displayFont,
                                  color: color,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (detail.isNotEmpty)
                              Text(
                                detail,
                                style: const TextStyle(
                                  color: AppTheme.navy,
                                  fontSize: 16,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (outside) ...[
                    const SizedBox(height: 10),
                    Text(
                      _caregiverAlertText(
                        context,
                        alerted: status == SafeZoneStatus.outsideAlerted,
                      ),
                      style: const TextStyle(
                        color: AppTheme.sosRed,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (enabled) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: viewModel.isChecking
                          ? null
                          : viewModel.checkNow,
                      icon: viewModel.isChecking
                          ? const SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(l10n.checkNowButton),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (enabled && viewModel.latitude != null) ...[
            const SizedBox(height: 8),
            _LocationLine(
              latitude: viewModel.latitude!,
              longitude: viewModel.longitude!,
              accuracy: viewModel.accuracyMetres,
            ),
          ],
          if (viewModel.showOutingCard) ...[
            const SizedBox(height: 12),
            const OutingCard(),
          ],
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
                  enabled ? l10n.monitoringOnShort : l10n.monitoringOffHint,
                ),
                value: enabled,
                onChanged: viewModel.setMonitoringEnabled,
              ),
              if (enabled)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: MoreInfo(details: l10n.monitoringOnHint),
                ),
              // When to watch: all the time, or chosen hours and days.
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: Text(l10n.zoneScheduleTitle),
                subtitle: Text(
                  zoneScheduleText(context, zone.schedule),
                  style: TextStyle(
                    color: viewModel.pausedBySchedule
                        ? AppTheme.orangeDark
                        : null,
                    fontWeight: viewModel.pausedBySchedule
                        ? FontWeight.w700
                        : null,
                  ),
                ),
                trailing: const Icon(Icons.edit_rounded),
                onTap: () => _editSchedule(context, viewModel, zone.schedule),
              ),
              if (viewModel.pausedBySchedule)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    l10n.zonePausedNow,
                    style: const TextStyle(
                      color: AppTheme.orangeDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          // Home and the other safe places, together.
          SectionHeader(l10n.safePlacesTitle, icon: Icons.place_rounded),
          GroupCard(
            children: [
              ListTile(
                leading: const IconBadge(
                  icon: Icons.home_rounded,
                  color: AppTheme.navy,
                  size: 44,
                ),
                title: Text(zone.name),
                subtitle: Text(
                  '${l10n.safePlaceMain} · '
                  '${l10n.zoneSizeOf(SafeZoneText.distance(zone.radiusMetres))}',
                ),
                trailing: IconButton(
                  tooltip: l10n.editSafeZoneButton,
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => openSafeZoneForm(
                    context,
                    elderlyUserId: elderlyUserId,
                    existing: zone,
                  ),
                ),
              ),
              for (final place in zone.extraPlaces)
                ListTile(
                  leading: const IconBadge(
                    icon: Icons.place_rounded,
                    color: AppTheme.safeGreen,
                    size: 44,
                  ),
                  title: Text(place.name),
                  subtitle: Text(
                    l10n.zoneSizeOf(SafeZoneText.distance(place.radiusMetres)),
                  ),
                  trailing: IconButton(
                    tooltip: l10n.removePlaceTooltip(place.name),
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => viewModel.removePlace(place.placeId),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.otherPlacesShort, style: textTheme.bodyLarge),
                    MoreInfo(details: l10n.otherPlacesHint),
                  ],
                ),
              ),
              if (zone.extraPlaces.length < SafeZone.maxExtraPlaces)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: OutlinedButton.icon(
                    onPressed: () => _addPlace(context, viewModel),
                    icon: const Icon(Icons.add_location_alt_rounded),
                    label: Text(l10n.addPlaceTitle),
                  ),
                ),
            ],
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

/// "All the time" or "08:00 to 20:00, Mon Tue Wed Thu Fri".
String zoneScheduleText(BuildContext context, SafeZoneSchedule? schedule) {
  final l10n = context.l10n;
  if (schedule == null) return l10n.zoneScheduleAlways;
  String hour(int h) => '${h.toString().padLeft(2, '0')}:00';
  final names = DateFormat.E(Localizations.localeOf(context).languageCode);
  // 2030-01-07 is a Monday.
  final days = schedule.days.isEmpty || schedule.days.length == 7
      ? l10n.zoneEveryDay
      : [
          for (final d in [...schedule.days]..sort())
            names.format(DateTime(2030, 1, 6 + d)),
        ].join(' ');
  return l10n.zoneScheduleBetween(
    hour(schedule.fromHour),
    hour(schedule.toHour),
    days,
  );
}

/// Asks for a name, a size, and where: where the user is now, or a place
/// found by its address or chosen on the map (without going there).
Future<void> _addPlace(
  BuildContext context,
  SafeZoneViewModel viewModel,
) async {
  final l10n = context.l10n;
  final name = TextEditingController();
  var radius = 200;
  FoundPlace? picked;
  final ok = await showDialogWithControllers<bool>(
    context: context,
    controllers: [name],
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l10n.addPlaceTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.placeNameLabel),
              ),
              const SizedBox(height: 16),
              Text(l10n.placeWhereLabel),
              const SizedBox(height: 6),
              // Where I am now, or a place chosen on the map / by address.
              _WhereOption(
                icon: Icons.my_location_rounded,
                text: l10n.placeHereOption,
                selected: picked == null,
                onTap: () => setState(() => picked = null),
              ),
              const SizedBox(height: 8),
              _WhereOption(
                icon: Icons.search_rounded,
                text: picked?.label ?? l10n.placeChooseButton,
                selected: picked != null,
                onTap: () async {
                  final place = await openLocationPicker(
                    context,
                    radiusMetres: radius,
                    initial: picked,
                  );
                  if (place != null) setState(() => picked = place);
                },
              ),
              const SizedBox(height: 16),
              Text(l10n.detailSizeLabel),
              Wrap(
                spacing: 8,
                children: [
                  for (final size in const [100, 200, 500])
                    ChoiceChip(
                      label: Text(SafeZoneText.distance(size)),
                      selected: radius == size,
                      onSelected: (_) => setState(() => radius = size),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, true);
            },
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    ),
  );
  final placeName = name.text.trim();
  if (ok != true || !context.mounted) return;
  final place = picked;
  final added = place == null
      ? await viewModel.addPlaceHere(placeName, radius)
      : await viewModel.addPlaceAt(
          placeName,
          place.latitude,
          place.longitude,
          radius,
        );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(added ? l10n.placeAdded(placeName) : l10n.placeAddFailed),
    ),
  );
}

/// One choice of where a safe place is: a bordered row, teal when chosen.
class _WhereOption extends StatelessWidget {
  const _WhereOption({
    required this.icon,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppTheme.tealSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppTheme.tealDark : const Color(0xFFD5DEDC),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  color: selected ? AppTheme.tealDark : AppTheme.mutedText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.navy,
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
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

Future<void> _editSchedule(
  BuildContext context,
  SafeZoneViewModel viewModel,
  SafeZoneSchedule? current,
) async {
  final l10n = context.l10n;
  final names = DateFormat.E(Localizations.localeOf(context).languageCode);
  var always = current == null;
  var from = current?.fromHour ?? 8;
  var to = current?.toHour ?? 20;
  final days = {...?current?.days};
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l10n.zoneScheduleTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.zoneScheduleAlways),
                value: always,
                onChanged: (v) => setState(() => always = v),
              ),
              if (!always) ...[
                Row(
                  children: [
                    Expanded(child: Text(l10n.zoneFrom)),
                    DropdownButton<int>(
                      value: from,
                      items: [
                        for (var h = 0; h < 24; h++)
                          DropdownMenuItem(
                            value: h,
                            child: Text('${h.toString().padLeft(2, '0')}:00'),
                          ),
                      ],
                      onChanged: (v) => setState(() => from = v ?? from),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: Text(l10n.zoneTo)),
                    DropdownButton<int>(
                      value: to,
                      items: [
                        for (var h = 0; h < 24; h++)
                          DropdownMenuItem(
                            value: h,
                            child: Text('${h.toString().padLeft(2, '0')}:00'),
                          ),
                      ],
                      onChanged: (v) => setState(() => to = v ?? to),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(l10n.zoneDaysHint),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text(names.format(DateTime(2030, 1, 6 + d))),
                        selected: days.contains(d),
                        onSelected: (on) =>
                            setState(() => on ? days.add(d) : days.remove(d)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    ),
  );
  if (saved != true) return;
  await viewModel.setSchedule(
    always
        ? null
        : SafeZoneSchedule(fromHour: from, toHour: to, days: [...days]..sort()),
  );
}

/// The exact position (to read to someone on the phone, or copy), and how
/// accurate it is.
class _LocationLine extends StatelessWidget {
  const _LocationLine({
    required this.latitude,
    required this.longitude,
    this.accuracy,
  });

  final double latitude;
  final double longitude;
  final double? accuracy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final coordinates =
        '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
    final metres = accuracy?.round();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: const Color(0xFFDCE3E1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.place_rounded, color: AppTheme.tealDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.zoneLocationLabel,
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SelectableText(
                  coordinates,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (metres != null)
                  Text(
                    l10n.zoneAccuracy(metres),
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.zoneCopyLocation,
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: coordinates));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.zoneLocationCopied)),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

/// "Going out?" (shown once the user has left their Safe Zone, here and on
/// the home screen): the user tells their family what they are doing
/// (buying things, eating with friends…) and for about how long; the family sees
/// it with where the user is, until they are back. While out, it shows
/// what was said with "I'm back" and "1 more hour".
class OutingCard extends StatefulWidget {
  const OutingCard({super.key});

  @override
  State<OutingCard> createState() => _OutingCardState();
}

class _OutingCardState extends State<OutingCard> {
  OutingKind? _kind;
  int _hours = 2;

  static IconData icon(OutingKind kind) => switch (kind) {
    OutingKind.shopping => Icons.shopping_basket_rounded,
    OutingKind.meal => Icons.restaurant_rounded,
    OutingKind.clinic => Icons.local_hospital_rounded,
    OutingKind.exercise => Icons.directions_walk_rounded,
    OutingKind.visiting => Icons.family_restroom_rounded,
    OutingKind.prayer => Icons.mosque_rounded,
    OutingKind.other => Icons.more_horiz_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<SafeZoneViewModel>();
    final out = viewModel.outing;
    final until = viewModel.outingUntil;
    final radius = BorderRadius.circular(AppTheme.radiusLarge);

    if (out != null) {
      final time = until == null
          ? ''
          : DateFormat.jm(Localizations.localeOf(context).languageCode)
                .format(until);
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.orangeSurface,
          borderRadius: radius,
          border: Border.all(color: AppTheme.orange, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon: icon(out), color: AppTheme.orangeDark),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.outingNow(OutingText.label(l10n, out)),
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (time.isNotEmpty)
              Text(
                l10n.outingUntil(time),
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            Text(
              viewModel.outingShared
                  ? l10n.outingSharing
                  : l10n.outingWaitingForLocation,
              style: const TextStyle(color: AppTheme.navy, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.safeGreen,
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: viewModel.endOuting,
                    icon: const Icon(Icons.home_rounded),
                    label: Text(l10n.outingBack),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: () =>
                        viewModel.extendOuting(const Duration(hours: 1)),
                    icon: const Icon(Icons.more_time_rounded),
                    label: Text(l10n.outingExtend),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconBadge(
                  icon: Icons.directions_walk_rounded,
                  color: AppTheme.orangeDark,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.outingTitle,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: AppTheme.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            MoreInfo(
              summary: l10n.outingShort,
              details: l10n.outingHint,
              textColour: AppTheme.navy,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final kind in OutingKind.values)
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(
                      icon(kind),
                      color: _kind == kind
                          ? AppTheme.orangeDark
                          : AppTheme.mutedText,
                    ),
                    label: Text(
                      OutingText.label(l10n, kind),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: _kind == kind
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                    selected: _kind == kind,
                    selectedColor: AppTheme.orangeSurface,
                    side: BorderSide(
                      color: _kind == kind
                          ? AppTheme.orangeDark
                          : const Color(0xFFDCE3E1),
                      width: _kind == kind ? 2 : 1,
                    ),
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
              ],
            ),
            if (_kind != null) ...[
              const SizedBox(height: 14),
              Text(
                l10n.outingForLabel,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final h in const [1, 2, 3, 4])
                    ButtonSegment(value: h, label: Text(l10n.outingHours(h))),
                ],
                selected: {_hours},
                onSelectionChanged: (s) => setState(() => _hours = s.first),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.orangeDark,
                  minimumSize: const Size.fromHeight(60),
                ),
                onPressed: () {
                  final kind = _kind!;
                  setState(() => _kind = null);
                  viewModel.startOuting(kind, Duration(hours: _hours));
                },
                icon: const Icon(Icons.send_rounded),
                label: Text(l10n.outingStart),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
