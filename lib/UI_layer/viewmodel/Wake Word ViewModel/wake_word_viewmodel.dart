import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Permission Service/permission.dart';
import '../../../Data_layer/service/Wake Word Service/wake_word.dart';

/// "Hi Po" (recognised on the phone by Vosk): while the app is open, a
/// user who switched it on can say "Hi Po" and then their request; the AI
/// Assistant opens and listens (the elderly user's, or the caregiver's
/// plain chat).
///
/// It listens only while the app is on screen, never in the background, and
/// pauses whenever something else uses the microphone (speaking to type,
/// recording a voice message). Off until the user turns it on.
/// What "Hi Po" is doing now, shown under its switch.
enum WakeWordStatus {
  off,
  listening,
  starting,
  appHidden,
  chatOrCall,
  speechToText,
  failed,
}

class WakeWordViewModel extends ChangeNotifier {
  WakeWordViewModel(
    this._service,
    this._settings,
    this._permissions, {
    required this._userId,
  });

  final WakeWordService _service;
  final SettingsRepository _settings;
  final PermissionService _permissions;

  /// The signed-in user, or `null`.
  final String? Function() _userId;

  final StreamController<void> _wakeUps = StreamController<void>.broadcast();
  bool _available = false;
  bool _appVisible = true;
  bool _micBusy = false;
  bool _speechListening = false;
  bool _running = false;

  /// "Hi Po" was heard: the microphone is handed to the assistant, which
  /// starts listening for the request.
  bool _handingOver = false;
  Timer? _handOverTimeout;
  Future<void> _pending = Future.value();

  /// Each time "Hi Po" is heard.
  Stream<void> get wakeUps => _wakeUps.stream;

  /// Whether the app includes the wake-word model.
  bool get isAvailable => _available;

  bool get isEnabled {
    final userId = _userId();
    return userId != null && _settings.isWakeWordEnabled(userId);
  }

  /// Listening for "Hi Po" right now.
  bool get isListening => _running;

  /// The last reason "Hi Po" could not start (`null` when it started).
  String? _lastError;
  String? get lastError => _lastError;

  /// Whether it is listening and, if not, why.
  WakeWordStatus get status {
    if (!_available || !isEnabled) return WakeWordStatus.off;
    if (_running) return WakeWordStatus.listening;
    if (!_appVisible) return WakeWordStatus.appHidden;
    if (_micBusy) return WakeWordStatus.chatOrCall;
    if (_speechListening || _handingOver) return WakeWordStatus.speechToText;
    if (_lastError != null) return WakeWordStatus.failed;
    return WakeWordStatus.starting;
  }

  /// Tries to start again now (e.g. after it failed).
  void retry() {
    _lastError = null;
    notifyListeners();
    _sync();
  }

  Future<void> initialise() async {
    _available = await _service.isConfigured();
    notifyListeners();
    _sync();
  }

  /// Turns "Hi Po" on or off. `false` when the microphone is not allowed.
  Future<bool> setEnabled(bool enabled) async {
    final userId = _userId();
    if (userId == null || (enabled && !_available)) return false;
    if (enabled && !await _permissions.request(AppPermission.microphone)) {
      return false;
    }
    await _settings.setWakeWordEnabled(userId, enabled);
    notifyListeners();
    _sync();
    return true;
  }

  /// The app came to the screen or left it.
  void setAppVisible(bool visible) {
    _appVisible = visible;
    _sync();
  }

  /// Something else is using the microphone (a conversation, which can
  /// record voice messages).
  void setMicBusy(bool busy) {
    if (_micBusy == busy) return;
    _micBusy = busy;
    _sync();
  }

  /// Speech-to-text is listening (speaking to type, or the assistant
  /// listening for the request after "Hi Po").
  void setSpeechListening(bool listening) {
    if (_speechListening == listening) return;
    _speechListening = listening;
    // The assistant took the microphone: the hand-over is done.
    if (listening) _endHandOver();
    _sync();
  }

  /// "Hi Po": release the microphone first, then tell the app, so the
  /// assistant can listen for the request. Listening for "Hi Po" resumes
  /// when the assistant is done (or after a few seconds if it never starts).
  void _heard() {
    if (_handingOver) return;
    _handingOver = true;
    _handOverTimeout = Timer(const Duration(seconds: 8), () {
      _endHandOver();
      _sync();
    });
    _sync();
    _pending = _pending.then((_) => _wakeUps.add(null));
  }

  void _endHandOver() {
    _handingOver = false;
    _handOverTimeout?.cancel();
  }

  /// The signed-in user changed.
  void userChanged() {
    notifyListeners();
    _sync();
  }

  /// Starts or stops the engine to match the current state, one change at a
  /// time.
  void _sync() {
    _pending = _pending.then((_) async {
      final shouldRun =
          _available &&
          isEnabled &&
          _appVisible &&
          !_micBusy &&
          !_speechListening &&
          !_handingOver;
      if (shouldRun == _running) return;
      try {
        if (shouldRun) {
          await _service.start(
            _heard,
            onError: (message) => debugPrint('Hi Po: $message'),
          );
        } else {
          await _service.stop();
        }
        _running = shouldRun;
        if (shouldRun) _lastError = null;
      } catch (e) {
        debugPrint('Hi Po could not ${shouldRun ? 'start' : 'stop'}: $e');
        if (shouldRun) _lastError = '$e';
        _running = false;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _handOverTimeout?.cancel();
    unawaited(_service.stop());
    _wakeUps.close();
    super.dispose();
  }
}
