import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON wrapper over SharedPreferences used by the local repositories.
///
/// The local repositories are the prototype's offline data layer; each one
/// implements the same repository interface that a Firestore implementation
/// will provide later, so ViewModels do not change when storage is swapped.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  List<Map<String, dynamic>> readList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> writeList(String key, List<Map<String, dynamic>> items) =>
      _prefs.setString(key, jsonEncode(items));

  String? readString(String key) => _prefs.getString(key);

  Future<void> writeString(String key, String value) =>
      _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);
}
