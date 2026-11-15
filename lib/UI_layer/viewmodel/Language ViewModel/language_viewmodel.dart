import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';

/// Holds the selected language. It is stored on the device so returning users
/// are not asked again (Chapter 3, Increment 1).
class LanguageViewModel extends ChangeNotifier {
  final SettingsRepository _settingsRepository;

  LanguageViewModel(this._settingsRepository)
    : _language = _settingsRepository.preferredLanguage;

  AppLanguage? _language;

  bool get hasChosenLanguage => _language != null;

  AppLanguage get language => _language ?? AppLanguage.english;

  Locale get locale => Locale(language.code);

  Future<void> selectLanguage(AppLanguage language) async {
    _language = language;
    notifyListeners();
    await _settingsRepository.savePreferredLanguage(language);
  }
}
