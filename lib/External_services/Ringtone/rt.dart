import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Gateway to the ring heard while a call comes in: a classic "ring-ring"
/// made by the app itself (no sound file to license), looped through
/// audioplayers on the phone's ringtone volume, so it follows the phone's
/// ring and silent settings.
class RingtoneExternal {
  AudioPlayer? _player;
  static Uint8List? _tone;

  Future<void> ring() async {
    // Created on first use, so tests never touch the plugin.
    final player = _player ??= AudioPlayer();
    try {
      await player.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.notificationRingtone,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
        ),
      );
    } catch (_) {
      // Plays on the media volume instead.
    }
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(BytesSource(_tone ??= _ringTone()));
  }

  Future<void> stop() async {
    await _player?.stop();
  }

  /// Two short rings and a pause (three seconds, looped), as a 16 kHz
  /// 16-bit mono WAV.
  static Uint8List _ringTone() {
    const rate = 16000;
    const pattern = [(0.4, true), (0.2, false), (0.4, true), (2.0, false)];
    final samples = <int>[];
    for (final (seconds, on) in pattern) {
      final count = (seconds * rate).round();
      for (var i = 0; i < count; i++) {
        if (!on) {
          samples.add(0);
          continue;
        }
        final t = i / rate;
        // Short fade in and out, so the ring does not click.
        final edge = math.min(1.0, math.min(i, count - i) / (0.01 * rate));
        final wave =
            0.35 * math.sin(2 * math.pi * 440 * t) +
            0.35 * math.sin(2 * math.pi * 480 * t);
        samples.add((wave * edge * 32767).round().clamp(-32768, 32767));
      }
    }
    final data = ByteData(44 + samples.length * 2);
    void text(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        data.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    text(0, 'RIFF');
    data.setUint32(4, 36 + samples.length * 2, Endian.little);
    text(8, 'WAVE');
    text(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little); // PCM
    data.setUint16(22, 1, Endian.little); // mono
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    text(36, 'data');
    data.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return data.buffer.asUint8List();
  }
}
