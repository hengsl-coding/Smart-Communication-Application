import 'package:uuid/uuid.dart';

import '../../service/Local Database Service/local_database.dart';

/// What was measured.
enum HealthType {
  /// Systolic / diastolic, mmHg.
  bloodPressure,

  /// mmol/L.
  bloodSugar,

  /// Beats a minute.
  heartRate,

  /// kg.
  weight,

  /// Oxygen saturation (SpO2), %, e.g. from a fingertip oximeter.
  bloodOxygen,
}

/// The values a person could really have, so a misheard or mistyped
/// number is not saved: (lowest, highest) for [HealthReading.value], and
/// for the diastolic of a blood pressure.
const Map<HealthType, (double, double)> healthValueRange = {
  HealthType.bloodPressure: (50, 260),
  HealthType.bloodSugar: (1, 35),
  HealthType.heartRate: (25, 250),
  HealthType.weight: (20, 300),
  HealthType.bloodOxygen: (50, 100),
};
const (double, double) diastolicRange = (30, 160);

/// Whether [value] (and [value2] for a blood pressure) can be saved as a
/// [type] reading.
bool isPlausibleReading(HealthType type, double value, [double? value2]) {
  final (low, high) = healthValueRange[type]!;
  if (value < low || value > high) return false;
  if (type != HealthType.bloodPressure) return true;
  final (dLow, dHigh) = diastolicRange;
  return value2 != null && value2 >= dLow && value2 <= dHigh && value2 < value;
}

/// How a reading compares with common adult ranges. Not a diagnosis: a
/// prompt to rest and measure again, or to call a doctor.
enum HealthFlag { normal, low, high, urgent }

/// One measurement the elderly user typed in.
class HealthReading {
  const HealthReading({
    required this.readingId,
    required this.userId,
    required this.type,
    required this.value,
    required this.measuredAt,
    this.value2,
  });

  factory HealthReading.fromMap(Map<String, dynamic> map) => HealthReading(
    readingId: map['readingId'] as String,
    userId: map['userId'] as String,
    type: HealthType.values.byName(map['type'] as String),
    value: (map['value'] as num).toDouble(),
    value2: (map['value2'] as num?)?.toDouble(),
    measuredAt: DateTime.parse(map['measuredAt'] as String),
  );

  final String readingId;
  final String userId;
  final HealthType type;

  /// Systolic for blood pressure.
  final double value;

  /// Diastolic for blood pressure.
  final double? value2;
  final DateTime measuredAt;

  /// Common adult ranges (e.g. Malaysian CPG / WHO): blood pressure high at
  /// 140/90, see a doctor now at 180/120, low under 90/60; blood sugar low
  /// under 4.0, high over 11.0, very high from 20.0 mmol/L; heart rate low
  /// under 50, high over 110, very fast from 130 a minute; blood oxygen low
  /// under 95%, see a doctor now under 90%. Weight has no
  /// warning.
  HealthFlag get flag {
    switch (type) {
      case HealthType.bloodPressure:
        final dia = value2 ?? 0;
        if (value >= 180 || dia >= 120) return HealthFlag.urgent;
        if (value >= 140 || dia >= 90) return HealthFlag.high;
        if (value < 90 || (value2 != null && dia < 60)) return HealthFlag.low;
        return HealthFlag.normal;
      case HealthType.bloodSugar:
        if (value >= 20 || value < 3) return HealthFlag.urgent;
        if (value > 11) return HealthFlag.high;
        if (value < 4) return HealthFlag.low;
        return HealthFlag.normal;
      case HealthType.heartRate:
        if (value >= 130 || value < 40) return HealthFlag.urgent;
        if (value > 110) return HealthFlag.high;
        if (value < 50) return HealthFlag.low;
        return HealthFlag.normal;
      case HealthType.weight:
        return HealthFlag.normal;
      case HealthType.bloodOxygen:
        if (value < 90) return HealthFlag.urgent;
        if (value < 95) return HealthFlag.low;
        return HealthFlag.normal;
    }
  }

  /// "130/85", "6.2", "72", "58.5".
  String get display => switch (type) {
    HealthType.bloodPressure => '${value.round()}/${(value2 ?? 0).round()}',
    HealthType.bloodSugar || HealthType.weight =>
      value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), ''),
    HealthType.heartRate || HealthType.bloodOxygen => '${value.round()}',
  };

  Map<String, dynamic> toMap() => {
    'readingId': readingId,
    'userId': userId,
    'type': type.name,
    'value': value,
    'value2': value2,
    'measuredAt': measuredAt.toIso8601String(),
  };
}

/// Health readings, kept on the phone (shared with caregivers in the
/// well-being summary when the user allows it).
class HealthRepository {
  HealthRepository(this.localDatabaseService, {this._uuid = const Uuid()});

  final LocalDatabaseService localDatabaseService;
  final Uuid _uuid;

  static const String collection = 'health_readings';

  /// Most readings kept per user.
  static const int _max = 500;

  /// The user's readings, newest first.
  List<HealthReading> readingsFor(String userId) => [
    for (final map in localDatabaseService.getCollection(collection))
      if (map['userId'] == userId) HealthReading.fromMap(map),
  ]..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));

  Future<HealthReading> add({
    required String userId,
    required HealthType type,
    required double value,
    double? value2,
    required DateTime at,
  }) async {
    final reading = HealthReading(
      readingId: _uuid.v4(),
      userId: userId,
      type: type,
      value: value,
      value2: value2,
      measuredAt: at,
    );
    final all = localDatabaseService.getCollection(collection);
    final mine = all.where((r) => r['userId'] == userId).length;
    await localDatabaseService.setCollection(collection, [
      // Oldest of this user's dropped beyond [_max].
      ...all.skip(mine >= _max ? 1 : 0),
      reading.toMap(),
    ]);
    return reading;
  }

  Future<void> delete(String readingId) =>
      localDatabaseService.setCollection(collection, [
        for (final map in localDatabaseService.getCollection(collection))
          if (map['readingId'] != readingId) map,
      ]);
}
