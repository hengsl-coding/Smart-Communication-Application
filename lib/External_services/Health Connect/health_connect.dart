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

  /// Sleep periods. Records that touch or overlap (some apps save each
  /// stage of a night as its own record) are joined into one night.
  Future<List<HcSleep>> sleep(DateTime from, DateTime to) async {
    final points = await _read(HealthDataType.SLEEP_SESSION, from, to);
    return mergeSleep([
      for (final p in points) (from: p.dateFrom, to: p.dateTo),
    ]);
  }

  /// Joins sleep periods less than 30 minutes apart into one.
  static List<HcSleep> mergeSleep(List<HcSleep> periods) {
    final sorted = [...periods]..sort((a, b) => a.from.compareTo(b.from));
    final merged = <HcSleep>[];
    for (final p in sorted) {
      final last = merged.lastOrNull;
      if (last != null &&
          !p.from.isAfter(last.to.add(const Duration(minutes: 30)))) {
        merged[merged.length - 1] = (
          from: last.from,
          to: p.to.isAfter(last.to) ? p.to : last.to,
        );
      } else {
        merged.add(p);
      }
    }
    return merged;
  }

  // ---------------------------------------------------------------------
  // Debug builds only: demo data for presentations.

  static const List<HealthDataType> _demoTypes = [
    HealthDataType.STEPS,
    HealthDataType.SLEEP_SESSION,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.NUTRITION,
  ];

  /// Writes the last 7 days of sample data to Health Connect, as a smart
  /// watch's app would: steps, sleep with its stages, heart rate, resting
  /// heart rate, blood oxygen, calories burned and meals. All values are
  /// normal for an older adult (no alerts). Running it again replaces the
  /// same records instead of adding more. Returns how many records were
  /// written, or `null` when writing was not allowed.
  Future<int?> writeDemoWeek(DateTime now) async {
    try {
      await _configure();
      final allowed = await _health.requestAuthorization(
        [..._demoTypes],
        permissions: [for (final _ in _demoTypes) HealthDataAccess.READ_WRITE],
      );
      if (!allowed) return null;
    } catch (e) {
      debugPrint('Health Connect demo access failed: $e');
      return null;
    }
    var written = 0;
    Future<void> put(
      HealthDataType type,
      double value,
      DateTime from,
      DateTime to,
    ) async {
      if (to.isAfter(now)) return;
      try {
        final ok = await _health.writeHealthData(
          value: value,
          type: type,
          startTime: from,
          endTime: to,
          clientRecordId:
              'pulsechat-demo-${type.name}-${from.millisecondsSinceEpoch}',
          clientRecordVersion: 1,
        );
        if (ok) written++;
      } catch (e) {
        debugPrint('Health Connect demo ${type.name} not written: $e');
      }
    }

    final today = DateTime(now.year, now.month, now.day);
    const stepsPerDay = [4800, 6200, 3900, 5600, 7100, 5200, 6400];
    const restingRates = [64, 63, 66, 62, 65, 63, 64];
    const meals = [
      ['Nasi lemak', 'Chicken rice', 'Fish soup with rice'],
      ['Roti canai', 'Mee soup', 'Steamed fish and vegetables'],
      ['Oats with banana', 'Nasi campur', 'Chicken porridge'],
      ['Half-boiled eggs and toast', 'Wantan mee', 'Tofu and vegetables'],
      ['Kaya toast', 'Vegetable fried rice', 'Herbal chicken soup'],
      ['Thosai', 'Yong tau foo', 'Grilled fish with rice'],
      ['Bread and milk', 'Economy rice', 'Lentil curry with rice'],
    ];
    const mealKcal = [420.0, 580.0, 480.0];
    const mealHours = [8, 13, 19];
    const mealTypes = [MealType.BREAKFAST, MealType.LUNCH, MealType.DINNER];

    for (var ago = 6; ago >= 0; ago--) {
      final day = today.subtract(Duration(days: ago));
      DateTime at(int hour, [int minute = 0]) =>
          day.add(Duration(hours: hour, minutes: minute));

      // Steps, hour by hour from 8 am to 8 pm (more in the morning walk).
      final total = stepsPerDay[ago];
      for (var h = 8; h < 20; h++) {
        final share = (h == 8 || h == 17 || h == 18) ? 2.0 : 2 / 3;
        await put(
          HealthDataType.STEPS,
          (total * share / 12).roundToDouble(),
          at(h),
          at(h + 1),
        );
      }

      // Last night's sleep (ending this morning), stage by stage.
      final bed = at(-1, 15 + ago * 5); // about 11 pm
      const stages = [
        (HealthDataType.SLEEP_LIGHT, 80),
        (HealthDataType.SLEEP_DEEP, 70),
        (HealthDataType.SLEEP_REM, 40),
        (HealthDataType.SLEEP_LIGHT, 85),
        (HealthDataType.SLEEP_AWAKE, 10),
        (HealthDataType.SLEEP_DEEP, 50),
        (HealthDataType.SLEEP_REM, 45),
        (HealthDataType.SLEEP_LIGHT, 30),
      ];
      var start = bed;
      for (final (type, minutes) in stages) {
        final end = start.add(Duration(minutes: minutes));
        await put(type, 0, start, end);
        start = end;
      }

      // Resting heart rate, in the morning.
      await put(
        HealthDataType.RESTING_HEART_RATE,
        restingRates[ago].toDouble(),
        at(6, 30),
        at(6, 30),
      );

      // Heart rate every 30 minutes while awake (yesterday and today).
      if (ago <= 1) {
        for (var m = 7 * 60; m <= 22 * 60; m += 30) {
          final hour = m / 60;
          final active = (hour >= 8 && hour < 9) || (hour >= 17 && hour < 18);
          final bpm = active ? 88 + (m % 7) : 68 + (m % 11);
          await put(
            HealthDataType.HEART_RATE,
            bpm.toDouble(),
            at(0, m),
            at(0, m),
          );
        }
        // Blood oxygen every 2 hours.
        for (var h = 0; h < 24; h += 2) {
          await put(
            HealthDataType.BLOOD_OXYGEN,
            (95 + (h % 4)).toDouble(),
            at(h, 10),
            at(h, 10),
          );
        }
      }

      // Calories burned: the whole day (today so far).
      final dayEnd = ago == 0 ? now : at(23, 59);
      final dayKcal = 1650 + total / 20;
      final fraction = ago == 0
          ? now.difference(day).inMinutes / (24 * 60)
          : 1.0;
      if (fraction > 0.05) {
        try {
          final ok = await _health.writeHealthData(
            value: (dayKcal * fraction).roundToDouble(),
            type: HealthDataType.TOTAL_CALORIES_BURNED,
            startTime: day,
            endTime: dayEnd,
            clientRecordId:
                'pulsechat-demo-kcal-${day.millisecondsSinceEpoch}-${ago == 0 ? now.hour : 24}',
            clientRecordVersion: 1,
          );
          if (ok) written++;
        } catch (e) {
          debugPrint('Health Connect demo calories not written: $e');
        }
      }

      // Meals.
      for (var i = 0; i < 3; i++) {
        final mealAt = at(mealHours[i]);
        if (mealAt.isAfter(now)) continue;
        try {
          final ok = await _health.writeMeal(
            mealType: mealTypes[i],
            startTime: mealAt,
            endTime: mealAt.add(const Duration(minutes: 30)),
            caloriesConsumed: mealKcal[i] + ago * 10,
            name: meals[ago][i],
            clientRecordId:
                'pulsechat-demo-meal-${mealAt.millisecondsSinceEpoch}',
            clientRecordVersion: 1,
          );
          if (ok) written++;
        } catch (e) {
          debugPrint('Health Connect demo meal not written: $e');
        }
      }
    }
    return written;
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
