import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';

/// The short "how to use PulseChat" tour: shown once to a newly
/// registered elderly user after their safety setup, and again whenever
/// they open it from Settings.
class TutorialViewModel extends ChangeNotifier {
  TutorialViewModel(this._settings);

  final SettingsRepository _settings;

  /// A new account was registered on the Register screen: the tour is
  /// shown once.
  Future<void> markPendingForNewAccount(String userId) async {
    await _settings.setTutorialPending(userId, true);
    notifyListeners();
  }

  bool needsTutorial(String? userId) =>
      userId != null && _settings.isTutorialPending(userId);

  /// Finished or skipped.
  Future<void> finish(String userId) async {
    await _settings.setTutorialPending(userId, false);
    notifyListeners();
  }
}
