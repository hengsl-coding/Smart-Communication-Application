import '../../../External_services/Map Launcher/ml.dart';

/// Opens a location in the phone's maps app (Google Maps where installed,
/// no map API key needed) and the map tiles' copyright page.
class MapService {
  const MapService(this._launcher);

  final MapLauncherExternal _launcher;

  Future<bool> openLocation(double latitude, double longitude) =>
      _launcher.openUrl(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1'
          '&query=$latitude,$longitude',
        ),
      );

  /// OpenStreetMap's copyright page, which its tile usage policy asks the
  /// map's attribution to link to.
  Future<bool> openMapCopyright() =>
      _launcher.openUrl(Uri.parse('https://www.openstreetmap.org/copyright'));
}
