// Generates the Android launcher, adaptive, themed and notification icons.
//
//   flutter test tool/generate_icons_test.dart
//
// The icon is drawn in code (a white speech bubble on the app's
// indigo-to-blue gradient; inside it, a family member and an elderly person
// with a walking stick stand behind a heart with a heartbeat line:
// PulseChat, communication and care between them), so every size is sharp
// and the design can be changed in one place. The notification and themed
// icons are white silhouettes of the same logo (bubble, people and heart).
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

/// The two people behind the heart: the app's navy.
const _people = Color(0xFF1A2B4A);

/// A family member (left) and an elderly person with a walking stick
/// (right), in the bubble's body [body], standing behind the heart.
Path _peoplePath(Rect body) {
  final w = body.width;
  final h = body.height;
  Offset at(double x, double y) => body.topLeft.translate(w * x, h * y);
  final path = Path();

  // The family member: a round head and rounded shoulders.
  path.addOval(Rect.fromCircle(center: at(0.30, 0.27), radius: w * 0.088));
  path.addRRect(
    RRect.fromRectAndCorners(
      Rect.fromPoints(at(0.165, 0.44), at(0.435, 1.05)),
      topLeft: Radius.circular(w * 0.12),
      topRight: Radius.circular(w * 0.12),
    ),
  );

  // The elderly person: lower, the back rounded and the head forward,
  // towards the stick in their right hand.
  path.addOval(Rect.fromCircle(center: at(0.715, 0.375), radius: w * 0.08));
  path.addPath(
    Path()
      ..moveTo(at(0.555, 1.05).dx, at(0.555, 1.05).dy)
      ..lineTo(at(0.55, 0.72).dx, at(0.55, 0.72).dy)
      // The rounded back.
      ..cubicTo(
        at(0.545, 0.52).dx,
        at(0.545, 0.52).dy,
        at(0.62, 0.47).dx,
        at(0.62, 0.47).dy,
        at(0.70, 0.50).dx,
        at(0.70, 0.50).dy,
      )
      ..quadraticBezierTo(
        at(0.80, 0.53).dx,
        at(0.80, 0.53).dy,
        at(0.81, 0.66).dx,
        at(0.81, 0.66).dy,
      )
      ..lineTo(at(0.79, 1.05).dx, at(0.79, 1.05).dy)
      ..close(),
    Offset.zero,
  );
  return path;
}

/// The walking stick, with its hooked handle, beside the elderly person.
Path _stickPath(Rect body) {
  final w = body.width;
  final h = body.height;
  Offset at(double x, double y) => body.topLeft.translate(w * x, h * y);
  return Path()
    // The arm reaching to the handle.
    ..moveTo(at(0.79, 0.62).dx, at(0.79, 0.62).dy)
    ..lineTo(at(0.885, 0.66).dx, at(0.885, 0.66).dy)
    // The handle's hook, then the stick down to the ground.
    ..moveTo(at(0.845, 0.66).dx, at(0.845, 0.66).dy)
    ..quadraticBezierTo(
      at(0.855, 0.58).dx,
      at(0.855, 0.58).dy,
      at(0.895, 0.60).dx,
      at(0.895, 0.60).dy,
    )
    ..quadraticBezierTo(
      at(0.915, 0.62).dx,
      at(0.915, 0.62).dy,
      at(0.905, 0.68).dx,
      at(0.905, 0.68).dy,
    )
    ..lineTo(at(0.905, 1.05).dx, at(0.905, 1.05).dy);
}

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
  bool people = false,
}) {
  final size = extent * fraction;
  final offset = Offset((extent - size) / 2, (extent - size * 0.98) / 2);
  final bubblePath = _bubble(size, offset);
  // The heart fills the bubble's body (above the tail), leaving only a
  // thin white edge: measured from its real outline, not guessed.
  final unit = _heartPath(Offset.zero, 1).getBounds();
  final margin = size * _heartMargin;
  final bodyHeight = size * 0.74;
  final body = Rect.fromLTWH(offset.dx, offset.dy, size, bodyHeight);
  // With the two people, the heart is smaller and lower, in front of them.
  final heartSize = people
      ? size * 0.40 / unit.width
      : math.min(
          (size - 2 * margin) / unit.width,
          (bodyHeight - 2 * margin) / unit.height,
        );
  final bodyCentre = people
      ? Offset(offset.dx + size / 2, offset.dy + bodyHeight * 0.66)
      : Offset(offset.dx + size / 2, offset.dy + bodyHeight / 2);
  final heartCentre = bodyCentre - unit.center * heartSize;
  final heartPath = _heartPath(heartCentre, heartSize);
  final pulse = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * 0.05
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  if (heart == null && people) {
    // Silhouette of the full logo (notification and themed icons): the
    // white bubble with the two people cut out of it, the heart in white
    // in front of them with a gap around it, and the pulse cut out of the
    // heart. Cut-outs use BlendMode.clear on a layer, so they are
    // transparent, as Android expects of a notification icon.
    final clear = Paint()..blendMode = BlendMode.clear;
    final full = Rect.fromLTWH(0, 0, extent, extent);
    canvas.saveLayer(full, Paint());
    canvas.drawPath(bubblePath, Paint()..color = bubble);
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        body.deflate(size * 0.035),
        Radius.circular(size * 0.19),
      ),
    );
    canvas.drawPath(_peoplePath(body), clear);
    canvas.drawPath(
      _stickPath(body),
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.04
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
    // The gap between the heart and the people (half the stroke shows
    // outside the heart).
    canvas.drawPath(
      heartPath,
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.10
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(heartPath, Paint()..color = bubble);
    canvas.save();
    canvas.clipPath(heartPath);
    canvas.drawPath(
      _pulsePath(heartCentre, heartSize),
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.05
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
    canvas.restore();
  } else if (heart == null) {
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
    if (people) {
      // The two people inside the bubble (kept within its rounded body),
      // behind the heart.
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(
          body.deflate(size * 0.035),
          Radius.circular(size * 0.19),
        ),
      );
      canvas.drawPath(_peoplePath(body), Paint()..color = _people);
      canvas.drawPath(
        _stickPath(body),
        Paint()
          ..color = _people
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * 0.032
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
      // A white edge sets the heart apart from the people behind it.
      canvas.drawPath(
        heartPath,
        Paint()
          ..color = bubble
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * 0.045
          ..strokeJoin = StrokeJoin.round,
      );
    }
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
      final preview = Platform.environment['ICON_PREVIEW'];
      if (preview != null) {
        await _write(preview, 512, (canvas, extent) {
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
            fraction: 0.74,
            bubble: Colors.white,
            heart: _heart,
            people: true,
          );
        });
        return;
      }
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
              fraction: 0.74,
              bubble: Colors.white,
              heart: _heart,
              people: true,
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
            fraction: 0.50,
            bubble: Colors.white,
            heart: _heart,
            people: true,
          ),
        );
        // Themed (monochrome) icon for Android 13+.
        await _write(
          '$_res/mipmap-$density/ic_launcher_monochrome.png',
          (108 * scale).round(),
          (canvas, extent) => _paintMark(
            canvas,
            extent,
            fraction: 0.50,
            bubble: Colors.white,
            people: true,
          ),
        );
        // Notification icon (24 dp white silhouette).
        await _write(
          '$_res/drawable-$density/ic_stat_notify.png',
          (24 * scale).round(),
          (canvas, extent) => _paintMark(
            canvas,
            extent,
            fraction: 0.92,
            bubble: Colors.white,
            people: true,
          ),
        );
      }
    });
  });
}
