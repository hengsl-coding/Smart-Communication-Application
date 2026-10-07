import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/service/Speech To Text Service/speech_to_text.dart';

export '../../../Data_layer/service/Speech To Text Service/speech_to_text.dart'
    show SpeechFailure;

enum SpeechInputState { idle, starting, listening }

/// Speech-to-Text processing (Heng Siang Lun, UC-01, FR1.1 – FR1.6): the
/// microphone button, the words as they are recognised, and the result or
/// the retry message (M1 – M7).
class SpeechInputViewModel extends ChangeNotifier {
  SpeechInputViewModel(this._speech, this._languageCode) {
    _subscription = _speech.events.listen(_onEvent);
  }

  final SpeechToTextService _speech;
  final String Function() _languageCode;
  late final StreamSubscription<SpeechEvent> _subscription;

  SpeechInputState _state = SpeechInputState.idle;
  String _words = '';
  SpeechFailure? _failure;
  bool _recognised = false;
  void Function(String text)? _onRecognised;

  SpeechInputState get state => _state;
  bool get isListening => _state != SpeechInputState.idle;

  /// Words recognised so far, shown while listening (FR1.5).
  String get words => _words;

  /// The last failure, for the retry message (FR1.6).
  SpeechFailure? get failure => _failure;

  /// `true` right after a successful recognition (M1).
  bool get recognised => _recognised;

  /// Clears the last result or retry message when another screen starts
  /// using speech input. Called before that screen first builds, so
  /// listeners are not notified.
  void clearResult() {
    if (isListening) return;
    _words = '';
    _failure = null;
    _recognised = false;
  }

  /// Starts listening; [onRecognised] gets the final text.
  Future<void> start(void Function(String text) onRecognised) async {
    if (isListening) return;
    _onRecognised = onRecognised;
    _words = '';
    _failure = null;
    _recognised = false;
    _state = SpeechInputState.starting;
    notifyListeners();
    final available = await _speech.initialise();
    if (!available) {
      _failure = await _speech.hasPermission
          ? SpeechFailure.unavailable
          : SpeechFailure.permissionDenied;
      _state = SpeechInputState.idle;
      notifyListeners();
      return;
    }
    try {
      await _speech.listen(_languageCode());
      _state = SpeechInputState.listening;
    } catch (e) {
      debugPrint('Listening failed: $e');
      _failure = SpeechFailure.captureFailed;
      _state = SpeechInputState.idle;
    }
    notifyListeners();
  }

  /// Stops listening; words heard so far are still processed.
  Future<void> stop() => _speech.stop();

  void clearMessage() {
    if (_failure == null && !_recognised) return;
    _failure = null;
    _recognised = false;
    notifyListeners();
  }

  void _onEvent(SpeechEvent event) {
    if (_state == SpeechInputState.idle && !event.stopped) return;
    if (event.failure != null) {
      _finish(failure: event.failure);
      return;
    }
    if (event.stopped) {
      // Stopped without a final result: use the words heard, if any.
      if (_state != SpeechInputState.idle) {
        _words.trim().isEmpty
            ? _finish(failure: SpeechFailure.noSpeech)
            : _finish(text: _words);
      }
      return;
    }
    _words = event.text;
    if (event.isFinal) {
      _words.trim().isEmpty
          ? _finish(failure: SpeechFailure.noSpeech)
          : _finish(text: _words);
    } else {
      notifyListeners();
    }
  }

  void _finish({String? text, SpeechFailure? failure}) {
    if (_state == SpeechInputState.idle) return;
    _state = SpeechInputState.idle;
    _failure = failure;
    _recognised = text != null;
    notifyListeners();
    if (text != null) _onRecognised?.call(text.trim());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
