import 'dart:typed_data';

import '../../../External_services/Audio Player/ap.dart';
import '../../../External_services/Audio Recorder/ar.dart';

/// Recording and playing voice messages in a conversation. ViewModels use
/// this service instead of the gateways, like every other platform
/// feature. A gateway left out (`null`) is reported as unavailable.
class VoiceMessageService {
  const VoiceMessageService({this.recorder, this.player});

  /// The longest voice message; recording stops and sends at this length.
  static const Duration maxLength = Duration(minutes: 2);

  /// Shorter recordings (a tap by mistake) are not sent.
  static const Duration minLength = Duration(seconds: 1);

  final AudioRecorderExternal? recorder;
  final AudioPlayerExternal? player;

  bool get canRecord => recorder != null;
  bool get canPlay => player != null;

  /// Starts recording; `false` when the microphone permission is refused.
  Future<bool> startRecording() async {
    final recorder = this.recorder;
    if (recorder == null || !await recorder.hasPermission()) return false;
    await recorder.start();
    return true;
  }

  /// Stops and returns the recording (`null` if there is none).
  Future<Uint8List?> stopRecording() async => recorder?.stop();

  Future<void> cancelRecording() async => recorder?.cancel();

  /// How loud the recording is now (0 to 1); `null` when unknown.
  Future<double?> level() async => recorder?.level();

  Future<void> play(
    Uint8List bytes, {
    required void Function(Duration position) onPosition,
    required void Function() onComplete,
  }) async =>
      player?.play(bytes, onPosition: onPosition, onComplete: onComplete);

  Future<void> pause() async => player?.pause();

  Future<void> resume() async => player?.resume();

  Future<void> stopPlayback() async => player?.stop();
}
