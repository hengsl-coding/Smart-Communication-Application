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

  /// Longest time [text] could take to say (slow speech, plus a margin).
  /// Some engines never report that they finished (e.g. after the speech
  /// engine was restarted); the phrase then counts as finished after this.
  static Duration maxDurationFor(String text) =>
      Duration(milliseconds: (4000 + text.length * 120).clamp(4000, 120000));

  /// Speaks [text] and completes when it finishes, is stopped or fails.
  Future<SpeakResult> speak(String text) async {
    await _ensureInitialised();
    _finish(SpeakResult.cancelled);
    final completer = Completer<SpeakResult>();
    _current = completer;
    final started = await _tts.speak(text);
    if (started != 1) _finish(SpeakResult.failed);
    return completer.future.timeout(
      maxDurationFor(text),
      onTimeout: () {
        if (identical(_current, completer)) _current = null;
        return SpeakResult.completed;
      },
    );
  }

  /// Stops speaking. The app treats speech as stopped straight away, even if
  /// the engine is slow to confirm.
  Future<void> stop() async {
    _finish(SpeakResult.cancelled);
    await _ensureInitialised();
    try {
      await _tts.stop().timeout(const Duration(seconds: 2));
    } catch (_) {
      // Nothing more to do: the app already shows speech as stopped.
    }
  }

  void _finish(SpeakResult result) {
    final completer = _current;
    _current = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }
}
