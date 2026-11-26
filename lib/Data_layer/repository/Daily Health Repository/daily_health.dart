import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../service/Local Database Service/local_database.dart';
import 'daily_health_model.dart';

export 'daily_health_model.dart';

/// Steps, sleep and food for the Health tab, kept on this phone (like the
/// health readings). Only daily totals are shared, in the well-being
/// summary, when the user switches sharing on.
class DailyHealthRepository {
  DailyHealthRepository(this.localDatabaseService, {this._uuid = const Uuid()});

  final LocalDatabaseService localDatabaseService;
  final Uuid _uuid;

  static const String stepCollection = 'step_days';
  static const String sleepCollection = 'sleep_entries';
  static const String foodCollection = 'food_entries';

  /// Records older than this are removed.
  static const Duration keepFor = Duration(days: 60);

  static const int defaultStepGoal = 4000;

  /// Seven hours a night.
  static const int defaultSleepGoalMinutes = 420;

  /// A daily food guide for an older adult.
  static const int defaultKcalGoal = 1800;

  // ---- Steps -------------------------------------------------------------

  /// Steps per day, newest first.
  List<StepDay> stepDays(String userId) => [
    for (final map in localDatabaseService.getCollection(stepCollection))
      if (map['userId'] == userId) StepDay.fromMap(map),
  ]..sort((a, b) => b.day.compareTo(a.day));

  Future<void> saveStepDay(String userId, StepDay day, {DateTime? now}) =>
      _replace(
        stepCollection,
        userId,
        day.toMap(userId),
        same: (m) => m['day'] == day.toMap(userId)['day'],
        keepAfter: (now ?? DateTime.now()).subtract(keepFor),
        dateOf: (m) => DateTime.parse(m['day'] as String),
      );

  StepCounterState? counterState(String userId) {
    final raw = localDatabaseService.getValue('step_counter_$userId');
    if (raw == null) return null;
    try {
      return StepCounterState.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> saveCounterState(String userId, StepCounterState state) =>
      localDatabaseService.setValue(
        'step_counter_$userId',
        jsonEncode(state.toMap()),
      );

  /// Caregivers are told about worrying smart-watch readings: on unless
  /// switched off.
  bool watchAlertsOn(String userId) =>
      localDatabaseService.getValue('watch_alerts_$userId') != 'false';

  Future<void> setWatchAlertsOn(String userId, bool on) =>
      localDatabaseService.setValue('watch_alerts_$userId', '$on');

  int stepGoal(String userId) =>
      int.tryParse(localDatabaseService.getValue('step_goal_$userId') ?? '') ??
      defaultStepGoal;

  Future<void> setStepGoal(String userId, int goal) =>
      localDatabaseService.setValue('step_goal_$userId', '$goal');

  int sleepGoalMinutes(String userId) =>
      int.tryParse(localDatabaseService.getValue('sleep_goal_$userId') ?? '') ??
      defaultSleepGoalMinutes;

  Future<void> setSleepGoalMinutes(String userId, int minutes) =>
      localDatabaseService.setValue('sleep_goal_$userId', '$minutes');

  int kcalGoal(String userId) =>
      int.tryParse(localDatabaseService.getValue('kcal_goal_$userId') ?? '') ??
      defaultKcalGoal;

  Future<void> setKcalGoal(String userId, int kcal) =>
      localDatabaseService.setValue('kcal_goal_$userId', '$kcal');

  // ---- Sleep -------------------------------------------------------------

  /// Newest first.
  List<SleepEntry> sleep(String userId) => [
    for (final map in localDatabaseService.getCollection(sleepCollection))
      if (map['userId'] == userId) SleepEntry.fromMap(map),
  ]..sort((a, b) => b.to.compareTo(a.to));

  Future<SleepEntry> addSleep(
    String userId,
    DateTime from,
    DateTime to, {
    DateTime? now,
  }) async {
    final entry = SleepEntry(sleepId: _uuid.v4(), from: from, to: to);
    await _replace(
      sleepCollection,
      userId,
      entry.toMap(userId),
      same: (_) => false,
      keepAfter: (now ?? DateTime.now()).subtract(keepFor),
      dateOf: (m) => DateTime.parse(m['to'] as String),
    );
    return entry;
  }

  Future<void> removeSleep(String sleepId) =>
      _remove(sleepCollection, (m) => m['sleepId'] == sleepId);

  // ---- Food --------------------------------------------------------------

  /// Newest first.
  List<FoodEntry> food(String userId) => [
    for (final map in localDatabaseService.getCollection(foodCollection))
      if (map['userId'] == userId) FoodEntry.fromMap(map),
  ]..sort((a, b) => b.at.compareTo(a.at));

  Future<FoodEntry> addFood(
    String userId,
    String name,
    int kcal,
    DateTime at,
  ) async {
    final entry = FoodEntry(
      foodId: _uuid.v4(),
      name: name.trim(),
      kcal: kcal,
      at: at,
    );
    await _replace(
      foodCollection,
      userId,
      entry.toMap(userId),
      same: (_) => false,
      keepAfter: at.subtract(keepFor),
      dateOf: (m) => DateTime.parse(m['at'] as String),
    );
    return entry;
  }

  /// The food photo cross-check so far (see [FoodCheckStats]).
  FoodCheckStats foodCheckStats(String userId) {
    final raw = localDatabaseService.getValue('food_checks_$userId');
    if (raw == null) return const FoodCheckStats();
    try {
      return FoodCheckStats.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } on FormatException {
      return const FoodCheckStats();
    }
  }

  /// Adds the checks of the foods just saved from a photo.
  Future<void> addFoodChecks(String userId, FoodCheckStats checks) =>
      localDatabaseService.setValue(
        'food_checks_$userId',
        jsonEncode((foodCheckStats(userId) + checks).toMap()),
      );

  Future<void> removeFood(String foodId) =>
      _remove(foodCollection, (m) => m['foodId'] == foodId);

  // ---- Storage -----------------------------------------------------------

  Future<void> _replace(
    String collection,
    String userId,
    Map<String, dynamic> record, {
    required bool Function(Map<String, dynamic>) same,
    required DateTime keepAfter,
    required DateTime Function(Map<String, dynamic>) dateOf,
  }) => localDatabaseService.setCollection(collection, [
    for (final m in localDatabaseService.getCollection(collection))
      if (!(m['userId'] == userId && same(m)) &&
          !(m['userId'] == userId && dateOf(m).isBefore(keepAfter)))
        m,
    record,
  ]);

  Future<void> _remove(
    String collection,
    bool Function(Map<String, dynamic>) matches,
  ) => localDatabaseService.setCollection(collection, [
    for (final m in localDatabaseService.getCollection(collection))
      if (!matches(m)) m,
  ]);
}
