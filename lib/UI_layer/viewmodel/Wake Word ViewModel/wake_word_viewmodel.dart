import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Permission Service/permission.dart';
import '../../../Data_layer/service/Wake Word Service/wake_word.dart';

/// "Hi Po": while the app is open, an elderly user who switched it on can
/// say "Hi Po" and then their request; the AI Assistant opens and listens.
///
/// It listens only while the app is on screen, never in the background, and
/// pauses whenever something else uses the microphone (speaking to type,
/// recording a voice message). Off until the user turns it on.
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

  /// The signed-in elderly user, or `null`.
  final String? Function() _userId;

  final StreamController<void> _wakeUps = StreamController<void>.broadcast();
  bool _available = false;
  bool _appVisible = true;
  bool _micBusy = false;
  bool _running = false;
  Future<void> _pending = Future.value();

  /// Each time "Hi Po" is heard.
  Stream<void> get wakeUps => _wakeUps.stream;

  /// Whether this build has the Picovoice AccessKey and "Hi Po" model.
  bool get isAvailable => _available;

  bool get isEnabled {
    final userId = _userId();
    return userId != null && _settings.isWakeWordEnabled(userId);
  }

  /// Listening for "Hi Po" right now.
  bool get isListening => _running;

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

  /// Something else is using the microphone.
  void setMicBusy(bool busy) {
    if (_micBusy == busy) return;
    _micBusy = busy;
    _sync();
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
          _available && isEnabled && _appVisible && !_micBusy;
      if (shouldRun == _running) return;
      try {
        if (shouldRun) {
          await _service.start(
            () => _wakeUps.add(null),
            onError: (message) => debugPrint('Hi Po: $message'),
          );
        } else {
          await _service.stop();
        }
        _running = shouldRun;
      } catch (e) {
        debugPrint('Hi Po could not ${shouldRun ? 'start' : 'stop'}: $e');
        _running = false;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    unawaited(_service.stop());
    _wakeUps.close();
    super.dispose();
  }
}
