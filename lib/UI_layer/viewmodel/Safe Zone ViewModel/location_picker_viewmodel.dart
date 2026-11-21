import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_monitor.dart';
import '../../../Data_layer/service/Location Service/location.dart';
import '../../../Data_layer/service/Place Search Service/place_search.dart';
import 'safe_zone_problem.dart';

export '../../../Data_layer/service/Place Search Service/place_search.dart'
    show FoundPlace;

/// Choosing where a safe place is without going there: search its address,
/// tap the map, or use where the phone is now.
class LocationPickerViewModel extends ChangeNotifier {
  LocationPickerViewModel({
    required this._places,
    required this._locationService,
    FoundPlace? initial,
  }) : _chosen = initial;

  final PlaceSearchService _places;
  final LocationService _locationService;

  FoundPlace? _chosen;
  List<FoundPlace> _results = const [];
  bool _searching = false;
  bool _searched = false;
  bool _locating = false;
  SafeZoneProblem? _problem;
  int _search = 0;
  bool _disposed = false;

  /// The place chosen so far.
  FoundPlace? get chosen => _chosen;
  List<FoundPlace> get results => _results;
  bool get isSearching => _searching;

  /// A search was done and found nothing.
  bool get nothingFound => _searched && !_searching && _results.isEmpty;
  bool get isLocating => _locating;
  SafeZoneProblem? get problem => _problem;
  bool get canSearch => _places.isAvailable;

  /// Looks up [text]; the first match is chosen, the others are listed.
  Future<void> search(String text) async {
    final id = ++_search;
    _searching = true;
    _searched = true;
    notifyListeners();
    final found = await _places.search(text);
    if (_disposed || id != _search) return;
    _searching = false;
    _results = found;
    if (found.isNotEmpty) _chosen = found.first;
    notifyListeners();
  }

  /// One of the search results.
  void choose(FoundPlace place) {
    _chosen = place;
    notifyListeners();
  }

  /// A point tapped on the map; its address follows when known.
  Future<void> chooseOnMap(double latitude, double longitude) async {
    final label = _coordinates(latitude, longitude);
    _chosen = FoundPlace(
      latitude: latitude,
      longitude: longitude,
      label: label,
    );
    _results = const [];
    notifyListeners();
    final address = await _places.describe(latitude, longitude);
    if (_disposed || address == null) return;
    // Still the same point.
    if (_chosen?.latitude == latitude && _chosen?.longitude == longitude) {
      _chosen = FoundPlace(
        latitude: latitude,
        longitude: longitude,
        label: address,
      );
      notifyListeners();
    }
  }

  /// Where the phone is now.
  Future<void> useCurrentLocation() async {
    _locating = true;
    _problem = null;
    notifyListeners();
    try {
      final access = await _locationService.requestAccess();
      _problem = SafeZoneProblem.fromAccess(access);
      if (_problem != null) return;
      final reading = await _locationService.currentReading();
      if (reading.accuracyMetres > SafeZoneMonitor.maxAccuracyMetres) {
        _problem = SafeZoneProblem.inaccurateLocation;
        return;
      }
      await chooseOnMap(reading.latitude, reading.longitude);
    } on Exception {
      _problem = SafeZoneProblem.locationUnavailable;
    } finally {
      _locating = false;
      if (!_disposed) notifyListeners();
    }
  }

  static String _coordinates(double latitude, double longitude) =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
