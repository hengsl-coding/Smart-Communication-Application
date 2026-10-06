import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Emergency Repository/calibration_trial.dart';
import 'emergency_viewmodel.dart';

/// Records fall-detection calibration and validation trials (Chapter 3
/// §3.1.1): the tester picks the set, activity and phone placement, records
/// an 8-second window, and the trial is stored with its peak readings and
/// the detector's result.
class CalibrationViewModel extends ChangeNotifier {
  CalibrationViewModel({
    required this._repository,
    required this._emergency,
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  }) {
    _subscription = _repository.watchTrials().listen((trials) {
      _trials = trials;
      notifyListeners();
    });
  }

  final CalibrationTrialRepository _repository;
  final EmergencyViewModel _emergency;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Long enough for a fall plus the two seconds of reduced movement.
  static const int recordingSeconds = 8;

  late final StreamSubscription<List<CalibrationTrial>> _subscription;
  List<CalibrationTrial> _trials = const [];
  TrialSet set = TrialSet.calibration;
  TrialActivity activity = TrialActivity.walking;
  PhonePlacement placement = PhonePlacement.trouserPocket;
  Timer? _timer;
  int _secondsLeft = 0;
  CalibrationTrial? _lastTrial;

  List<CalibrationTrial> get trials => _trials;
  bool get isRecording => _timer != null;
  int get secondsLeft => _secondsLeft;
  CalibrationTrial? get lastTrial => _lastTrial;

  /// Fall detection must be on so the sensors are being read.
  bool get canRecord => _emergency.isMonitoringFalls && !isRecording;

  TrialSummary summaryFor(TrialSet set) =>
      TrialSummary(_trials.where((t) => t.set == set));

  void select({
    TrialSet? set,
    TrialActivity? activity,
    PhonePlacement? placement,
  }) {
    if (isRecording) return;
    this.set = set ?? this.set;
    this.activity = activity ?? this.activity;
    this.placement = placement ?? this.placement;
    notifyListeners();
  }

  /// Records one trial; returns `false` when fall detection is off.
  bool record() {
    if (!canRecord || !_emergency.startCapture()) return false;
    _lastTrial = null;
    _secondsLeft = recordingSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
    return true;
  }

  void _tick() {
    _secondsLeft--;
    if (_secondsLeft > 0) {
      notifyListeners();
      return;
    }
    _timer?.cancel();
    _timer = null;
    final capture = _emergency.stopCapture();
    if (capture == null) {
      notifyListeners();
      return;
    }
    final trial = CalibrationTrial(
      trialId: _uuid.v4(),
      set: set,
      activity: activity,
      placement: placement,
      peakAcceleration: capture.peakAcceleration,
      peakRotation: capture.peakRotation,
      detected: capture.detected,
      recordedAt: _clock(),
    );
    _lastTrial = trial;
    notifyListeners();
    unawaited(_repository.save(trial));
  }

  Future<void> delete(CalibrationTrial trial) =>
      _repository.delete(trial.trialId);

  String toCsv() => _repository.toCsv(_trials);

  @override
  void dispose() {
    _timer?.cancel();
    if (_emergency.isCapturing) _emergency.stopCapture();
    _subscription.cancel();
    super.dispose();
  }
}
