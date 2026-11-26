import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

/// Whether Google's Health Connect can be used on this phone.
enum HealthConnectStatus {
  /// Not supported here (old Android, or no Google services).
  unavailable,

  /// Supported, but the Health Connect app needs installing or updating.
  needsInstall,
  available,
}

/// One sleep period read from Health Connect.
typedef HcSleep = ({DateTime from, DateTime to});

/// One meal or drink read from Health Connect.
typedef HcMeal = ({String name, double kcal, DateTime at});

/// One measurement from a watch (heart rate in beats a minute, blood
/// oxygen in per cent), with the app that wrote it (e.g. Mi Fitness).
typedef HcSample = ({DateTime at, double value, String source});

/// A stage of sleep recorded by a watch.
enum HcSleepStage { awake, light, deep, rem }

/// One stretch of sleep in a single stage.
typedef HcStage = ({DateTime from, DateTime to, HcSleepStage stage});

/// Gateway to Google Health Connect (the `health` plugin): reads the steps,
/// sleep, calories burned and meals that other apps and watches record
/// (Google Fit, Samsung Health, Fitbit, ...). Read only; nothing is
/// written. Every call returns nothing rather than failing, so the Health
/// tab keeps working with the phone's own data.
class HealthConnectExternal {
  HealthConnectExternal({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static const List<HealthDataType> types = [
    HealthDataType.STEPS,
    HealthDataType.SLEEP_SESSION,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.NUTRITION,
  ];

  /// What a smart watch (Xiaomi Watch through Mi Fitness, Samsung, Fitbit,
  /// ...) writes to Health Connect. Asked for separately, so an existing
  /// Health Connect link keeps working without them.
  static const List<HealthDataType> watchTypes = [
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
  ];

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  Future<HealthConnectStatus> status() async {
    try {
      await _configure();
      return switch (await _health.getHealthConnectSdkStatus()) {
        HealthConnectSdkStatus.sdkAvailable => HealthConnectStatus.available,
        HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
          HealthConnectStatus.needsInstall,
        _ => HealthConnectStatus.unavailable,
      };
    } catch (e) {
      debugPrint('Health Connect status unknown: $e');
      return HealthConnectStatus.unavailable;
    }
  }

  /// Opens the Play Store page of the Health Connect app.
  Future<void> install() async {
    try {
      await _health.installHealthConnect();
    } catch (e) {
      debugPrint('Health Connect install failed: $e');
    }
  }

  Future<bool> hasAccess() async {
    try {
      await _configure();
      return await _health.hasPermissions(types) ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Shows Health Connect's own permission screen.
  Future<bool> requestAccess() async {
    try {
      await _configure();
      return await _health.requestAuthorization(types);
    } catch (e) {
      debugPrint('Health Connect access failed: $e');
      return false;
    }
  }

  Future<bool> hasWatchAccess() async {
    try {
      await _configure();
      return await _health.hasPermissions(watchTypes) ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Shows Health Connect's permission screen for the watch data (and the
  /// everyday data, if not allowed yet).
  Future<bool> requestWatchAccess() async {
    try {
      await _configure();
      final ok = await _health.requestAuthorization([...types, ...watchTypes]);
      if (ok) await _allowBackgroundReads();
      return ok;
    } catch (e) {
      debugPrint('Health Connect watch access failed: $e');
      return false;
    }
  }

  /// Lets the watch be read while PulseChat is not on screen (needed for
  /// alerts to caregivers). Optional: without it, the watch is read when
  /// the app is opened.
  Future<void> _allowBackgroundReads() async {
    try {
      if (!await _health.isHealthDataInBackgroundAvailable()) return;
      if (await _health.isHealthDataInBackgroundAuthorized()) return;
      await _health.requestHealthDataInBackgroundAuthorization();
    } catch (e) {
      debugPrint('Health Connect background reads not allowed: $e');
    }
  }

  Future<List<HcSample>> heartRates(DateTime from, DateTime to) =>
      _samples(HealthDataType.HEART_RATE, from, to);

  Future<List<HcSample>> restingHeartRates(DateTime from, DateTime to) =>
      _samples(HealthDataType.RESTING_HEART_RATE, from, to);

  /// Blood oxygen in per cent (0-100).
  Future<List<HcSample>> bloodOxygen(DateTime from, DateTime to) async => [
    for (final s in await _samples(HealthDataType.BLOOD_OXYGEN, from, to))
      // Some sources give a fraction (0.97) instead of a percentage.
      (
        at: s.at,
        value: s.value <= 1 ? s.value * 100 : s.value,
        source: s.source,
      ),
  ];

  Future<List<HcStage>> sleepStages(DateTime from, DateTime to) async {
    const stages = {
      HealthDataType.SLEEP_AWAKE: HcSleepStage.awake,
      HealthDataType.SLEEP_LIGHT: HcSleepStage.light,
      HealthDataType.SLEEP_DEEP: HcSleepStage.deep,
      HealthDataType.SLEEP_REM: HcSleepStage.rem,
    };
    return [
      for (final MapEntry(key: type, value: stage) in stages.entries)
        for (final p in await _read(type, from, to))
          (from: p.dateFrom, to: p.dateTo, stage: stage),
    ];
  }

  Future<List<HcSample>> _samples(
    HealthDataType type,
    DateTime from,
    DateTime to,
  ) async => [
    for (final p in await _read(type, from, to))
      if (p.value case final NumericHealthValue v)
        (
          at: p.dateFrom,
          value: v.numericValue.toDouble(),
          source: p.sourceName.isNotEmpty ? p.sourceName : p.sourceId,
        ),
  ];

  Future<int?> steps(DateTime from, DateTime to) async {
    try {
      return await _health.getTotalStepsInInterval(from, to);
    } catch (e) {
      debugPrint('Health Connect steps failed: $e');
      return null;
    }
  }

  Future<List<HcSleep>> sleep(DateTime from, DateTime to) async {
    final points = await _read(HealthDataType.SLEEP_SESSION, from, to);
    return [for (final p in points) (from: p.dateFrom, to: p.dateTo)];
  }

  /// Total calories burned (resting and active), in kcal.
  Future<double?> caloriesBurned(DateTime from, DateTime to) async {
    final points = await _read(HealthDataType.TOTAL_CALORIES_BURNED, from, to);
    if (points.isEmpty) return null;
    return points.fold<double>(0, (sum, p) {
      final v = p.value;
      return v is NumericHealthValue ? sum + v.numericValue.toDouble() : sum;
    });
  }

  Future<List<HcMeal>> meals(DateTime from, DateTime to) async {
    final points = await _read(HealthDataType.NUTRITION, from, to);
    return [
      for (final p in points)
        if (p.value case final NutritionHealthValue n when n.calories != null)
          (name: n.name ?? '', kcal: n.calories!, at: p.dateFrom),
    ];
  }

  Future<List<HealthDataPoint>> _read(
    HealthDataType type,
    DateTime from,
    DateTime to,
  ) async {
    try {
      return await _health.getHealthDataFromTypes(
        types: [type],
        startTime: from,
        endTime: to,
      );
    } catch (e) {
      debugPrint('Health Connect $type failed: $e');
      return const [];
    }
  }
}
