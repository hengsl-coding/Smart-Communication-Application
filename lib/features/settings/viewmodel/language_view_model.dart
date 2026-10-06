import 'package:flutter/widgets.dart';

import '../../../core/storage/local_store.dart';

/// Supported UI and spoken-output languages (English and Bahasa Melayu).
enum AppLanguage {
  english('en'),
  malay('ms');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// Holds the selected language. It is stored on the device so returning users
/// are not asked again (Chapter 3, Increment 1).
class LanguageViewModel extends ChangeNotifier {
  LanguageViewModel(this._store)
      : _language = AppLanguage.fromCode(_store.readString(_storageKey));

  static const String _storageKey = 'preferred_language';

  final LocalStore _store;
  AppLanguage? _language;

  bool get hasChosenLanguage => _language != null;

  AppLanguage get language => _language ?? AppLanguage.english;

  Locale get locale => Locale(language.code);

  Future<void> selectLanguage(AppLanguage language) async {
    _language = language;
    notifyListeners();
    await _store.writeString(_storageKey, language.code);
  }
}
