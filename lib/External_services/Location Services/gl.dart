import 'package:geolocator/geolocator.dart';

/// Device location permission, simplified for the app.
enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

/// One location fix from the device.
class LocationReading {
  const LocationReading({
    required this.latitude,
    required this.longitude,
    required this.accuracyMetres,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;

  /// Estimated horizontal accuracy (radius) in metres.
  final double accuracyMetres;
  final DateTime timestamp;
}

/// Gateway to the device GPS / location service (geolocator). No map or
/// web API is used; coordinates come from the phone itself.
class LocationExternal {
  /// Checks (and if needed requests) while-in-use location permission.
  Future<LocationAccess> ensurePermission({bool request = true}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && request) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.whileInUse ||
      LocationPermission.always => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationAccess.denied,
    };
  }

  Future<LocationReading> currentReading() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 20),
      ),
    );
    return _toReading(position);
  }

  /// Readings at [interval] while the app is running.
  ///
  /// Not using geolocator's foreground-service mode: on Android 15/16 it
  /// starts the service but delivers no locations (flutter-geolocator issue
  /// #1739, reproduced on the Android 16 emulator), so the prototype
  /// monitors while the app is open, as allowed in Chapter 3 §3.1.2.
  Stream<LocationReading> readings({required Duration interval}) {
    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: interval,
      ),
    ).map(_toReading);
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  LocationReading _toReading(Position position) => LocationReading(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracyMetres: position.accuracy,
    // The plugin gives UTC; shown to the user as the phone's own time.
    timestamp: position.timestamp.toLocal(),
  );
}
