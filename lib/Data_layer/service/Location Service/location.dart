import '../../../External_services/Location Services/gl.dart';

export '../../../External_services/Location Services/gl.dart'
    show LocationAccess, LocationReading;

/// Location access for Safe-Zone monitoring and emergency location
/// (FR2.4, FR2.5, FR1.10). Location is only read while monitoring is on or
/// when an emergency needs it; no location history is kept.
class LocationService {
  final LocationExternal locationExternal;

  LocationService(this.locationExternal);

  /// Readings are requested every 15 s, so three consecutive outside
  /// readings confirm an exit well within the 60-second target.
  static const Duration monitoringInterval = Duration(seconds: 15);

  Future<LocationAccess> checkAccess() =>
      locationExternal.ensurePermission(request: false);

  Future<LocationAccess> requestAccess() => locationExternal.ensurePermission();

  Future<LocationReading> currentReading() => locationExternal.currentReading();

  /// Readings while the app is open (see [LocationExternal.readings]).
  Stream<LocationReading> monitor() =>
      locationExternal.readings(interval: monitoringInterval);

  Future<bool> openAppSettings() => locationExternal.openAppSettings();

  Future<bool> openLocationSettings() =>
      locationExternal.openLocationSettings();
}
