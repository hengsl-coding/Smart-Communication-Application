import '../../service/Local Database Service/local_database.dart';

/// Trials used to choose the thresholds are kept apart from the trials used
/// to validate them (Chapter 3 §3.1.1).
enum TrialSet { calibration, validation }

enum TrialActivity {
  walking(expectedFall: false),
  sittingDown(expectedFall: false),
  standingUp(expectedFall: false),
  lyingDown(expectedFall: false),
  phoneMoved(expectedFall: false),
  phonePutDown(expectedFall: false),
  simulatedFallForward(expectedFall: true),
  simulatedFallBackward(expectedFall: true),
  simulatedFallSideways(expectedFall: true);

  const TrialActivity({required this.expectedFall});

  final bool expectedFall;
}

enum PhonePlacement { trouserPocket, hand, waistBag, shirtPocket }

/// One recorded trial: what was done, how the phone was carried, the peak
/// readings, and whether the detector reported a possible fall.
class CalibrationTrial {
  const CalibrationTrial({
    required this.trialId,
    required this.set,
    required this.activity,
    required this.placement,
    required this.peakAcceleration,
    required this.peakRotation,
    required this.detected,
    required this.recordedAt,
  });

  final String trialId;
  final TrialSet set;
  final TrialActivity activity;
  final PhonePlacement placement;
  final double peakAcceleration;
  final double peakRotation;
  final bool detected;
  final DateTime recordedAt;

  bool get expectedFall => activity.expectedFall;
  bool get isCorrect => detected == expectedFall;

  Map<String, dynamic> toMap() => {
    'trialId': trialId,
    'set': set.name,
    'activity': activity.name,
    'placement': placement.name,
    'peakAcceleration': peakAcceleration,
    'peakRotation': peakRotation,
    'detected': detected,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory CalibrationTrial.fromMap(Map<String, dynamic> map) =>
      CalibrationTrial(
        trialId: map['trialId'] as String,
        set: TrialSet.values.byName(map['set'] as String),
        activity: TrialActivity.values.byName(map['activity'] as String),
        placement: PhonePlacement.values.byName(map['placement'] as String),
        peakAcceleration: (map['peakAcceleration'] as num).toDouble(),
        peakRotation: (map['peakRotation'] as num).toDouble(),
        detected: map['detected'] as bool,
        recordedAt: DateTime.parse(map['recordedAt'] as String),
      );
}

/// Detection rate on simulated falls and false-alarm rate on normal
/// activities for one set of trials.
class TrialSummary {
  TrialSummary(Iterable<CalibrationTrial> trials)
    : falls = trials.where((t) => t.expectedFall).length,
      fallsDetected = trials.where((t) => t.expectedFall && t.detected).length,
      normal = trials.where((t) => !t.expectedFall).length,
      falseAlarms = trials.where((t) => !t.expectedFall && t.detected).length;

  /// Prototype targets (Chapter 3 §3.1.1).
  static const double detectionTarget = 0.9;
  static const double falseAlarmLimit = 0.1;

  /// Minimum trials per set required by Chapter 3 §3.1.1.
  static const int minimumFalls = 20;
  static const int minimumNormal = 40;

  final int falls;
  final int fallsDetected;
  final int normal;
  final int falseAlarms;

  double? get detectionRate => falls == 0 ? null : fallsDetected / falls;
  double? get falseAlarmRate => normal == 0 ? null : falseAlarms / normal;

  bool get meetsDetectionTarget => (detectionRate ?? 0) >= detectionTarget;
  bool get meetsFalseAlarmLimit =>
      falseAlarmRate != null && falseAlarmRate! <= falseAlarmLimit;
  bool get hasEnoughTrials => falls >= minimumFalls && normal >= minimumNormal;
}

/// Stores calibration trials on this phone only (test data, not synced).
class CalibrationTrialRepository {
  final LocalDatabaseService localDatabaseService;

  CalibrationTrialRepository(this.localDatabaseService);

  static const String _collection = 'calibration_trials';

  /// Oldest first.
  Stream<List<CalibrationTrial>> watchTrials() async* {
    yield _readAll();
    yield* localDatabaseService
        .collectionChanges(_collection)
        .map((_) => _readAll());
  }

  Future<void> save(CalibrationTrial trial) =>
      localDatabaseService.setCollection(_collection, [
        for (final t in _readAll())
          if (t.trialId != trial.trialId) t.toMap(),
        trial.toMap(),
      ]);

  Future<void> delete(String trialId) =>
      localDatabaseService.setCollection(_collection, [
        for (final t in _readAll())
          if (t.trialId != trialId) t.toMap(),
      ]);

  /// All trials as CSV for the testing chapter.
  String toCsv(List<CalibrationTrial> trials) => [
    'trial,set,activity,placement,expected,detected,correct,'
        'peak_acceleration_ms2,peak_rotation_rads,recorded_at',
    for (final (i, t) in trials.indexed)
      [
        i + 1,
        t.set.name,
        t.activity.name,
        t.placement.name,
        t.expectedFall ? 'fall' : 'no_fall',
        t.detected ? 'fall' : 'no_fall',
        t.isCorrect ? 'yes' : 'no',
        t.peakAcceleration.toStringAsFixed(2),
        t.peakRotation.toStringAsFixed(2),
        t.recordedAt.toIso8601String(),
      ].join(','),
  ].join('\n');

  List<CalibrationTrial> _readAll() =>
      localDatabaseService
          .getCollection(_collection)
          .map(CalibrationTrial.fromMap)
          .toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
}
