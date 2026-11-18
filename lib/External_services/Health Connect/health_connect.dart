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
