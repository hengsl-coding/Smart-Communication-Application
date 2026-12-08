import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../../Data_layer/repository/Live Location Repository/live_location.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../Wellbeing View/wellbeing_summary_view.dart' show durationText;

/// Map in a caregiver's alert: where the elderly user was and, for a
/// Safe-Zone exit, the zone they left (its circle and centre), so the
/// caregiver sees at a glance how far outside it they are.
///
/// Uses OpenStreetMap tiles through flutter_map, so no map API key or
/// billing account is needed. The location itself comes from the alert,
/// which the elderly user's app shares only with accepted caregivers.
class AlertLocationMap extends StatelessWidget {
  const AlertLocationMap({
    super.key,
    required this.alert,
    required this.onAttributionTap,
    this.live,
  });

  /// Where they are now, when they share it after this alert.
  final LiveLocation? live;

  /// Must have a location ([AlertDelivery.hasLocation]).
  final AlertDelivery alert;

  /// Opens the map data's copyright page (through the ViewModel).
  final VoidCallback onAttributionTap;

  /// Off in widget tests (see `test/flutter_test_config.dart`), which have
  /// no network; the circle, pins and text are still drawn.
  static bool showTiles = true;

  static const _zoneColour = AppTheme.teal;
  static const _positionColour = AppTheme.sosRed;
  static const _nowColour = Color(0xFF1565C0);

  /// The live position, while it is shared after this alert.
  LatLng? get _now {
    final live = this.live;
    if (live == null || !live.isActive) return null;
    if (live.updatedAt.isBefore(alert.triggeredAt)) return null;
    return LatLng(live.latitude, live.longitude);
  }

  /// Sharing ended after this alert: back inside the zone, or the
  /// emergency is over.
  bool get _backInside {
    final live = this.live;
    return live != null &&
        !live.isActive &&
        live.updatedAt.isAfter(alert.triggeredAt);
  }

  LatLng get _position => LatLng(alert.latitude!, alert.longitude!);
  LatLng? get _centre =>
      alert.hasZone ? LatLng(alert.zoneLatitude!, alert.zoneLongitude!) : null;

  /// "650 m" or "1.2 km", rounded so it reads easily.
  static String formatDistance(double metres) => metres < 1000
      ? '${(metres / 10).round() * 10} m'
      : '${(metres / 1000).toStringAsFixed(1)} km';

  /// The whole circle plus the position, so both are always in view.
  List<LatLng> _pointsToShow() {
    final centre = _centre;
    final now = _now;
    if (centre == null) return [_position, ?now];
    const distance = Distance();
    final radius = alert.zoneRadiusMetres!;
    return [
      _position,
      ?now,
      for (final bearing in const [0, 90, 180, 270])
        distance.offset(centre, radius, bearing),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final centre = _centre;
    final now = _now;
    final outside = now == null
        ? alert.metresOutsideZone
        : alert.metresOutsideZoneAt(now.latitude, now.longitude);
    final outsideText = _backInside || outside == null
        ? null
        : l10n.alertMapOutsideBy(formatDistance(outside));
    final liveText = now != null
        ? l10n.liveLocationUpdated(
            durationText(l10n, DateTime.now().difference(live!.updatedAt)),
          )
        : _backInside
        ? (alert.hasZone
              ? l10n.liveLocationBackInside
              : l10n.liveLocationSosEnded)
        : null;
    final title = now != null
        ? l10n.alertMapNowTitle(alert.elderlyName)
        : l10n.alertMapTitle(alert.elderlyName);
    final points = _pointsToShow();

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                color: AppTheme.navy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (outsideText != null)
            Container(
              color: AppTheme.orangeSurface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.wrong_location_rounded,
                    color: AppTheme.orangeDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      outsideText,
                      style: const TextStyle(
                        color: Color(0xFF7A3E00),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (liveText != null)
            Container(
              color: now != null
                  ? const Color(0xFFE3F2FD)
                  : AppTheme.safeSurface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    now != null
                        ? Icons.my_location_rounded
                        : Icons.check_circle_rounded,
                    color: now != null ? _nowColour : AppTheme.safeGreen,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      liveText,
                      style: TextStyle(
                        color: now != null ? _nowColour : AppTheme.safeGreen,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // The map itself is described in words; the pins and tiles add
          // nothing for TalkBack.
          Semantics(
            container: true,
            label: [title, ?outsideText, ?liveText].join('. '),
            excludeSemantics: true,
            child: SizedBox(
              height: 280,
              child: FlutterMap(
                // A new live position fits the map to it again.
                key: ValueKey(now),
                options: MapOptions(
                  initialCameraFit: points.length == 1
                      ? null
                      : CameraFit.coordinates(
                          coordinates: points,
                          padding: const EdgeInsets.all(36),
                          maxZoom: 18,
                        ),
                  initialCenter: _position,
                  initialZoom: 16,
                  // Pinch and drag to look around, but no rotating, which
                  // only confuses.
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  if (showTiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'my.edu.tarumt.smart_communication_app',
                    )
                  else
                    const ColoredBox(color: AppTheme.surface),
                  if (centre != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: centre,
                          radius: alert.zoneRadiusMetres!.toDouble(),
                          useRadiusInMeter: true,
                          color: _zoneColour.withValues(alpha: 0.18),
                          borderColor: _zoneColour,
                          borderStrokeWidth: 3,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (centre != null)
                        Marker(
                          point: centre,
                          width: 40,
                          height: 40,
                          child: const _Badge(
                            icon: Icons.home_rounded,
                            colour: _zoneColour,
                          ),
                        ),
                      Marker(
                        point: _position,
                        width: 52,
                        height: 52,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: _positionColour,
                          size: 52,
                          shadows: [
                            Shadow(color: Colors.black38, blurRadius: 6),
                          ],
                        ),
                      ),
                      if (now != null)
                        Marker(
                          point: now,
                          width: 30,
                          height: 30,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: _nowColour,
                              shape: BoxShape.circle,
                              border: Border.fromBorderSide(
                                BorderSide(color: Colors.white, width: 4),
                              ),
                              boxShadow: [
                                BoxShadow(color: Colors.black38, blurRadius: 6),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Required by the OpenStreetMap tile usage policy.
                  SimpleAttributionWidget(
                    source: const Text('OpenStreetMap contributors'),
                    onTap: onAttributionTap,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                if (now != null)
                  _Legend(
                    icon: Icons.circle,
                    colour: _nowColour,
                    label: l10n.alertMapLegendNow,
                  ),
                _Legend(
                  icon: Icons.location_on_rounded,
                  colour: _positionColour,
                  label: now == null && !_backInside
                      ? alert.elderlyName
                      : alert.hasZone
                      ? l10n.alertMapLegendLeftHere
                      : l10n.alertMapLegendHelpHere,
                ),
                if (centre != null) ...[
                  _Legend(
                    icon: Icons.circle_outlined,
                    colour: _zoneColour,
                    label: l10n.alertMapLegendZone,
                  ),
                  _Legend(
                    icon: Icons.home_rounded,
                    colour: _zoneColour,
                    label: l10n.alertMapLegendCentre,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.colour});

  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colour,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
    ),
    child: Icon(icon, color: Colors.white, size: 20),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.icon,
    required this.colour,
    required this.label,
  });

  final IconData icon;
  final Color colour;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: colour, size: 24),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: AppTheme.navy, fontSize: 16)),
    ],
  );
}
