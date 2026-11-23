import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why speech could not be turned into text (Heng Siang Lun, UC-01 E1 –
/// E3).
enum SpeechFailure {
  /// Microphone permission refused (M3).
  permissionDenied,

  /// Speech heard but not recognised (M4).
  unclear,

  /// The microphone could not record (M5).
  captureFailed,

  /// The phone's speech recognition service is not available (M6).
  unavailable,

  /// Nothing was said during the listening period (M7).
  noSpeech,
}

/// One update from the recogniser: words so far, the final words, a
/// failure, or listening having stopped.
class SpeechEvent {
  const SpeechEvent.words(this.text, {required this.isFinal})
    : failure = null,
      stopped = false;

  const SpeechEvent.failed(this.failure)
    : text = '',
      isFinal = true,
      stopped = true;

  const SpeechEvent.stopped()
    : text = '',
      isFinal = false,
      failure = null,
      stopped = true;

  final String text;
  final bool isFinal;
  final SpeechFailure? failure;
  final bool stopped;
}

/// Gateway to the phone's speech recognition (speech_to_text). Listening
/// only starts when the user taps the microphone (UC-01 C3); nothing listens
/// in the background.
class SpeechRecognitionExternal {
  final SpeechToText _speech = SpeechToText();
  final StreamController<SpeechEvent> _events =
      StreamController<SpeechEvent>.broadcast();
  bool _available = false;

  Stream<SpeechEvent> get events => _events.stream;

  Future<bool> get hasPermission async {
    try {
      return await _speech.hasPermission;
    } catch (_) {
      return false;
    }
  }

  /// Prepares recognition, asking for the microphone permission the first
  /// time. Returns `false` when it cannot be used.
  Future<bool> initialise() async {
    if (_available) return true;
    try {
      _available = await _speech.initialize(
        onError: _onError,
        onStatus: (status) {
          if (status == SpeechToText.notListeningStatus ||
              status == SpeechToText.doneStatus) {
            _events.add(const SpeechEvent.stopped());
          }
        },
      );
    } catch (e) {
      debugPrint('Speech recognition unavailable: $e');
      _available = false;
    }
    return _available;
  }

  /// Listens once, up to [listenFor], stopping after [pauseFor] of silence
  /// (5 seconds: time to start speaking after "Hi Po" opens the page, and
  /// for an older user's pauses; 3 seconds often ended before they spoke).
  Future<void> listen({
    required String localeId,
    Duration listenFor = const Duration(seconds: 20),
    Duration pauseFor = const Duration(seconds: 5),
  }) => _speech.listen(
    onResult: (SpeechRecognitionResult result) => _events.add(
      SpeechEvent.words(result.recognizedWords, isFinal: result.finalResult),
    ),
    listenOptions: SpeechListenOptions(
      localeId: localeId,
      listenFor: listenFor,
      pauseFor: pauseFor,
      partialResults: true,
      cancelOnError: true,
    ),
  );

  Future<void> stop() => _speech.stop();

  Future<void> cancel() => _speech.cancel();

  void _onError(SpeechRecognitionError error) {
    _events.add(SpeechEvent.failed(failureFor(error.errorMsg)));
  }

  /// Maps the Android recogniser's error codes to [SpeechFailure].
  static SpeechFailure failureFor(String errorMsg) => switch (errorMsg) {
    'error_no_match' => SpeechFailure.unclear,
    'error_speech_timeout' => SpeechFailure.noSpeech,
    'error_permission' ||
    'error_insufficient_permissions' => SpeechFailure.permissionDenied,
    'error_audio' || 'error_audio_error' => SpeechFailure.captureFailed,
    _ => SpeechFailure.unavailable,
  };
}
