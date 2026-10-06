import '../../../Data_layer/service/Location Service/location.dart';

/// Why location cannot currently be used for Safe-Zone monitoring.
enum SafeZoneProblem {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  inaccurateLocation,
  locationUnavailable;

  /// Maps a permission check to a problem, or `null` when access is granted.
  static SafeZoneProblem? fromAccess(LocationAccess access) => switch (access) {
    LocationAccess.granted => null,
    LocationAccess.denied => SafeZoneProblem.permissionDenied,
    LocationAccess.deniedForever => SafeZoneProblem.permissionDeniedForever,
    LocationAccess.serviceDisabled => SafeZoneProblem.serviceDisabled,
  };
}
