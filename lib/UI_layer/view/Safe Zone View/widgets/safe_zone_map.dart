import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app_theme.dart';
import '../../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../Home View/widgets/alert_location_map.dart';

/// The Safe Zone on a street map (OpenStreetMap, no API key): the zone
/// circle around a home pin and, once checked, the user's current position
/// (green inside, red outside). Pinch to zoom; no rotating.
class SafeZoneMap extends StatelessWidget {
  const SafeZoneMap({
    super.key,
    required this.centreLatitude,
    required this.centreLongitude,
    required this.radiusMetres,
    required this.radiusLabel,
    this.latitude,
    this.longitude,
    required this.outside,
    required this.semanticLabel,
    this.extraPlaces = const [],
  });

  final double centreLatitude;
  final double centreLongitude;
  final double radiusMetres;
  final String radiusLabel;

  /// The last checked position, if any.
  final double? latitude;
  final double? longitude;
  final bool outside;

  /// What the map shows, for screen readers.
  final String semanticLabel;

  /// The zone's other safe places, drawn as smaller circles.
  final List<SafePlace> extraPlaces;

  @override
  Widget build(BuildContext context) {
    final centre = LatLng(centreLatitude, centreLongitude);
    final here = latitude == null || longitude == null
        ? null
        : LatLng(latitude!, longitude!);
    const distance = Distance();
    // The whole circle, and the position when it is outside, stay in view.
    final points = [
      for (final bearing in const [0, 90, 180, 270])
        distance.offset(centre, radiusMetres, bearing),
      for (final p in extraPlaces) LatLng(p.latitude, p.longitude),
      ?here,
    ];
    final positionColour = outside ? AppTheme.sosRed : AppTheme.safeGreen;

    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: SizedBox(
          height: 260,
          child: Stack(
            children: [
              FlutterMap(
                // A new position or zone moves the map to fit it again.
                key: ValueKey(
                  '$centre $radiusMetres ${extraPlaces.length} '
                  '${outside ? here : ''}',
                ),
                options: MapOptions(
                  initialCameraFit: CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.all(32),
                    maxZoom: 18,
                  ),
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  if (AlertLocationMap.showTiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'my.edu.tarumt.smart_communication_app',
                    )
                  else
                    const ColoredBox(color: AppTheme.surface),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: centre,
                        radius: radiusMetres,
                        useRadiusInMeter: true,
                        color: AppTheme.teal.withValues(alpha: 0.16),
                        borderColor: AppTheme.teal,
                        borderStrokeWidth: 3,
                      ),
                      for (final p in extraPlaces)
                        CircleMarker(
                          point: LatLng(p.latitude, p.longitude),
                          radius: p.radiusMetres.toDouble(),
                          useRadiusInMeter: true,
                          color: AppTheme.safeGreen.withValues(alpha: 0.14),
                          borderColor: AppTheme.safeGreen,
                          borderStrokeWidth: 2,
                        ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: centre,
                        width: 40,
                        height: 40,
                        child: const _Pin(
                          icon: Icons.home_rounded,
                          colour: AppTheme.navy,
                        ),
                      ),
                      for (final p in extraPlaces)
                        Marker(
                          point: LatLng(p.latitude, p.longitude),
                          width: 34,
                          height: 34,
                          child: const _Pin(
                            icon: Icons.place_rounded,
                            colour: AppTheme.safeGreen,
                          ),
                        ),
                      if (here != null)
                        Marker(
                          point: here,
                          width: 30,
                          height: 30,
                          child: _Dot(colour: positionColour),
                        ),
                    ],
                  ),
                  // Required by the OpenStreetMap tile usage policy.
                  const SimpleAttributionWidget(
                    source: Text('OpenStreetMap contributors'),
                  ),
                ],
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 4),
                    ],
                  ),
                  child: Text(
                    radiusLabel,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.icon, required this.colour});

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

/// "You are here": a coloured dot with a white ring.
class _Dot extends StatelessWidget {
  const _Dot({required this.colour});

  final Color colour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colour,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 4),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
    ),
  );
}
