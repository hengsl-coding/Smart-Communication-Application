import 'package:shared_preferences/shared_preferences.dart';

/// Gateway to on-device key-value storage (SharedPreferences).
///
/// The offline prototype keeps every record here until the Firebase project
/// is created; `External_services/Firebase/…` will then sit alongside it and
/// `LocalDatabaseService` / `LocalAuthService` will be replaced by Firestore /
/// Firebase Authentication services.
class LocalStorageExternal {
  final SharedPreferences preferences;

  LocalStorageExternal(this.preferences);

  String? getString(String key) => preferences.getString(key);

  Future<void> setString(String key, String value) =>
      preferences.setString(key, value);

  Future<void> remove(String key) => preferences.remove(key);
}
