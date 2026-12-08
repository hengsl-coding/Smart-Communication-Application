import '../../../External_services/Health Connect/health_connect.dart';
import '../../../External_services/Pedometer/pedometer.dart';

export '../../../External_services/Health Connect/health_connect.dart'
    show HealthConnectStatus, HcSleep, HcMeal, HcSample, HcSleepStage, HcStage;

/// The phone's step counter.
class StepCounterService {
  StepCounterService(this._external);

  final PedometerExternal _external;

  Stream<int> totals() => _external.stepCounts();
  Future<bool> hasPermission() => _external.hasPermission();
  Future<bool> requestPermission() => _external.requestPermission();
}

/// Steps, sleep, calories burned and meals from Google Health Connect.
class HealthConnectService {
  HealthConnectService(this._external);

  final HealthConnectExternal _external;

  Future<HealthConnectStatus> status() => _external.status();
  Future<void> install() => _external.install();
  Future<bool> hasAccess() => _external.hasAccess();
  Future<bool> requestAccess() => _external.requestAccess();
  Future<int?> steps(DateTime from, DateTime to) => _external.steps(from, to);
  Future<List<HcSleep>> sleep(DateTime from, DateTime to) =>
      _external.sleep(from, to);
  Future<double?> caloriesBurned(DateTime from, DateTime to) =>
      _external.caloriesBurned(from, to);
  Future<List<HcMeal>> meals(DateTime from, DateTime to) =>
      _external.meals(from, to);

  // A smart watch's data, written to Health Connect by its own app
  // (e.g. Mi Fitness for a Xiaomi Watch).
  Future<bool> hasWatchAccess() => _external.hasWatchAccess();
  Future<bool> requestWatchAccess() => _external.requestWatchAccess();
  Future<List<HcSample>> heartRates(DateTime from, DateTime to) =>
      _external.heartRates(from, to);
  Future<List<HcSample>> restingHeartRates(DateTime from, DateTime to) =>
      _external.restingHeartRates(from, to);
  Future<List<HcSample>> bloodOxygen(DateTime from, DateTime to) =>
      _external.bloodOxygen(from, to);
  Future<List<HcStage>> sleepStages(DateTime from, DateTime to) =>
      _external.sleepStages(from, to);

  /// Debug builds only: a week of sample watch data, for presentations.
  Future<int?> writeDemoWeek(DateTime now) => _external.writeDemoWeek(now);
}
