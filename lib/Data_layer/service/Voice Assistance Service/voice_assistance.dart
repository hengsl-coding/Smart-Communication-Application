import 'dart:async';

import '../../../External_services/Text To Speech/tts.dart';

/// Spoken-content priority (Chapter 3, Table 3.1.5.1). A lower [rank] is
/// more important and interrupts anything less important that is speaking.
enum SpeechPriority {
  emergency(1),
  safeZone(2),
  scamWarning(3),
  reminder(4),
  message(5),
  normal(6);

  const SpeechPriority(this.rank);

  final int rank;
}

class SpeechRequest {
  const SpeechRequest(this.text, this.priority);

  final String text;
  final SpeechPriority priority;
}

/// Speaks application content through the device Text-to-Speech engine,
/// one item at a time, in priority order:
/// - a more important item stops the current one and is spoken immediately;
/// - an equal or less important item waits in the queue;
/// - the last spoken item can be replayed.
class VoiceAssistanceService {
  final TextToSpeechExternal textToSpeechExternal;

  VoiceAssistanceService(this.textToSpeechExternal);

  static const Map<String, String> _voiceLanguageTags = {
    'en': 'en-US',
    'ms': 'ms-MY',
  };
  static const String _fallbackLanguageTag = 'en-US';

  final List<SpeechRequest> _queue = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();
  SpeechRequest? _current;
  SpeechRequest? _lastSpoken;
  bool _isDraining = false;
  bool _isUnavailable = false;

  /// Pause before the one retry of a failed phrase.
  static const retryDelay = Duration(milliseconds: 500);

  /// Emits whenever speaking state changes.
  Stream<void> get changes => _changes.stream;

  SpeechRequest? get current => _current;
  bool get isSpeaking => _current != null;
  bool get canReplay => (_current ?? _lastSpoken) != null;

  /// `true` after the engine failed to speak; cleared by the next success.
  bool get isUnavailable => _isUnavailable;

  /// Uses the voice for [languageCode] (`en` or `ms`), falling back to
  /// English when the device has no voice for it. Returns `false` when no
  /// supported voice exists at all.
  Future<bool> setLanguage(String languageCode) async {
    final tag = _voiceLanguageTags[languageCode] ?? _fallbackLanguageTag;
    if (await textToSpeechExternal.setLanguage(tag)) return true;
    if (tag != _fallbackLanguageTag &&
        await textToSpeechExternal.setLanguage(_fallbackLanguageTag)) {
      return true;
    }
    _setUnavailable(true);
    return false;
  }

  Future<void> setSpeechRate(double rate) =>
      textToSpeechExternal.setSpeechRate(rate);

  void speak(String text, {SpeechPriority priority = SpeechPriority.normal}) {
    if (text.trim().isEmpty) return;
    final request = SpeechRequest(text, priority);
    final index = _queue.indexWhere((r) => r.priority.rank > priority.rank);
    _queue.insert(index == -1 ? _queue.length : index, request);

    final current = _current;
    if (current != null && priority.rank < current.priority.rank) {
      // The interrupted item is dropped; the user can replay it.
      textToSpeechExternal.stop();
    }
    _drain();
  }

  /// Stops the current speech and clears anything waiting.
  Future<void> stop() async {
    _queue.clear();
    // Hide "Speaking…" at once, whatever the engine does.
    if (_current != null) {
      _lastSpoken = _current;
      _current = null;
      _changes.add(null);
    }
    await textToSpeechExternal.stop();
  }

  /// Another account signed in: what was said, or is waiting to be said,
  /// for the previous one is dropped, so it can never be replayed.
  Future<void> forget() async {
    await stop();
    _lastSpoken = null;
    _changes.add(null);
  }

  /// Speaks the current or most recent item again from the start.
  Future<void> replay() async {
    final request = _current ?? _lastSpoken;
    if (request == null) return;
    await stop();
    speak(request.text, priority: request.priority);
  }

  Future<void> _drain() async {
    if (_isDraining) return;
    _isDraining = true;
    while (_queue.isNotEmpty) {
      final request = _queue.removeAt(0);
      _current = request;
      _changes.add(null);
      var result = await textToSpeechExternal.speak(request.text);
      if (result == SpeakResult.failed) {
        // The engine may still be starting (e.g. just after the phone
        // boots): try once more before reporting voice as unavailable.
        await Future<void>.delayed(retryDelay);
        result = await textToSpeechExternal.speak(request.text);
      }
      _setUnavailable(result == SpeakResult.failed);
      _lastSpoken = request;
      _current = null;
    }
    _isDraining = false;
    _changes.add(null);
  }

  void _setUnavailable(bool value) {
    if (_isUnavailable == value) return;
    _isUnavailable = value;
    _changes.add(null);
  }
}
