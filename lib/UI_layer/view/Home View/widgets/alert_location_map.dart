import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app_theme.dart';
import '../../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../../l10n/l10n_extensions.dart';

/// Map in a caregiver's alert: where the elderly user was and, for a
/// Safe-Zone exit, the zone they left (its circle and centre), so the
/// caregiver sees at a glance how far outside it they are.
///
/// Uses OpenStreetMap tiles through flutter_map, so no map API key or
/// billing account is needed. The location itself comes from the alert,
/// which the elderly user's app shares only with accepted caregivers.
class AlertLocationMap extends StatelessWidget {
  const AlertLocationMap({super.key, required this.alert});

  /// Must have a location ([AlertDelivery.hasLocation]).
  final AlertDelivery alert;

  /// Off in widget tests (see `test/flutter_test_config.dart`), which have
  /// no network; the circle, pins and text are still drawn.
  static bool showTiles = true;

  static const _zoneColour = AppTheme.teal;
  static const _positionColour = AppTheme.sosRed;

  LatLng get _position => LatLng(alert.latitude!, alert.longitude!);
  LatLng? get _centre =>
      alert.hasZone ? LatLng(alert.zoneLatitude!, alert.zoneLongitude!) : null;

  /// Metres outside the zone's edge, or `null` without a zone.
  double? get outsideByMetres {
    final centre = _centre;
    if (centre == null) return null;
    final fromCentre = const Distance().as(LengthUnit.Meter, centre, _position);
    return (fromCentre - alert.zoneRadiusMetres!).clamp(0, double.infinity);
  }

  /// "650 m" or "1.2 km", rounded so it reads easily.
  static String formatDistance(double metres) => metres < 1000
      ? '${(metres / 10).round() * 10} m'
      : '${(metres / 1000).toStringAsFixed(1)} km';

  /// The whole circle plus the position, so both are always in view.
  List<LatLng> _pointsToShow() {
    final centre = _centre;
    if (centre == null) return [_position];
    const distance = Distance();
    final radius = alert.zoneRadiusMetres!;
    return [
      _position,
      for (final bearing in const [0, 90, 180, 270])
        distance.offset(centre, radius, bearing),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final centre = _centre;
    final outside = outsideByMetres;
    final outsideText = outside == null
        ? null
        : l10n.alertMapOutsideBy(formatDistance(outside));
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
              l10n.alertMapTitle(alert.elderlyName),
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
          // The map itself is described in words; the pins and tiles add
          // nothing for TalkBack.
          Semantics(
            container: true,
            label: [
              l10n.alertMapTitle(alert.elderlyName),
              ?outsideText,
            ].join('. '),
            excludeSemantics: true,
            child: SizedBox(
              height: 280,
              child: FlutterMap(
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
                    ],
                  ),
                  // Required by the OpenStreetMap tile usage policy.
                  SimpleAttributionWidget(
                    source: const Text('OpenStreetMap contributors'),
                    onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                      mode: LaunchMode.externalApplication,
                    ),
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
                _Legend(
                  icon: Icons.location_on_rounded,
                  colour: _positionColour,
                  label: alert.elderlyName,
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
