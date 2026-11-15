import 'package:url_launcher/url_launcher.dart';

/// Gateway to opening a web or maps link outside the app (url_launcher):
/// the phone's maps app or browser handles it.
class MapLauncherExternal {
  const MapLauncherExternal();

  /// Returns `false` when nothing on the phone can open [uri].
  Future<bool> openUrl(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}
