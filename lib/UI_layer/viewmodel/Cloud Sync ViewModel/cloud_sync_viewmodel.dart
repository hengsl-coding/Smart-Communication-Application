import 'package:flutter/foundation.dart';

/// Whether cloud sync is on, and whether the signed-in user's records are
/// still being downloaded (the first screen waits for them).
class CloudSyncViewModel extends ChangeNotifier {
  CloudSyncViewModel({required this.isEnabled});

  /// `false` in on-device mode (no Firebase project configured).
  final bool isEnabled;

  bool _isRestoring = false;

  bool get isRestoring => _isRestoring;

  void setRestoring(bool value) {
    if (value == _isRestoring) return;
    _isRestoring = value;
    notifyListeners();
  }
}
