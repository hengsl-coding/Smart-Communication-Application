import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

/// Outcome of one [TextToSpeechExternal.speak] call.
enum SpeakResult { completed, cancelled, failed }

/// Gateway to the device Text-to-Speech engine (flutter_tts). Speech is
/// generated on the device, so no text is sent to a cloud service.
class TextToSpeechExternal {
  late final FlutterTts _tts = FlutterTts();
  bool _isInitialised = false;
  Completer<SpeakResult>? _current;

  Future<void> _ensureInitialised() async {
    if (_isInitialised) return;
    _isInitialised = true;
    _tts.setCompletionHandler(() => _finish(SpeakResult.completed));
    _tts.setCancelHandler(() => _finish(SpeakResult.cancelled));
    _tts.setErrorHandler((_) => _finish(SpeakResult.failed));
    await _tts.awaitSpeakCompletion(false);
  }

  /// Selects a BCP-47 voice language such as `en-US` or `ms-MY`. Returns
  /// `false` when the device engine has no voice for it.
  Future<bool> setLanguage(String languageTag) async {
    await _ensureInitialised();
    final available = await _tts.isLanguageAvailable(languageTag);
    if (available != true) return false;
    return await _tts.setLanguage(languageTag) == 1;
  }

  /// 0.5 is the engine's normal speed on Android.
  Future<void> setSpeechRate(double rate) async {
    await _ensureInitialised();
    await _tts.setSpeechRate(rate);
  }

  /// Speaks [text] and completes when it finishes, is stopped or fails.
  Future<SpeakResult> speak(String text) async {
    await _ensureInitialised();
    _finish(SpeakResult.cancelled);
    final completer = Completer<SpeakResult>();
    _current = completer;
    final started = await _tts.speak(text);
    if (started != 1) _finish(SpeakResult.failed);
    return completer.future;
  }

  Future<void> stop() async {
    await _ensureInitialised();
    await _tts.stop();
    _finish(SpeakResult.cancelled);
  }

  void _finish(SpeakResult result) {
    final completer = _current;
    _current = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }
}
