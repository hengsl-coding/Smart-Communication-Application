import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../Home View/widgets/alert_location_map.dart';

/// The Safe Zone on a street map (OpenStreetMap, no API key):
/// - the zone circle around a home pin, and the other safe places as
///   smaller green circles;
/// - once checked, the user's position (green inside, red outside);
/// - the status on a pill at the top, the zone size beside it;
/// - buttons to fit everything in view again and to check now.
///
/// The view always fits the zone, the places and the position, with room
/// for the pins, and fits again when the position moves. Pinch to zoom; no
/// rotating.
class SafeZoneMap extends StatefulWidget {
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
    this.statusLabel,
    this.statusColour,
    this.statusIcon,
    this.onCheck,
    this.isChecking = false,
    this.centreIsHome = true,
  });

  /// The circle is the Safe Zone itself (a home pin), not one of its other
  /// places (a place pin).
  final bool centreIsHome;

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

  /// A short status on a pill at the top ("Inside Home").
  final String? statusLabel;
  final Color? statusColour;
  final IconData? statusIcon;

  /// Checks the location now (the button at the bottom right).
  final VoidCallback? onCheck;
  final bool isChecking;

  @override
  State<SafeZoneMap> createState() => _SafeZoneMapState();
}

class _SafeZoneMapState extends State<SafeZoneMap> {
  final _controller = MapController();
  bool _ready = false;

  LatLng get _centre => LatLng(widget.centreLatitude, widget.centreLongitude);

  LatLng? get _here => widget.latitude == null || widget.longitude == null
      ? null
      : LatLng(widget.latitude!, widget.longitude!);

  /// Everything that must be in view: the whole zone circle, each other
  /// place's whole circle, and the position.
  List<LatLng> get _points {
    const distance = Distance();
    return [
      for (final bearing in const [0, 90, 180, 270])
        distance.offset(_centre, widget.radiusMetres, bearing),
      for (final p in widget.extraPlaces)
        for (final bearing in const [0, 90, 180, 270])
          distance.offset(
            LatLng(p.latitude, p.longitude),
            p.radiusMetres.toDouble(),
            bearing,
          ),
      ?_here,
    ];
  }

  /// Room for the pins and the pill, so nothing sits on the edge.
  static const _fitPadding = EdgeInsets.fromLTRB(36, 64, 36, 48);

  CameraFit get _fit => CameraFit.coordinates(
    coordinates: _points,
    padding: _fitPadding,
    maxZoom: 17,
  );

  void _fitAll() {
    if (_ready) _controller.fitCamera(_fit);
  }

  @override
  void didUpdateWidget(SafeZoneMap old) {
    super.didUpdateWidget(old);
    final moved =
        old.latitude != widget.latitude ||
        old.longitude != widget.longitude ||
        old.centreLatitude != widget.centreLatitude ||
        old.centreLongitude != widget.centreLongitude ||
        old.radiusMetres != widget.radiusMetres ||
        old.extraPlaces.length != widget.extraPlaces.length;
    if (moved) WidgetsBinding.instance.addPostFrameCallback((_) => _fitAll());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final centre = _centre;
    final here = _here;
    final positionColour = widget.outside
        ? AppTheme.sosRed
        : AppTheme.safeGreen;
    return Semantics(
      container: true,
      image: true,
      label: widget.semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: SizedBox(
          height: 320,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCameraFit: _fit,
                    onMapReady: () => _ready = true,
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
                          radius: widget.radiusMetres,
                          useRadiusInMeter: true,
                          color: AppTheme.teal.withValues(alpha: 0.18),
                          borderColor: AppTheme.tealDark,
                          borderStrokeWidth: 3,
                        ),
                        for (final p in widget.extraPlaces)
                          CircleMarker(
                            point: LatLng(p.latitude, p.longitude),
                            radius: p.radiusMetres.toDouble(),
                            useRadiusInMeter: true,
                            color: AppTheme.safeGreen.withValues(alpha: 0.16),
                            borderColor: AppTheme.safeGreen,
                            borderStrokeWidth: 2,
                          ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: centre,
                          width: 44,
                          height: 44,
                          child: _Pin(
                            icon: widget.centreIsHome
                                ? Icons.home_rounded
                                : Icons.place_rounded,
                            colour: widget.centreIsHome
                                ? AppTheme.navy
                                : AppTheme.safeGreen,
                          ),
                        ),
                        for (final p in widget.extraPlaces)
                          Marker(
                            point: LatLng(p.latitude, p.longitude),
                            width: 36,
                            height: 36,
                            child: const _Pin(
                              icon: Icons.place_rounded,
                              colour: AppTheme.safeGreen,
                            ),
                          ),
                        if (here != null)
                          Marker(
                            point: here,
                            width: 56,
                            height: 56,
                            child: _Here(colour: positionColour),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // The status and the zone size, on top of the map.
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.statusLabel != null)
                      Flexible(
                        child: _Pill(
                          icon: widget.statusIcon,
                          text: widget.statusLabel!,
                          colour: widget.statusColour ?? AppTheme.navy,
                          filled: true,
                        ),
                      ),
                    const SizedBox(width: 8),
                    _Pill(
                      icon: Icons.radio_button_checked_rounded,
                      text: widget.radiusLabel,
                      colour: AppTheme.tealDark,
                    ),
                  ],
                ),
              ),
              // Required by the OpenStreetMap tile usage policy; short, so
              // it always fits.
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '© OpenStreetMap',
                    style: TextStyle(color: AppTheme.navy, fontSize: 11),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MapButton(
                      tooltip: l10n.mapShowAll,
                      icon: Icons.fit_screen_rounded,
                      onPressed: _fitAll,
                    ),
                    if (widget.onCheck != null) ...[
                      const SizedBox(height: 10),
                      _MapButton(
                        tooltip: l10n.checkNowButton,
                        icon: Icons.my_location_rounded,
                        busy: widget.isChecking,
                        onPressed: widget.isChecking ? null : widget.onCheck,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded label on the map: the status (filled) or the zone size.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.colour,
    this.icon,
    this.filled = false,
  });

  final String text;
  final Color colour;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : colour;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: filled ? colour : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 16,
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

/// A round white button on the map.
class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.busy = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 3,
    child: IconButton(
      tooltip: tooltip,
      iconSize: 28,
      color: AppTheme.navy,
      style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
      onPressed: onPressed,
      icon: busy
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          : Icon(icon),
    ),
  );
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
    child: Icon(icon, color: Colors.white, size: 22),
  );
}

/// "You are here": a coloured dot with a white ring inside a soft halo.
class _Here extends StatelessWidget {
  const _Here({required this.colour});

  final Color colour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colour.withValues(alpha: 0.2),
      shape: BoxShape.circle,
    ),
    child: Center(
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: colour,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
        ),
      ),
    ),
  );
}
