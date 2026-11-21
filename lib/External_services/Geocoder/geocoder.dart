import 'package:geocoding/geocoding.dart';

/// Gateway to the phone's own geocoder (Android's Geocoder, through the
/// geocoding package): an address to coordinates, and coordinates to an
/// address. Throws when nothing matches or there is no geocoder (the
/// place search service handles that). No API key; the plugin is created on first use, so starting
/// the app (and widget tests) never touches it.
class GeocoderExternal {
  GeocoderExternal();

  Geocoding? _geocoding;
  Geocoding get _instance => _geocoding ??= Geocoding();

  /// Coordinates for [address] (often one, sometimes several); empty when
  /// nothing matches.
  Future<List<({double latitude, double longitude})>> find(
    String address,
  ) async {
    return [
      for (final location in await _instance.locationFromAddress(address))
        (latitude: location.latitude, longitude: location.longitude),
    ];
  }

  /// A short address for the coordinates ("Jalan Ipoh, Kuala Lumpur"), or
  /// `null` when none is known.
  Future<String?> describe(double latitude, double longitude) async {
    final place = (await _instance.placemarkFromCoordinates(
      latitude,
      longitude,
    )).firstOrNull;
    if (place == null) return null;
    final parts = <String>[];
    for (final part in [
      place.name,
      place.street,
      place.subLocality,
      place.locality,
      place.administrativeArea,
    ]) {
      final text = part?.trim() ?? '';
      // Skip blanks, repeats, and a "name" that is only a house number.
      if (text.isEmpty ||
          parts.contains(text) ||
          parts.any((p) => p.contains(text)) ||
          RegExp(r'^\d+[A-Za-z]?$').hasMatch(text)) {
        continue;
      }
      parts.add(text);
    }
    return parts.isEmpty ? null : parts.take(3).join(', ');
  }
}
