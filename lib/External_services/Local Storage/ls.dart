import 'package:shared_preferences/shared_preferences.dart';

/// Gateway to on-device key-value storage (SharedPreferences).
///
/// Every record is kept here so the app works offline. When a Firebase
/// project is configured, the cloud sync service mirrors the signed-in
/// user's records to Cloud Firestore.
class LocalStorageExternal {
  final SharedPreferences preferences;

  LocalStorageExternal(this.preferences);

  String? getString(String key) => preferences.getString(key);

  Future<void> setString(String key, String value) =>
      preferences.setString(key, value);

  Future<void> remove(String key) => preferences.remove(key);

  /// Every key stored by the app.
  Set<String> keys() => preferences.getKeys();
}
