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
import 'safe_zone_problem.dart';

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
  });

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

  /// How often the live location is shared while outside.
  static const Duration liveInterval = Duration(minutes: 1);
  DateTime? _liveSharedAt;
  bool _liveActive = false;

  StreamSubscription<SafeZone?>? _zoneSubscription;
  StreamSubscription<List<SafetyEvent>>? _eventsSubscription;
  StreamSubscription<LocationReading>? _readingSubscription;

  /// After the location stream failed, monitoring tries again after
  /// [retryAfter] (and on "Check now"), so a short location problem never
  /// leaves the Safe Zone unwatched with the switch still on.
  Timer? _retryTimer;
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
      final latest = _zone ?? zone;
      await _safeZoneRepository.saveSafeZone(
        latest.copyWith(
          extraPlaces: [
            ...latest.extraPlaces,
            SafePlace(
              placeId: _uuid.v4(),
              name: name.trim(),
              latitude: reading.latitude,
              longitude: reading.longitude,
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

  /// After an exit alert, shares where the user is about once a minute
  /// until a valid reading shows them back inside.
  void _updateLiveLocation(LocationReading reading, SafeZoneStatus status) {
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    if (repository == null || userId == null) return;
    if (status == SafeZoneStatus.outsideAlerted) {
      final last = _liveSharedAt;
      if (last != null && reading.timestamp.difference(last) < liveInterval) {
        return;
      }
      _liveSharedAt = reading.timestamp;
      _liveActive = true;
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
    if (zone == null || monitor == null) return;

    // Outside the watching times: readings are not used (no exit alerts).
    if (!zone.isWatchedAt(reading.timestamp)) {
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
    final previousStatus = zone.lastKnownState;
    _problem = null;
    _status = check.status;
    _placeName = check.placeName;
    _distanceMetres = check.distanceMetres;
    _latitude = reading.latitude;
    _longitude = reading.longitude;
    _bearingDegrees = _bearing(
      zone.centreLatitude,
      zone.centreLongitude,
      reading.latitude,
      reading.longitude,
    );
    _lastCheckedAt = reading.timestamp;
    notifyListeners();

    if (check.exitConfirmed) await _handleConfirmedExit(zone, reading, check);
    _updateLiveLocation(reading, check.status);
    if (check.status != previousStatus) {
      await _safeZoneRepository.updateMonitoringState(
        _zone ?? zone,
        check.status,
        reading.timestamp,
      );
    }
  }

  Future<void> _handleConfirmedExit(
    SafeZone zone,
    LocationReading reading,
    SafeZoneCheck check,
  ) async {
    final l10n = _strings();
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
        idempotencyKey:
            '${zone.safeZoneId}-exit-'
            '${check.exitStartedAt!.millisecondsSinceEpoch}',
      ),
    );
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

  @override
  void dispose() {
    _retryTimer?.cancel();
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
