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
  SpeechInputViewModel(
    this._speech,
    this._languageCode, {
    this.keepListeningFor = Duration.zero,
    this.maxListening = const Duration(seconds: 60),
  }) {
    _subscription = _speech.events.listen(_onEvent);
  }

  final SpeechToTextService _speech;
  final String Function() _languageCode;
  late final StreamSubscription<SpeechEvent> _subscription;

  /// Android's recogniser stops after only a second or two of silence, so
  /// an older user who pauses to think was cut off. After it stops, it
  /// listens again for this long; new words are added to what was said
  /// before. Only a longer silence (or Stop, or [maxListening]) ends it.
  /// [Duration.zero]: ends when the recogniser stops.
  final Duration keepListeningFor;

  /// The most one recording can last.
  final Duration maxListening;

  /// Words of the parts already finished (before a pause).
  String _said = '';

  /// The user pressed Stop: what was said is used, nothing more is heard.
  bool _stopRequested = false;

  /// Listening again after a pause: the old part's "stopped" is ignored.
  bool _restarting = false;
  Timer? _silence;
  final Stopwatch _elapsed = Stopwatch();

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
    _said = '';
    _stopRequested = false;
    _restarting = false;
    _silence?.cancel();
    _elapsed
      ..reset()
      ..start();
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
  Future<void> stop() async {
    _stopRequested = true;
    // Waiting through a pause: nothing more is coming, so it ends now.
    if (_restarting || _silence != null) {
      _silence?.cancel();
      _silence = null;
      unawaited(_speech.cancel());
      _endWithSaid();
      return;
    }
    await _speech.stop();
  }

  static String _join(String a, String b) =>
      [a.trim(), b.trim()].where((s) => s.isNotEmpty).join(' ');

  /// One part ended with [words]: keep listening after the pause, or end.
  void _partEnded(String words) {
    _said = _join(_said, words);
    _words = _said;
    if (keepListeningFor == Duration.zero ||
        _stopRequested ||
        _said.isEmpty ||
        _elapsed.elapsed >= maxListening) {
      _endWithSaid();
      return;
    }
    notifyListeners();
    // Listen again: if nothing more is said for [keepListeningFor], what
    // was said is used.
    _restarting = true;
    _silence?.cancel();
    _silence = Timer(keepListeningFor, () {
      _silence = null;
      unawaited(_speech.cancel());
      _endWithSaid();
    });
    unawaited(_listenAgain());
  }

  Future<void> _listenAgain() async {
    // Lets the recogniser finish the previous part first.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_state == SpeechInputState.idle || !_restarting) return;
    try {
      await _speech.listen(_languageCode());
    } catch (e) {
      debugPrint('Listening again failed: $e');
      _endWithSaid();
      return;
    }
    _restarting = false;
  }

  void _endWithSaid() {
    _silence?.cancel();
    _silence = null;
    _restarting = false;
    _said.trim().isEmpty
        ? _finish(failure: SpeechFailure.noSpeech)
        : _finish(text: _said);
  }

  void clearMessage() {
    if (_failure == null && !_recognised) return;
    _failure = null;
    _recognised = false;
    notifyListeners();
  }

  /// Words of the part being heard now (not yet added to [_said]).
  String _current = '';

  void _onEvent(SpeechEvent event) {
    if (_state == SpeechInputState.idle && !event.stopped) return;
    if (event.failure != null) {
      // Something was said before this part: it is used, not lost.
      if (_said.isNotEmpty || _current.trim().isNotEmpty) {
        _said = _join(_said, _current);
        _current = '';
        _endWithSaid();
      } else {
        _finish(failure: event.failure);
      }
      return;
    }
    if (event.stopped) {
      // The previous part's own "stopped" while listening again: ignored.
      if (_restarting || _state == SpeechInputState.idle) return;
      // Stopped without a final result: the words heard, if any.
      final words = _current;
      _current = '';
      _partEnded(words);
      return;
    }
    // New words: the pause is over.
    if (event.text.trim().isNotEmpty) {
      _silence?.cancel();
      _silence = null;
    }
    _current = event.text;
    _words = _join(_said, _current);
    if (event.isFinal) {
      final words = _current;
      _current = '';
      _partEnded(words);
    } else {
      notifyListeners();
    }
  }

  void _finish({String? text, SpeechFailure? failure}) {
    if (_state == SpeechInputState.idle) return;
    _silence?.cancel();
    _silence = null;
    _restarting = false;
    _current = '';
    _elapsed.stop();
    _state = SpeechInputState.idle;
    _failure = failure;
    _recognised = text != null;
    notifyListeners();
    if (text != null) _onRecognised?.call(text.trim());
  }

  @override
  void dispose() {
    _silence?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
