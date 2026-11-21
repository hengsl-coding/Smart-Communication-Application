import 'dart:io';
import 'dart:typed_data';

import 'package:record/record.dart';

/// Gateway to the microphone for voice messages (record package). Records
/// AAC in an .m4a file, mono at a low bit rate, so a two-minute message
/// stays under the 500 KB attachment limit. The plugin is created on first
/// use, so starting the app (and widget tests) never touches it.
class AudioRecorderExternal {
  AudioRecorderExternal();

  AudioRecorder? _recorder;
  String? _path;

  AudioRecorder get _instance => _recorder ??= AudioRecorder();

  /// Asks for microphone permission if needed; `false` when refused.
  Future<bool> hasPermission() => _instance.hasPermission();

  /// Starts recording to a new file in the app's temporary folder.
  Future<void> start() async {
    final folder = Directory('${Directory.systemTemp.path}/voice_messages');
    await folder.create(recursive: true);
    final path = '${folder.path}/${DateTime.now().millisecondsSinceEpoch}.m4a';
    _path = path;
    await _instance.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 24000,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
  }

  /// Stops and returns the recording; the file is deleted afterwards.
  Future<Uint8List?> stop() async {
    final path = await _recorder?.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    await file.delete();
    return bytes;
  }

  /// How loud the microphone is right now, from 0 (silent) to 1 (loud);
  /// `null` when nothing is recording. Drives the sound bars.
  Future<double?> level() async {
    final recorder = _recorder;
    if (recorder == null || _path == null) return null;
    final decibels = (await recorder.getAmplitude()).current;
    if (decibels.isNaN) return 0;
    // Speech is roughly -50 dBFS (quiet) to 0 dBFS (loud).
    return ((decibels + 50) / 50).clamp(0.0, 1.0);
  }

  /// Stops without keeping anything.
  Future<void> cancel() async {
    _path = null;
    await _recorder?.cancel();
  }
}
