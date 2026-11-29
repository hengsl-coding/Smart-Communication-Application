import 'dart:math' as math;

import '../../service/Location Service/location.dart';
import 'safe_zone_model.dart';

/// Result of checking one location reading against a Safe Zone.
class SafeZoneCheck {
  const SafeZoneCheck({
    required this.isValid,
    required this.status,
    this.distanceMetres,
    this.exitConfirmed = false,
    this.exitStartedAt,
    this.placeName,
    this.isStale = false,
  });

  /// A fix no newer than one already used, delivered late: it changes
  /// nothing (not the status, not the position shown).
  final bool isStale;

  /// `false` for readings that are too inaccurate to use (constraint C7).
  final bool isValid;
  final SafeZoneStatus status;
  final double? distanceMetres;

  /// `true` only for the reading that confirms a new exit (constraint C6).
  final bool exitConfirmed;

  /// Time of the first outside reading of the confirmed exit; used as the
  /// event's idempotency key so a retry never creates a duplicate alert.
  final DateTime? exitStartedAt;

  /// Inside one of the zone's other safe places: its name.
  final String? placeName;
}

/// Decides inside / outside from successive location readings
/// (Chapter 3 §3.1.2, UC-02 A4):
/// - inside when the distance D from the centre is at most the radius R;
/// - a single outside reading is not enough: three consecutive valid
///   outside readings confirm an exit;
/// - readings less accurate than [maxAccuracyMetres] are ignored and neither
///   count towards nor reset the sequence;
/// - a reading counts as outside only when it is clearly outside: still
///   beyond the radius after allowing for its accuracy (D - accuracy > R).
///   Indoors, a phone that has not moved can report places 50-100 m away;
///   such a reading is "uncertain" and, like an inaccurate one, neither
///   counts towards nor resets the sequence;
/// - a fix no newer than the last counted one (the same fix again, or a
///   delayed older one) is not counted;
/// - after an exit is alerted, no new alert is raised until a valid reading
///   confirms the user is back inside; until its alert is saved
///   ([exitRecorded]), each new outside reading confirms it again (same
///   [SafeZoneCheck.exitStartedAt], so it is never recorded twice);
/// - the zone's other safe places count as inside too: an exit needs the
///   reading to be clearly outside all of them.
class SafeZoneMonitor {
  SafeZoneMonitor(this.zone)
    : _status = zone.lastKnownState == SafeZoneStatus.outsideAlerted
          ? SafeZoneStatus.outsideAlerted
          : SafeZoneStatus.unknown;

  /// The confirmed exit's alert has been saved (or there is none).
  bool _exitSaved = true;

  /// A confirmed exit whose alert is not saved yet.
  bool get exitPending =>
      _status == SafeZoneStatus.outsideAlerted && !_exitSaved;

  /// Time of the newest valid fix used.
  DateTime? _latestAt;

  /// The alert for the confirmed exit was saved: stop confirming it.
  void exitRecorded() => _exitSaved = true;

  static const int requiredOutsideReadings = 3;

  /// Prototype accuracy threshold for a valid reading.
  static const double maxAccuracyMetres = 100;

  final SafeZone zone;
  SafeZoneStatus _status;
  int _outsideCount = 0;
  DateTime? _firstOutsideAt;
  LocationReading? _lastOutside;

  SafeZoneStatus get status => _status;

  SafeZoneCheck evaluate(LocationReading reading) {
    if (reading.accuracyMetres > maxAccuracyMetres) {
      return SafeZoneCheck(isValid: false, status: _status);
    }
    // Older than (or the same as) a fix already used: e.g. a 10:04 "inside"
    // arriving after 10:05 "outside" must not say the user came back.
    final latest = _latestAt;
    if (latest != null && !reading.timestamp.isAfter(latest)) {
      return SafeZoneCheck(isValid: true, isStale: true, status: _status);
    }
    _latestAt = reading.timestamp;

    final distance = distanceMetres(
      reading.latitude,
      reading.longitude,
      zone.centreLatitude,
      zone.centreLongitude,
    );

    SafePlace? place;
    // The place the user may be at, given how accurate the reading is.
    SafePlace? nearPlace;
    var clearlyOutsidePlaces = true;
    for (final p in zone.extraPlaces) {
      final d = distanceMetres(
        reading.latitude,
        reading.longitude,
        p.latitude,
        p.longitude,
      );
      if (d <= p.radiusMetres) place ??= p;
      if (d - reading.accuracyMetres <= p.radiusMetres) {
        clearlyOutsidePlaces = false;
        nearPlace ??= p;
      }
    }

    if (distance <= zone.radiusMetres || place != null) {
      _status = SafeZoneStatus.inside;
      _exitSaved = true;
      _outsideCount = 0;
      _firstOutsideAt = null;
      _lastOutside = null;
      return SafeZoneCheck(
        isValid: true,
        status: _status,
        distanceMetres: distance,
        placeName: distance <= zone.radiusMetres ? null : place?.name,
      );
    }

    final clearlyOutside =
        distance - reading.accuracyMetres > zone.radiusMetres &&
        clearlyOutsidePlaces;
    final last = _lastOutside;
    // The same fix again, or an older one delivered late: not new.
    final repeated = last != null && !reading.timestamp.isAfter(last.timestamp);
    if (_status == SafeZoneStatus.outsideAlerted &&
        !_exitSaved &&
        clearlyOutside &&
        !repeated) {
      // Its alert could not be saved yet: confirmed again, to retry.
      _lastOutside = reading;
      return SafeZoneCheck(
        isValid: true,
        status: _status,
        distanceMetres: distance,
        exitConfirmed: true,
        exitStartedAt: _firstOutsideAt,
      );
    }
    if (_status == SafeZoneStatus.outsideAlerted ||
        !clearlyOutside ||
        repeated) {
      // Not sure yet: the status stays, but "inside" names where the user
      // most likely is. Far from the zone itself it is never "inside
      // Home" (it was, wrongly, when near another safe place).
      final nearZone = distance - reading.accuracyMetres <= zone.radiusMetres;
      return SafeZoneCheck(
        isValid: true,
        status: _status,
        distanceMetres: distance,
        placeName: nearZone ? null : nearPlace?.name,
      );
    }

    _lastOutside = reading;
    _outsideCount++;
    _firstOutsideAt ??= reading.timestamp;
    if (_outsideCount < requiredOutsideReadings) {
      _status = SafeZoneStatus.leaving;
      return SafeZoneCheck(
        isValid: true,
        status: _status,
        distanceMetres: distance,
      );
    }

    _status = SafeZoneStatus.outsideAlerted;
    _exitSaved = false;
    return SafeZoneCheck(
      isValid: true,
      status: _status,
      distanceMetres: distance,
      exitConfirmed: true,
      exitStartedAt: _firstOutsideAt,
    );
  }

  /// Great-circle (haversine) distance in metres.
  static double distanceMetres(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0;
    double rad(double degrees) => degrees * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadius * math.asin(math.sqrt(a));
  }
}
