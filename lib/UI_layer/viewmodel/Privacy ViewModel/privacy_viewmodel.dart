import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';

/// Agreement to the privacy notice (Malaysia's PDPA: personal data used
/// with consent, for a stated purpose). Registering needs the tick box, so
/// a new account has agreed ([recordForNewAccount]); an existing account
/// agrees once on a consent screen.
class PrivacyViewModel extends ChangeNotifier {
  PrivacyViewModel(this._settings, {this._clock = DateTime.now});

  final SettingsRepository _settings;
  final DateTime Function() _clock;

  /// A new account was registered (with the tick box ticked).
  Future<void> recordForNewAccount(String userId) =>
      _settings.setPrivacyConsent(userId, _clock());

  /// Whether [userId] still has to agree before using the app.
  bool needsConsent(String? userId) =>
      userId != null && _settings.privacyConsentAt(userId) == null;

  DateTime? consentAt(String userId) => _settings.privacyConsentAt(userId);

  Future<void> accept(String userId) async {
    await _settings.setPrivacyConsent(userId, _clock());
    notifyListeners();
  }
}
