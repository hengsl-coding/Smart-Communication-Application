// Generates the Android launcher, adaptive, themed and notification icons.
//
//   flutter test tool/generate_icons_test.dart
//
// The icon is drawn in code (a white speech bubble with a heart and a
// heartbeat line on the app's indigo-to-blue gradient: PulseChat,
// communication and care), so every size is sharp and the design can be
// changed in one place.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

const _gradient = [Color(0xFF283593), Color(0xFF1565C0)];
const _heart = Color(0xFFE53935);

/// White edge left between the heart and the bubble, as a share of the
/// bubble's width.
const _heartMargin = 0.045;

/// The heartbeat line on the coloured icons: a heart-monitor green.
const _pulse = Color(0xFF00E676);

/// Speech bubble with its tail, in a unit square scaled to [size] and
/// shifted by [offset].
Path _bubble(double size, Offset offset) {
  final s = size;
  final body = RRect.fromRectAndRadius(
    Rect.fromLTWH(offset.dx, offset.dy, s, s * 0.74),
    Radius.circular(s * 0.22),
  );
  final tail = Path()
    ..moveTo(offset.dx + s * 0.22, offset.dy + s * 0.70)
    ..lineTo(offset.dx + s * 0.12, offset.dy + s * 0.98)
    ..lineTo(offset.dx + s * 0.46, offset.dy + s * 0.72)
    ..close();
  return Path.combine(PathOperation.union, Path()..addRRect(body), tail);
}

/// Heart centred at [centre], [size] wide.
Path _heartPath(Offset centre, double size) {
  final w = size;
  final x = centre.dx - w / 2;
  final y = centre.dy - w * 0.42;
  return Path()
    ..moveTo(x + w * 0.5, y + w * 0.92)
    ..cubicTo(
      x - w * 0.1,
      y + w * 0.5,
      x + w * 0.05,
      y - w * 0.08,
      x + w * 0.5,
      y + w * 0.22,
    )
    ..cubicTo(
      x + w * 0.95,
      y - w * 0.08,
      x + w * 1.1,
      y + w * 0.5,
      x + w * 0.5,
      y + w * 0.92,
    )
    ..close();
}

/// A heartbeat (pulse) line across a heart centred at [centre], [size]
/// wide.
Path _pulsePath(Offset centre, double size) {
  final h = size;
  final c = centre.translate(0, -h * 0.02);
  return Path()
    ..moveTo(c.dx - h * 0.40, c.dy)
    ..lineTo(c.dx - h * 0.16, c.dy)
    ..lineTo(c.dx - h * 0.07, c.dy - h * 0.24)
    ..lineTo(c.dx + h * 0.04, c.dy + h * 0.24)
    ..lineTo(c.dx + h * 0.12, c.dy - h * 0.08)
    ..lineTo(c.dx + h * 0.17, c.dy)
    ..lineTo(c.dx + h * 0.40, c.dy);
}

/// Bubble and heart inside a square of [extent], using the middle
/// [fraction] of it.
void _paintMark(
  Canvas canvas,
  double extent, {
  required double fraction,
  required Color bubble,
  Color? heart,
}) {
  final size = extent * fraction;
  final offset = Offset((extent - size) / 2, (extent - size * 0.98) / 2);
  final bubblePath = _bubble(size, offset);
  // The heart fills the bubble's body (above the tail), leaving only a
  // thin white edge: measured from its real outline, not guessed.
  final unit = _heartPath(Offset.zero, 1).getBounds();
  final margin = size * _heartMargin;
  final bodyHeight = size * 0.74;
  final heartSize = math.min(
    (size - 2 * margin) / unit.width,
    (bodyHeight - 2 * margin) / unit.height,
  );
  final bodyCentre = Offset(offset.dx + size / 2, offset.dy + bodyHeight / 2);
  final heartCentre = bodyCentre - unit.center * heartSize;
  final heartPath = _heartPath(heartCentre, heartSize);
  final pulse = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * 0.05
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  if (heart == null) {
    // Silhouette: the heart is cut out of the bubble.
    canvas.drawPath(
      Path.combine(PathOperation.difference, bubblePath, heartPath),
      Paint()..color = bubble,
    );
    // The pulse inside the cut-out heart, in the bubble's colour.
    canvas.save();
    canvas.clipPath(heartPath);
    canvas.drawPath(_pulsePath(heartCentre, heartSize), pulse..color = bubble);
    canvas.restore();
  } else {
    canvas.drawPath(bubblePath, Paint()..color = bubble);
    canvas.drawPath(heartPath, Paint()..color = heart);
    canvas.drawPath(
      _pulsePath(heartCentre, heartSize),
      pulse
        ..color = _pulse
        ..strokeWidth = size * 0.036,
    );
  }
}

Future<void> _write(
  String path,
  int pixels,
  void Function(Canvas canvas, double extent) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas, pixels.toDouble());
  final image = await recorder.endRecording().toImage(pixels, pixels);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void main() {
  test('generate icons', () async {
    await TestWidgetsFlutterBinding.ensureInitialized().runAsync(() async {
      for (final MapEntry(key: density, value: scale) in _densities.entries) {
        // Classic launcher icon (48 dp): rounded square with the gradient.
        await _write(
          '$_res/mipmap-$density/ic_launcher.png',
          (48 * scale).round(),
          (canvas, extent) {
            final rect = Rect.fromLTWH(0, 0, extent, extent);
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(extent * 0.22)),
              Paint()
                ..shader = const LinearGradient(
                  colors: _gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(rect),
            );
            _paintMark(
              canvas,
              extent,
              fraction: 0.68,
              bubble: Colors.white,
              heart: _heart,
            );
          },
        );
        // Adaptive foreground (108 dp; the visible part is the middle
        // 72 dp, so the mark stays inside the safe zone).
        await _write(
          '$_res/mipmap-$density/ic_launcher_foreground.png',
          (108 * scale).round(),
          (canvas, extent) => _paintMark(
            canvas,
            extent,
            fraction: 0.46,
            bubble: Colors.white,
            heart: _heart,
          ),
        );
        // Themed (monochrome) icon for Android 13+.
        await _write(
          '$_res/mipmap-$density/ic_launcher_monochrome.png',
          (108 * scale).round(),
          (canvas, extent) =>
              _paintMark(canvas, extent, fraction: 0.46, bubble: Colors.white),
        );
        // Notification icon (24 dp white silhouette).
        await _write(
          '$_res/drawable-$density/ic_stat_notify.png',
          (24 * scale).round(),
          (canvas, extent) =>
              _paintMark(canvas, extent, fraction: 0.86, bubble: Colors.white),
        );
      }
    });
  });
}
