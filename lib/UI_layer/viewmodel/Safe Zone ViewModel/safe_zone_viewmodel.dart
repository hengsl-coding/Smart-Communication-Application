import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Live Location Repository/live_location.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_monitor.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Location Service/location.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import '../../../l10n/app_localizations.dart';
import 'outing_text.dart';
import 'safe_zone_problem.dart';

/// A safe place nearest the user: the Safe Zone itself ([isZone]) or one
/// of its other places.
typedef NearestSafePlace = ({
  String name,
  double metres,
  bool isZone,
  double latitude,
  double longitude,
  int radiusMetres,
});

/// Session-scoped Safe-Zone monitoring for the signed-in elderly user
/// (UC-02, FR2.3 – FR2.11).
class SafeZoneViewModel extends ChangeNotifier {
  SafeZoneViewModel({
    required this._safeZoneRepository,
    required this._safetyEventRepository,
    required this._settingsRepository,
    required this._locationService,
    required this._notificationService,
    required this._voiceAssistanceService,
    required this._strings,
    this._uuid = const Uuid(),
    this._liveLocations,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  // ---- "I'm out" -----------------------------------------------------------

  OutingKind? _outing;
  DateTime? _outingUntil;

  /// The outing went outside the main zone (so coming back inside ends it).
  bool _outingLeft = false;

  /// When the outing's user was first seen back inside the zone, since
  /// the last reading outside it.
  DateTime? _backInsideSince;

  /// Back well inside the zone (even allowing for how inaccurate the
  /// reading is, it is within this share of the radius): the outing ends
  /// at once.
  static const double wellInsideShare = 0.7;

  /// Back inside but near the edge of the zone, where GPS often jumps
  /// inside for one reading: the outing ends only after the user has
  /// stayed inside this long.
  static const Duration backHomeAfter = Duration(minutes: 1);

  /// An exit alert at most this old, still open, is closed when the user
  /// then says they are out.
  static const Duration openExitClosedByOuting = Duration(hours: 3);

  /// Whether "I'm out" can be told to caregivers (needs the cloud).
  bool get canShareOuting => _liveLocations != null;

  /// "Going out?" is offered once the user has left the zone (and is not
  /// at one of their other safe places), and stays while they are out.
  bool get showOutingCard {
    if (!canShareOuting || !(_zone?.monitoringEnabled ?? false)) return false;
    if (isOut) return true;
    return (_status == SafeZoneStatus.leaving ||
            _status == SafeZoneStatus.outsideAlerted) &&
        _placeName == null;
  }

  /// What the user told their caregivers they are doing, while it lasts.
  OutingKind? get outing => isOut ? _outing : null;

  /// The outing's location has been shared with the family (`false`
  /// until the first position is known).
  bool get outingShared => isOut && _liveSharedAt != null;
  DateTime? get outingUntil => isOut ? _outingUntil : null;
  bool get isOut {
    final until = _outingUntil;
    return _outing != null && (until == null || _clock().isBefore(until));
  }

  /// "I'm out": tells linked caregivers what the user is doing, and shares
  /// where they are (about every 5 seconds) until they are back inside the
  /// zone (GPS only: there is no "I'm back" button). No time limit: the family sees
  /// where they are for as long as they are out. Leaving the zone
  /// meanwhile still records the exit, with the reason, but does not warn
  /// the user out loud.
  Future<void> startOuting(OutingKind kind) async {
    _outing = kind;
    _outingUntil = null;
    _outingLeft = _status != SafeZoneStatus.inside || _placeName != null;
    _backInsideSince = null;
    _liveSharedAt = null;
    _saveOuting();
    notifyListeners();
    // The family was already sent "left the Safe Zone" a moment ago: now
    // they know why, so that alert is closed for them.
    final now = _clock();
    for (final exit in _exitEvents) {
      if (exit.resolvedAt == null &&
          now.difference(exit.triggeredAt) < openExitClosedByOuting) {
        unawaited(
          _safetyEventRepository
              .resolveEvent(exit.eventId, now)
              .then((_) {}, onError: (Object e) {
                debugPrint('Exit alert not closed: $e');
              }),
        );
      }
    }
    if (_latitude == null) {
      await checkNow();
    } else {
      _shareOuting(_clock());
    }
  }

  /// "I'm back" (or back inside, or the time is up): sharing for the
  /// outing ends.
  void endOuting() {
    if (_outing == null) return;
    _outing = null;
    _outingUntil = null;
    _outingLeft = false;
    _backInsideSince = null;
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    if (userId != null) unawaited(_settingsRepository.clearOuting(userId));
    if (repository != null && userId != null) {
      unawaited(
        _shareSafely(
          () => repository.stop(
            userId,
            _clock(),
            reason: LiveLocationReason.outing,
          ),
        ),
      );
    }
    notifyListeners();
  }

  /// Keeps the outing on this phone, so closing the app does not lose it
  /// (and leave the family seeing it with nobody able to end it).
  void _saveOuting() {
    final userId = _elderlyUserId;
    final kind = _outing;
    if (userId == null || kind == null) return;
    unawaited(
      _settingsRepository.saveOuting(
        userId,
        '${kind.name}|${_outingUntil?.toIso8601String() ?? ''}|$_outingLeft',
      ),
    );
  }

  /// The outing [userId] started before the app was closed, if it is still
  /// running. Otherwise any outing still shown to the family is ended.
  void _restoreOuting(String userId) {
    final saved = _settingsRepository.savedOuting(userId);
    final parts = saved?.split('|');
    if (parts != null && parts.length == 3) {
      final kind = OutingKind.values
          .where((k) => k.name == parts[0])
          .firstOrNull;
      // No end time (until back home), or one still ahead (older saves).
      final until = parts[1].isEmpty ? null : DateTime.tryParse(parts[1]);
      final running = parts[1].isEmpty
          ? true
          : until != null && _clock().isBefore(until);
      if (kind != null && running) {
        _outing = kind;
        _outingUntil = until;
        _outingLeft = parts[2] == 'true';
        return;
      }
    }
    if (saved != null) unawaited(_settingsRepository.clearOuting(userId));
    final repository = _liveLocations;
    if (repository != null) {
      unawaited(
        _shareSafely(() => repository.endStaleOuting(userId, _clock())),
      );
    }
  }

  void _shareOuting(DateTime at) {
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    final latitude = _latitude;
    final longitude = _longitude;
    if (repository == null ||
        userId == null ||
        latitude == null ||
        longitude == null ||
        !isOut) {
      return;
    }
    _liveSharedAt = at;
    unawaited(
      _shareSafely(
        () => repository.share(
          LiveLocation(
            elderlyUserId: userId,
            latitude: latitude,
            longitude: longitude,
            accuracyMetres: _accuracyMetres,
            updatedAt: at,
            outing: _outing,
            outingUntil: _outingUntil,
            placeName: insidePlaceName,
          ),
          reason: LiveLocationReason.outing,
        ),
      ),
    );
  }

  // ---- Where the user is ---------------------------------------------------

  double? _accuracyMetres;

  /// How accurate the last position is, in metres.
  double? get accuracyMetres => _accuracyMetres;

  /// The closest of the user's safe places (the zone or another place):
  /// its name, centre and size, and how far its centre is from the last
  /// position. The map shows only this one.
  NearestSafePlace? get nearestSafePlace {
    final zone = _zone;
    final latitude = _latitude;
    final longitude = _longitude;
    if (zone == null || latitude == null || longitude == null) return null;
    var best = (
      name: zone.name,
      metres: SafeZoneMonitor.distanceMetres(
        latitude,
        longitude,
        zone.centreLatitude,
        zone.centreLongitude,
      ),
      isZone: true,
      latitude: zone.centreLatitude,
      longitude: zone.centreLongitude,
      radiusMetres: zone.radiusMetres,
    );
    for (final place in zone.extraPlaces) {
      final metres = SafeZoneMonitor.distanceMetres(
        latitude,
        longitude,
        place.latitude,
        place.longitude,
      );
      if (metres < best.metres) {
        best = (
          name: place.name,
          metres: metres,
          isZone: false,
          latitude: place.latitude,
          longitude: place.longitude,
          radiusMetres: place.radiusMetres,
        );
      }
    }
    return best;
  }

  final SafeZoneRepository _safeZoneRepository;
  final SafetyEventRepository _safetyEventRepository;
  final SettingsRepository _settingsRepository;
  final LocationService _locationService;
  final NotificationService _notificationService;
  final VoiceAssistanceService _voiceAssistanceService;
  final AppLocalizations Function() _strings;
  final Uuid _uuid;

  /// Live location for caregivers while outside the zone; `null` in
  /// on-device mode.
  final LiveLocationRepository? _liveLocations;

  /// How often the live location is shared while outside: every GPS
  /// reading (about every 5 seconds, [LocationService.monitoringInterval]),
  /// so the family sees the user move almost live. A little under 5 s, as
  /// readings do not arrive exactly on time.
  static const Duration liveInterval = Duration(seconds: 4);
  DateTime? _liveSharedAt;
  bool _liveActive = false;

  StreamSubscription<SafeZone?>? _zoneSubscription;
  StreamSubscription<List<SafetyEvent>>? _eventsSubscription;
  StreamSubscription<LocationReading>? _readingSubscription;

  /// After the location stream failed, monitoring tries again after
  /// [retryAfter] (and on "Check now"), so a short location problem never
  /// leaves the Safe Zone unwatched with the switch still on.
  Timer? _retryTimer;

  /// While an exit's location is shared under a schedule: checks each
  /// minute whether the watching time has ended, without waiting for a
  /// new GPS fix.
  Timer? _windowTimer;

  /// Stops the exit's location sharing once the watching time is over
  /// (an SOS share carries on). Run every minute while sharing.
  @visibleForTesting
  void checkWatchingTime() {
    final zone = _zone;
    if (!_liveActive || zone == null) {
      _windowTimer?.cancel();
      _windowTimer = null;
      return;
    }
    final now = _clock();
    if (!zone.isWatchedAt(now)) {
      _stopLiveLocation(now);
      _windowTimer?.cancel();
      _windowTimer = null;
      notifyListeners();
    }
  }

  @visibleForTesting
  static Duration retryAfter = const Duration(minutes: 1);
  bool _isStarting = false;

  String? _elderlyUserId;
  SafeZone? _zone;
  SafeZoneMonitor? _monitor;
  SafeZoneStatus _status = SafeZoneStatus.unknown;
  double? _distanceMetres;
  double? _bearingDegrees;
  double? _latitude;
  double? _longitude;
  DateTime? _lastCheckedAt;
  SafeZoneProblem? _problem;
  bool _isChecking = false;
  List<SafetyEvent> _exitEvents = const [];

  SafeZone? get zone => _zone;

  String? _placeName;

  /// Inside one of the other safe places (not the zone itself): its name.
  String? get insidePlaceName =>
      _status == SafeZoneStatus.inside ? _placeName : null;

  /// Adds the place where the user is now as another safe place. Returns
  /// `false` when the location could not be read well enough.
  Future<bool> addPlaceHere(String name, int radiusMetres) async {
    final zone = _zone;
    if (zone == null || zone.extraPlaces.length >= SafeZone.maxExtraPlaces) {
      return false;
    }
    try {
      final access = await _locationService.requestAccess();
      final problem = SafeZoneProblem.fromAccess(access);
      if (problem != null) {
        _problem = problem;
        notifyListeners();
        return false;
      }
      final reading = await _locationService.currentReading();
      if (reading.accuracyMetres > SafeZoneMonitor.maxAccuracyMetres) {
        return false;
      }
      return await addPlaceAt(
        name,
        reading.latitude,
        reading.longitude,
        radiusMetres,
      );
    } on Exception {
      return false;
    }
  }

  /// Adds another safe place at a chosen point (found by its address or
  /// tapped on the map), without going there.
  Future<bool> addPlaceAt(
    String name,
    double latitude,
    double longitude,
    int radiusMetres,
  ) async {
    final zone = _zone;
    if (zone == null ||
        zone.extraPlaces.length >= SafeZone.maxExtraPlaces ||
        name.trim().isEmpty) {
      return false;
    }
    try {
      await _safeZoneRepository.saveSafeZone(
        zone.copyWith(
          extraPlaces: [
            ...zone.extraPlaces,
            SafePlace(
              placeId: _uuid.v4(),
              name: name.trim(),
              latitude: latitude,
              longitude: longitude,
              radiusMetres: radiusMetres,
            ),
          ],
          updatedAt: DateTime.now(),
        ),
      );
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> removePlace(String placeId) async {
    final zone = _zone;
    if (zone == null) return;
    await _safeZoneRepository.saveSafeZone(
      zone.copyWith(
        extraPlaces: [
          for (final p in zone.extraPlaces)
            if (p.placeId != placeId) p,
        ],
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// Monitoring is on, but now is outside the zone's watching times.
  bool get pausedBySchedule {
    final zone = _zone;
    return zone != null &&
        zone.monitoringEnabled &&
        !zone.isWatchedAt(DateTime.now());
  }

  /// Sets when the zone is watched (`null`: all the time).
  Future<void> setSchedule(SafeZoneSchedule? schedule) async {
    final zone = _zone;
    if (zone == null) return;
    await _safeZoneRepository.saveSafeZone(
      zone.copyWith(
        schedule: schedule,
        clearSchedule: schedule == null,
        updatedAt: DateTime.now(),
      ),
    );
  }

  SafeZoneStatus get status => _status;
  double? get distanceMetres => _distanceMetres;

  /// Direction of the last reading from the centre (0 = north), for the
  /// Safe Zone picture. Kept in memory only, like the distance.
  double? get bearingDegrees => _bearingDegrees;

  /// The last checked position, for the Safe Zone map. Kept in memory only
  /// (this phone's own screen); it is shared only with an exit alert.
  double? get latitude => _latitude;
  double? get longitude => _longitude;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  SafeZoneProblem? get problem => _problem;
  bool get isChecking => _isChecking;
  bool get isMonitoring => _readingSubscription != null;

  /// Confirmed Safe-Zone exits, most recent first.
  List<SafetyEvent> get exitEvents => _exitEvents;

  /// The optional Safe-Zone step of the initial safety setup (Chapter 3
  /// §3.1.2) is shown once, until the user sets it up or skips it.
  bool get needsSetupOffer {
    final userId = _elderlyUserId;
    return userId != null &&
        _zone == null &&
        !_settingsRepository.isSafeZoneSetupOffered(userId);
  }

  Future<void> markSetupOffered() async {
    final userId = _elderlyUserId;
    if (userId == null) return;
    await _settingsRepository.markSafeZoneSetupOffered(userId);
    notifyListeners();
  }

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _elderlyUserId) return;
    // An outing belongs to the account that started it: ended (and its
    // sharing stopped) under that account, never carried to the next.
    endOuting();
    _liveSharedAt = null;
    _warnedExitKey = null;
    _stopReadings();
    _zoneSubscription?.cancel();
    _eventsSubscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _zone = null;
    _monitor = null;
    _status = SafeZoneStatus.unknown;
    _distanceMetres = null;
    _bearingDegrees = null;
    _latitude = null;
    _longitude = null;
    _lastCheckedAt = null;
    _problem = null;
    _exitEvents = const [];
    if (elderlyUserId != null) _restoreOuting(elderlyUserId);
    notifyListeners();
    if (elderlyUserId == null) return;

    _zoneSubscription = _safeZoneRepository
        .watchSafeZone(elderlyUserId)
        .listen(_onZoneChanged);
    _eventsSubscription = _safetyEventRepository
        .watchEvents(elderlyUserId)
        .listen((events) {
          _exitEvents = events
              .where((e) => e.eventType == SafetyEventType.safeZoneExit)
              .toList();
          notifyListeners();
        });
  }

  /// Turns monitoring on (asking for location permission first, FR2.4) or
  /// off. Returns `false` when it could not be turned on.
  Future<bool> setMonitoringEnabled(bool enabled) async {
    final zone = _zone;
    if (zone == null) return false;
    if (enabled) {
      if (!await _startReadings(requestPermission: true)) return false;
      await _safeZoneRepository.saveSafeZone(
        zone.copyWith(monitoringEnabled: true, updatedAt: DateTime.now()),
      );
      return true;
    }
    _stopReadings();
    final reset = zone.copyWith(
      monitoringEnabled: false,
      lastKnownState: SafeZoneStatus.unknown,
      updatedAt: DateTime.now(),
    );
    _monitor = SafeZoneMonitor(reset);
    _status = SafeZoneStatus.unknown;
    _distanceMetres = null;
    _bearingDegrees = null;
    _latitude = null;
    _longitude = null;
    _problem = null;
    notifyListeners();
    await _safeZoneRepository.saveSafeZone(reset);
    return true;
  }

  /// Takes one reading now and shows the current status (also used for the
  /// CHECK_SAFE_ZONE voice action). The reading counts towards exit
  /// confirmation like any other.
  Future<void> checkNow() async {
    if (_zone == null || _isChecking) return;
    _isChecking = true;
    notifyListeners();
    try {
      final access = await _locationService.requestAccess();
      _problem = SafeZoneProblem.fromAccess(access);
      if (_problem == null) {
        await _onReading(await _locationService.currentReading());
        // Monitoring stopped after an error: start it again.
        if (_zone?.monitoringEnabled ?? false) {
          unawaited(_startReadings(requestPermission: false));
        }
      }
    } on Exception {
      _problem = SafeZoneProblem.locationUnavailable;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Opens the system screen that fixes the current [problem].
  Future<void> resolveProblem() async {
    switch (_problem) {
      case SafeZoneProblem.serviceDisabled:
        await _locationService.openLocationSettings();
      case SafeZoneProblem.permissionDeniedForever:
        await _locationService.openAppSettings();
      case SafeZoneProblem.permissionDenied:
        await setMonitoringEnabled(true);
      case SafeZoneProblem.inaccurateLocation ||
          SafeZoneProblem.locationUnavailable ||
          null:
        await checkNow();
    }
  }

  void _onZoneChanged(SafeZone? zone) {
    final previous = _zone;
    _zone = zone;
    final areaChanged =
        zone == null || previous == null || !zone.hasSameAreaAs(previous);
    if (areaChanged) {
      _monitor = zone == null ? null : SafeZoneMonitor(zone);
      _status = _monitor?.status ?? SafeZoneStatus.unknown;
      _distanceMetres = null;
      _bearingDegrees = null;
      _latitude = null;
      _longitude = null;
      _lastCheckedAt = zone?.lastCheckedAt;
    }
    if (zone != null && zone.monitoringEnabled) {
      // Resume after sign-in or restart without prompting; a missing
      // permission is shown as a problem instead.
      unawaited(_startReadings(requestPermission: false));
    } else {
      _stopReadings();
    }
    notifyListeners();
  }

  Future<bool> _startReadings({required bool requestPermission}) async {
    if (_readingSubscription != null) return true;
    if (_isStarting) return false;
    _isStarting = true;
    try {
      final access = requestPermission
          ? await _locationService.requestAccess()
          : await _locationService.checkAccess();
      _problem = SafeZoneProblem.fromAccess(access);
      if (_problem != null || _readingSubscription != null) {
        return _problem == null;
      }
      _readingSubscription = _locationService.monitor().listen(
        _onReading,
        onError: (Object _) {
          _problem = SafeZoneProblem.locationUnavailable;
          _stopReadings();
          _retryTimer?.cancel();
          _retryTimer = Timer(retryAfter, () {
            if (_zone?.monitoringEnabled ?? false) {
              unawaited(_startReadings(requestPermission: false));
            }
          });
          notifyListeners();
        },
      );
      return true;
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  void _stopReadings() {
    if (_problem == null) _retryTimer?.cancel();
    _readingSubscription?.cancel();
    _readingSubscription = null;
    _stopLiveLocation(DateTime.now());
  }

  /// After an exit alert, shares where the user is about every 5 seconds
  /// until a valid reading shows them back inside.
  void _updateLiveLocation(LocationReading reading, SafeZoneStatus status) {
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    if (repository == null || userId == null) return;
    // "I'm out": the user is back well inside the zone after being away,
    // or has stayed inside near its edge for [backHomeAfter]; otherwise
    // shared about every 5 seconds.
    if (_outing != null) {
      final insideZone = status == SafeZoneStatus.inside && _placeName == null;
      if (insideZone && _outingLeft) {
        _backInsideSince ??= reading.timestamp;
      } else {
        _backInsideSince = null;
      }
      final since = _backInsideSince;
      final distance = _distanceMetres;
      final radius = _zone?.radiusMetres;
      final wellInside =
          since != null &&
          distance != null &&
          radius != null &&
          distance + reading.accuracyMetres <= radius * wellInsideShare;
      final backHome =
          wellInside ||
          (since != null &&
              reading.timestamp.difference(since) >= backHomeAfter);
      if (!isOut || backHome) {
        endOuting();
      } else {
        if ((status != SafeZoneStatus.inside || _placeName != null) &&
            !_outingLeft) {
          _outingLeft = true;
          _saveOuting();
        }
        final last = _liveSharedAt;
        if (last == null ||
            reading.timestamp.difference(last) >= liveInterval) {
          _shareOuting(reading.timestamp);
        }
        return;
      }
    }
    if (status == SafeZoneStatus.outsideAlerted) {
      final last = _liveSharedAt;
      if (last != null && reading.timestamp.difference(last) < liveInterval) {
        return;
      }
      _liveSharedAt = reading.timestamp;
      _liveActive = true;
      if (_zone?.schedule != null) {
        _windowTimer ??= Timer.periodic(
          const Duration(minutes: 1),
          (_) => checkWatchingTime(),
        );
      }
      unawaited(
        _shareSafely(
          () => repository.share(
            LiveLocation(
              elderlyUserId: userId,
              latitude: reading.latitude,
              longitude: reading.longitude,
              accuracyMetres: reading.accuracyMetres,
              updatedAt: reading.timestamp,
            ),
          ),
        ),
      );
    } else if (status == SafeZoneStatus.inside) {
      _stopLiveLocation(reading.timestamp);
    }
  }

  void _stopLiveLocation(DateTime at) {
    _windowTimer?.cancel();
    _windowTimer = null;
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    if (!_liveActive || repository == null || userId == null) return;
    _liveActive = false;
    _liveSharedAt = null;
    unawaited(_shareSafely(() => repository.stop(userId, at)));
  }

  static Future<void> _shareSafely(Future<void> Function() write) async {
    try {
      await write();
    } catch (e) {
      // Firestore retries queued writes; the next reading shares again.
      debugPrint('Live location not shared: $e');
    }
  }

  Future<void> _onReading(LocationReading reading) async {
    final zone = _zone;
    final monitor = _monitor;
    final userId = _elderlyUserId;
    if (zone == null || monitor == null || userId == null) return;
    // Another account signed in (or the zone moved) while this reading was
    // being handled: what is left of it is dropped.
    bool stillCurrent() =>
        _elderlyUserId == userId && identical(_monitor, monitor);

    // Outside the watching times: no exit alerts, and an exit's location
    // sharing stops (an SOS share carries on). An "I'm out" the user
    // started still uses the fix, so the family sees where they are.
    if (!zone.isWatchedAt(reading.timestamp)) {
      _stopLiveLocation(reading.timestamp);
      if (_outing != null && reading.accuracyMetres <= 100) {
        _latitude = reading.latitude;
        _longitude = reading.longitude;
        _accuracyMetres = reading.accuracyMetres;
        _lastCheckedAt = reading.timestamp;
        final last = _liveSharedAt;
        if (isOut &&
            (last == null ||
                reading.timestamp.difference(last) >= liveInterval)) {
          _shareOuting(reading.timestamp);
        }
      }
      notifyListeners();
      return;
    }
    final check = monitor.evaluate(reading);
    if (!check.isValid) {
      // Too inaccurate: never used to confirm an exit (constraint C7).
      _problem = SafeZoneProblem.inaccurateLocation;
      notifyListeners();
      return;
    }
    // An older fix delivered late: the status and the map stay as they are.
    if (check.isStale) return;
    final previousStatus = zone.lastKnownState;
    _problem = null;
    _status = check.status;
    _placeName = check.placeName;
    _distanceMetres = check.distanceMetres;
    _latitude = reading.latitude;
    _longitude = reading.longitude;
    _accuracyMetres = reading.accuracyMetres;
    _bearingDegrees = _bearing(
      zone.centreLatitude,
      zone.centreLongitude,
      reading.latitude,
      reading.longitude,
    );
    _lastCheckedAt = reading.timestamp;
    notifyListeners();

    if (check.exitConfirmed) {
      await _handleConfirmedExit(zone, reading, check, monitor);
    }
    if (!stillCurrent()) return;
    _updateLiveLocation(reading, check.status);
    // "Outside, alerted" is stored only once its event is saved, so after a
    // restart an unsaved exit is confirmed (and saved) again.
    final stored = monitor.exitPending ? SafeZoneStatus.leaving : check.status;
    if (stored != previousStatus) {
      final current = _zone;
      await _safeZoneRepository.updateMonitoringState(
        current != null && current.safeZoneId == zone.safeZoneId
            ? current
            : zone,
        stored,
        reading.timestamp,
      );
    }
  }

  /// The exit already warned about on this phone (its idempotency key),
  /// so a retried save does not warn again.
  String? _warnedExitKey;

  Future<void> _handleConfirmedExit(
    SafeZone zone,
    LocationReading reading,
    SafeZoneCheck check,
    SafeZoneMonitor monitor,
  ) async {
    // The user told their family they are out: leaving is expected, so
    // no exit alert is sent (the family already sees where they are).
    if (isOut) {
      monitor.exitRecorded();
      return;
    }
    final l10n = _strings();
    final key =
        '${zone.safeZoneId}-exit-'
        '${check.exitStartedAt!.millisecondsSinceEpoch}';
    try {
      await _recordExit(zone, reading, key);
      // Saved: the monitor stops confirming this exit.
      monitor.exitRecorded();
    } catch (e) {
      // Tried again on the next outside reading; the user is still warned.
      debugPrint('Safe-Zone exit not saved yet: $e');
    }
    // Someone else signed in meanwhile: this warning was not for them.
    if (_elderlyUserId != zone.elderlyUserId) return;
    if (_warnedExitKey == key) return;
    _warnedExitKey = key;
    // The user said they are out: no warning on their own phone.
    if (isOut) return;
    _voiceAssistanceService.speak(
      l10n.safeZoneExitWarning,
      priority: SpeechPriority.safeZone,
    );
    try {
      await _notificationService.showSafetyAlert(
        id: NotificationService.safeZoneAlertId,
        title: l10n.safeZoneAlertTitle(zone.name),
        body: l10n.safeZoneExitWarning,
      );
    } on Exception catch (e) {
      // The in-app and spoken warnings still reach the user.
      debugPrint('Safe-Zone notification failed: $e');
    }
  }

  Future<void> _recordExit(
    SafeZone zone,
    LocationReading reading,
    String key,
  ) async {
    await _safetyEventRepository.recordEvent(
      SafetyEvent(
        eventId: _uuid.v4(),
        elderlyUserId: zone.elderlyUserId,
        safeZoneId: zone.safeZoneId,
        eventType: SafetyEventType.safeZoneExit,
        triggerSource: 'location_monitor',
        triggeredAt: reading.timestamp,
        latitude: reading.latitude,
        longitude: reading.longitude,
        locationAccuracy: reading.accuracyMetres,
        zoneLatitude: zone.centreLatitude,
        zoneLongitude: zone.centreLongitude,
        zoneRadiusMetres: zone.radiusMetres,
        detail: isOut ? OutingText.detailFor(_outing!) : null,
        idempotencyKey: key,
      ),
    );
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _windowTimer?.cancel();
    _stopReadings();
    _zoneSubscription?.cancel();
    _eventsSubscription?.cancel();
    super.dispose();
  }

  /// Initial bearing from one point to another, in degrees from north.
  static double _bearing(double lat1, double lon1, double lat2, double lon2) {
    double rad(double d) => d * math.pi / 180;
    final dLon = rad(lon2 - lon1);
    final y = math.sin(dLon) * math.cos(rad(lat2));
    final x =
        math.cos(rad(lat1)) * math.sin(rad(lat2)) -
        math.sin(rad(lat1)) * math.cos(rad(lat2)) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }
}
