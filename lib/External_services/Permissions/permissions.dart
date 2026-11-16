import 'package:permission_handler/permission_handler.dart';

/// Device permissions shown on the Profile & Accessibility screen.
enum AppPermission { notifications, location, microphone, camera }

/// Gateway to the Android permission state (permission_handler).
class PermissionsExternal {
  static Permission _toPlugin(AppPermission permission) => switch (permission) {
    AppPermission.notifications => Permission.notification,
    AppPermission.location => Permission.locationWhenInUse,
    AppPermission.microphone => Permission.microphone,
    AppPermission.camera => Permission.camera,
  };

  Future<bool> isGranted(AppPermission permission) async {
    try {
      return await _toPlugin(permission).isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Asks for [permission]; returns whether it is granted afterwards.
  Future<bool> request(AppPermission permission) async {
    try {
      return (await _toPlugin(permission).request()).isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openSettings() => openAppSettings();
}
