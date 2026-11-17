import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Health Repository/health_reading.dart';

export '../../../Data_layer/repository/Health Repository/health_reading.dart';

/// The elderly user's health readings: added in a few taps, with the latest
/// of each kind, a short trend, and a warning when one is out of the usual
/// range. The last two weeks are shared with caregivers in the well-being
/// summary ([_share]).
class HealthViewModel extends ChangeNotifier {
  HealthViewModel(
    this._repository, {
    required this._share,
    this._clock = DateTime.now,
  });

  final HealthRepository _repository;

  /// Publishes recent readings to caregivers (well-being summary).
  final void Function(List<HealthReading> recent) _share;
  final DateTime Function() _clock;

  /// How far back readings are shared with caregivers.
  static const Duration sharedFor = Duration(days: 14);

  String? _userId;
  List<HealthReading> _readings = const [];

  /// Newest first.
  List<HealthReading> get readings => _readings;

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _userId = elderlyUserId;
    _readings = elderlyUserId == null
        ? const []
        : _repository.readingsFor(elderlyUserId);
    notifyListeners();
    if (elderlyUserId != null) _publish();
  }

  HealthReading? latest(HealthType type) =>
      _readings.where((r) => r.type == type).firstOrNull;

  /// Up to [count] readings of [type], oldest first (for the trend line).
  List<HealthReading> trend(HealthType type, {int count = 10}) {
    final list = _readings.where((r) => r.type == type).take(count).toList();
    return list.reversed.toList();
  }

  Future<HealthReading?> add(
    HealthType type,
    double value, {
    double? value2,
  }) async {
    final userId = _userId;
    if (userId == null) return null;
    final reading = await _repository.add(
      userId: userId,
      type: type,
      value: value,
      value2: value2,
      at: _clock(),
    );
    _readings = [reading, ..._readings];
    notifyListeners();
    _publish();
    return reading;
  }

  Future<void> delete(HealthReading reading) async {
    await _repository.delete(reading.readingId);
    _readings = [
      for (final r in _readings)
        if (r.readingId != reading.readingId) r,
    ];
    notifyListeners();
    _publish();
  }

  void _publish() {
    final since = _clock().subtract(sharedFor);
    _share(
      [
        for (final r in _readings)
          if (r.measuredAt.isAfter(since)) r,
      ].take(60).toList(),
    );
  }
}
