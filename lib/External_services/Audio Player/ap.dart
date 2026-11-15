import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Gateway to the phone's audio player for voice messages (audioplayers).
/// Plays a recording straight from its bytes. The plugin is created on
/// first use, so starting the app (and widget tests) never touches it.
class AudioPlayerExternal {
  AudioPlayerExternal();

  AudioPlayer? _player;
  StreamSubscription<Duration>? _positions;
  StreamSubscription<void>? _completions;

  /// Plays [bytes] from the start. [onPosition] reports progress and
  /// [onComplete] runs when it reaches the end.
  Future<void> play(
    Uint8List bytes, {
    required void Function(Duration position) onPosition,
    required void Function() onComplete,
  }) async {
    final player = _player ??= AudioPlayer();
    await _positions?.cancel();
    await _completions?.cancel();
    _positions = player.onPositionChanged.listen(onPosition);
    _completions = player.onPlayerComplete.listen((_) => onComplete());
    await player.play(BytesSource(bytes));
  }

  Future<void> pause() async => _player?.pause();

  Future<void> resume() async => _player?.resume();

  Future<void> stop() async {
    await _positions?.cancel();
    await _completions?.cancel();
    _positions = null;
    _completions = null;
    await _player?.stop();
  }
}
