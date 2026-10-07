import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app_theme.dart';

/// Map-style picture of the Safe Zone (design frame "My Safe Zone"): the
/// zone as a dashed circle around a home pin, and the user's last position
/// as a dot at the measured distance and direction. Drawn without a map
/// service, so no map API key or location upload is needed.
class SafeZoneRadar extends StatelessWidget {
  const SafeZoneRadar({
    super.key,
    required this.radiusMetres,
    required this.radiusLabel,
    this.distanceMetres,
    this.bearingDegrees,
    required this.outside,
    required this.semanticLabel,
  });

  final double radiusMetres;
  final String radiusLabel;
  final double? distanceMetres;
  final double? bearingDegrees;
  final bool outside;

  /// What the picture shows, for screen readers.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: SizedBox(
          height: 220,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RadarPainter(
                    radiusMetres: radiusMetres,
                    distanceMetres: distanceMetres,
                    bearingDegrees: bearingDegrees,
                    outside: outside,
                  ),
                ),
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
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Color(0x22000000), blurRadius: 6),
                    ],
                  ),
                  child: Text(
                    radiusLabel,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 15,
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

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.radiusMetres,
    required this.distanceMetres,
    required this.bearingDegrees,
    required this.outside,
  });

  final double radiusMetres;
  final double? distanceMetres;
  final double? bearingDegrees;
  final bool outside;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final half = size.shortestSide / 2 - 16;

    // Soft map-like background with a light grid of "streets".
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE6EDF2),
    );
    final street = Paint()
      ..color = Colors.white
      ..strokeWidth = 6;
    for (var x = 30.0; x < size.width; x += 70) {
      canvas.drawLine(Offset(x, 0), Offset(x - 40, size.height), street);
    }
    for (var y = 40.0; y < size.height; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 20), street);
    }

    // Scale: the zone fills 75% of the space, unless the user is further
    // out, then everything shrinks so the dot stays on screen.
    final distance = distanceMetres;
    final farthest = math.max(radiusMetres / 0.75, (distance ?? 0) * 1.15);
    final scale = half / farthest;
    final zonePx = radiusMetres * scale;

    final zoneColour = outside ? AppTheme.sosRed : AppTheme.tealDark;
    canvas.drawCircle(
      centre,
      zonePx,
      Paint()..color = zoneColour.withValues(alpha: 0.12),
    );
    _dashedCircle(
      canvas,
      centre,
      zonePx,
      Paint()
        ..color = zoneColour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Home pin.
    canvas.drawCircle(centre, 18, Paint()..color = AppTheme.navy);
    final home = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.home_rounded.codePoint),
        style: TextStyle(
          fontSize: 22,
          fontFamily: Icons.home_rounded.fontFamily,
          package: Icons.home_rounded.fontPackage,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    home.paint(canvas, centre - Offset(home.width / 2, home.height / 2));

    // The user's last position.
    final bearing = bearingDegrees;
    if (distance != null && bearing != null) {
      final angle = (bearing - 90) * math.pi / 180;
      final r = math.min(distance * scale, half);
      final dot = centre + Offset(math.cos(angle), math.sin(angle)) * r;
      canvas.drawCircle(
        dot,
        14,
        Paint()
          ..color = (outside ? AppTheme.sosRed : AppTheme.safeGreen).withValues(
            alpha: 0.25,
          ),
      );
      canvas.drawCircle(dot, 9, Paint()..color = Colors.white);
      canvas.drawCircle(
        dot,
        7,
        Paint()..color = outside ? AppTheme.sosRed : AppTheme.safeGreen,
      );
    }
  }

  void _dashedCircle(Canvas canvas, Offset c, double r, Paint paint) {
    const dashes = 36;
    const sweep = 2 * math.pi / dashes;
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.radiusMetres != radiusMetres ||
      old.distanceMetres != distanceMetres ||
      old.bearingDegrees != bearingDegrees ||
      old.outside != outside;
}
