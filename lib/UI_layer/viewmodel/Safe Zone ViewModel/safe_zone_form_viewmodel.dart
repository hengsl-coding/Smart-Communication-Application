import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_monitor.dart';
import '../../../Data_layer/service/Location Service/location.dart';
import '../form_validators.dart';
import 'safe_zone_problem.dart';

/// Create / edit form for the Safe Zone (FR2.1, FR2.2). The centre comes
/// from the phone's current location, so no map service is needed.
class SafeZoneFormViewModel extends ChangeNotifier {
  SafeZoneFormViewModel({
    required this._safeZoneRepository,
    required this._locationService,
    required this.elderlyUserId,
    required String defaultName,
    this.existing,
    this._uuid = const Uuid(),
  }) : name = existing?.name ?? defaultName,
       _radiusMetres = existing?.radiusMetres ?? 200,
       _startMonitoring = existing?.monitoringEnabled ?? true;

  static const List<int> radiusOptions = [100, 200, 500, 1000];

  final SafeZoneRepository _safeZoneRepository;
  final LocationService _locationService;
  final Uuid _uuid;
  final String elderlyUserId;
  final SafeZone? existing;

  String name;
  int _radiusMetres;
  bool _startMonitoring;
  LocationReading? _capturedCentre;
  bool _isLocating = false;
  bool _isSaving = false;
  SafeZoneProblem? _locationProblem;

  bool get isEditing => existing != null;
  int get radiusMetres => _radiusMetres;
  bool get startMonitoring => _startMonitoring;
  bool get isLocating => _isLocating;
  bool get isSaving => _isSaving;
  SafeZoneProblem? get locationProblem => _locationProblem;

  /// The centre just captured in this form, if any.
  LocationReading? get capturedCentre => _capturedCentre;

  bool get hasCentre => _capturedCentre != null || existing != null;

  FieldError? get nameError => FormValidators.required(name);

  FieldError? get centreError => hasCentre ? null : FieldError.locationRequired;

  bool get isValid => nameError == null && centreError == null;

  void setRadius(int metres) {
    _radiusMetres = metres;
    notifyListeners();
  }

  void setStartMonitoring(bool value) {
    _startMonitoring = value;
    notifyListeners();
  }

  String? _centreLabel;

  /// The address of a centre chosen on the map or by search.
  String? get centreLabel => _centreLabel;

  /// Uses a point found by its address or tapped on the map as the centre,
  /// so the zone can be set up without being there.
  void chooseCentre(double latitude, double longitude, String label) {
    _capturedCentre = LocationReading(
      latitude: latitude,
      longitude: longitude,
      accuracyMetres: 0,
      timestamp: DateTime.now(),
    );
    _centreLabel = label;
    _locationProblem = null;
    notifyListeners();
  }

  /// Uses the phone's current location as the Safe-Zone centre.
  Future<void> useCurrentLocation() async {
    _isLocating = true;
    _locationProblem = null;
    notifyListeners();
    try {
      final access = await _locationService.requestAccess();
      _locationProblem = SafeZoneProblem.fromAccess(access);
      if (_locationProblem != null) return;
      final reading = await _locationService.currentReading();
      if (reading.accuracyMetres > SafeZoneMonitor.maxAccuracyMetres) {
        _locationProblem = SafeZoneProblem.inaccurateLocation;
        return;
      }
      _capturedCentre = reading;
      _centreLabel = null;
    } on Exception {
      _locationProblem = SafeZoneProblem.locationUnavailable;
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  /// Stores the Safe Zone; returns it, or `null` when the form is invalid.
  /// Monitoring is switched on separately so permission is asked first.
  Future<SafeZone?> save() async {
    if (!isValid || _isSaving) return null;
    _isSaving = true;
    notifyListeners();
    try {
      final now = DateTime.now();
      final centre = _capturedCentre;
      final current = existing;
      final SafeZone zone;
      if (current == null) {
        zone = SafeZone(
          safeZoneId: _uuid.v4(),
          elderlyUserId: elderlyUserId,
          name: name.trim(),
          centreLatitude: centre!.latitude,
          centreLongitude: centre.longitude,
          radiusMetres: _radiusMetres,
          createdAt: now,
          updatedAt: now,
        );
      } else {
        final edited = current.copyWith(
          name: name.trim(),
          centreLatitude: centre?.latitude,
          centreLongitude: centre?.longitude,
          radiusMetres: _radiusMetres,
          updatedAt: now,
        );
        // A different area starts a fresh inside / outside check.
        zone = edited.hasSameAreaAs(current)
            ? edited
            : edited.copyWith(lastKnownState: SafeZoneStatus.unknown);
      }
      return await _safeZoneRepository.saveSafeZone(zone);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
