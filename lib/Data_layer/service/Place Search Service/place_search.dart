import 'package:flutter/foundation.dart';

import '../../../External_services/Geocoder/geocoder.dart';

/// A place found by its address, or chosen on the map.
class FoundPlace {
  const FoundPlace({
    required this.latitude,
    required this.longitude,
    required this.label,
  });

  final double latitude;
  final double longitude;

  /// A short address, or the words searched for.
  final String label;
}

/// Finds a place by its address with the phone's geocoder, so a safe place
/// (home, a friend's house, the clinic) can be set without going there.
/// Searches without a country are tried in Malaysia first.
class PlaceSearchService {
  PlaceSearchService(this._geocoder);

  final GeocoderExternal? _geocoder;

  bool get isAvailable => _geocoder != null;

  /// Places matching [text] ("Klinik Kesihatan Setapak", "12 Jalan Ipoh"),
  /// best first; empty when none match or the geocoder is unavailable.
  Future<List<FoundPlace>> search(String text, {int limit = 3}) async {
    final geocoder = _geocoder;
    final query = text.trim();
    if (geocoder == null || query.length < 3) return const [];
    try {
      final queries = query.toLowerCase().contains('malaysia')
          ? [query]
          : ['$query, Malaysia', query];
      for (final q in queries) {
        final found = await geocoder.find(q);
        if (found.isEmpty) continue;
        return [
          for (final point in found.take(limit))
            FoundPlace(
              latitude: point.latitude,
              longitude: point.longitude,
              label:
                  await _describe(geocoder, point.latitude, point.longitude) ??
                  query,
            ),
        ];
      }
    } catch (e) {
      // Offline, or no geocoder on this phone.
      debugPrint('Place search failed: $e');
    }
    return const [];
  }

  /// A short address for a point chosen on the map; `null` if unknown.
  Future<String?> describe(double latitude, double longitude) async {
    final geocoder = _geocoder;
    if (geocoder == null) return null;
    try {
      return await _describe(geocoder, latitude, longitude);
    } catch (e) {
      debugPrint('Address lookup failed: $e');
      return null;
    }
  }

  static Future<String?> _describe(
    GeocoderExternal geocoder,
    double latitude,
    double longitude,
  ) async {
    try {
      return await geocoder.describe(latitude, longitude);
    } catch (_) {
      return null;
    }
  }
}
