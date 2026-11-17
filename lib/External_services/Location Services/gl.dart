import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  /// Read the GPS through Android's LocationManager instead of Google
  /// Play services. Set after Google's location request failed with
  /// location on, e.g. when the user said "No thanks" to Google's
  /// "Location Accuracy", which many phones have off.
  static bool _useLocationManager = false;
  static bool _loaded = false;
  static const String _preferenceKey = 'location_use_phone_gps';

  /// The choice is kept, so Google's popup is not shown on every start.
  static Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _useLocationManager =
          _useLocationManager || (prefs.getBool(_preferenceKey) ?? false);
    } catch (_) {
      // Not available (tests): Google's location first.
    }
  }

  AndroidSettings _settings({Duration? interval, Duration? timeLimit}) =>
      AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: interval,
        timeLimit: timeLimit,
        forceLocationManager: _useLocationManager,
      );

  /// Whether to retry with the LocationManager after [error].
  Future<bool> _shouldFallBack(Object error) async {
    if (_useLocationManager || error is TimeoutException) return false;
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    _useLocationManager = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_preferenceKey, true);
    } catch (_) {}
    return true;
  }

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
    const limit = Duration(seconds: 20);
    await _load();
    try {
      return _toReading(
        await Geolocator.getCurrentPosition(
          locationSettings: _settings(timeLimit: limit),
        ),
      );
    } catch (e) {
      if (!await _shouldFallBack(e)) rethrow;
      return _toReading(
        await Geolocator.getCurrentPosition(
          locationSettings: _settings(timeLimit: limit),
        ),
      );
    }
  }

  /// Readings at [interval] while the app is running.
  ///
  /// Not using geolocator's foreground-service mode: on Android 15/16 it
  /// starts the service but delivers no locations (flutter-geolocator issue
  /// #1739, reproduced on the Android 16 emulator), so the prototype
  /// monitors while the app is open, as allowed in Chapter 3 §3.1.2.
  ///
  /// When Google's location request fails with location on, the stream
  /// carries on with the phone's own GPS instead of failing.
  Stream<LocationReading> readings({required Duration interval}) {
    late final StreamController<LocationReading> controller;
    StreamSubscription<Position>? subscription;
    Future<void> listen() async {
      await _load();
      subscription =
          Geolocator.getPositionStream(
            locationSettings: _settings(interval: interval),
          ).listen(
            (position) => controller.add(_toReading(position)),
            onError: (Object error, StackTrace stack) async {
              await subscription?.cancel();
              if (await _shouldFallBack(error)) {
                listen();
              } else {
                controller.addError(error, stack);
              }
            },
          );
    }

    controller = StreamController<LocationReading>(
      onListen: listen,
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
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
