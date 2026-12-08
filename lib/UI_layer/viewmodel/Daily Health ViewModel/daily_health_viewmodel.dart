import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Daily Health Repository/daily_health.dart';
import '../../../Data_layer/repository/Daily Health Repository/watch_data.dart';
import '../../../Data_layer/service/Activity Service/activity.dart';
import '../../../Data_layer/service/Food Photo Service/food_photo.dart';
import '../../../Data_layer/service/Food Database Service/food_database.dart';
import '../../../Data_layer/service/Picker Service/picker.dart';

export '../../../Data_layer/repository/Daily Health Repository/daily_health.dart';
export '../../../Data_layer/repository/Daily Health Repository/watch_data.dart';
export '../../../Data_layer/service/Activity Service/activity.dart'
    show HealthConnectStatus, HcSample, HcSleepStage;
export '../../../Data_layer/service/Food Photo Service/food_photo.dart'
    show FoodGuess, FoodPhotoEstimate, FoodCheck;
export '../../../Data_layer/service/Food Database Service/food_database.dart'
    show FoodReference;

/// Result of taking a photo of a meal for its calories.
enum FoodPhotoResult { estimated, notFood, cancelled, failed }

/// The Health tab for the signed-in elderly user: steps, sleep and food
/// (with calories) for today and the last week.
///
/// - Steps come from the phone's own step sensor (counted all day, also
///   when the app is closed) and, when connected, from Health Connect; the
///   higher of the two is shown, as Health Connect may already include the
///   phone's steps.
/// - Sleep and food are entered by the user; with Health Connect, sleep,
///   meals and calories burned recorded by other apps or a watch are shown
///   too (read only, not copied).
/// - With well-being sharing on, the daily totals (never food names) go to
///   caregivers in the summary.
class DailyHealthViewModel extends ChangeNotifier {
  DailyHealthViewModel({
    required this._repository,
    required this._steps,
    required this._healthConnect,
    this._share,
    this._shareWatch,
    this._onWatchAlert,
    this._clock = DateTime.now,
    this._pickers,
    this._estimateFood,
    this._searchFoods,
  });

  /// The camera and gallery; `null` where unavailable.
  final PickerService? _pickers;

  /// Gemini's calorie estimate for a meal photo (`null` when it could
  /// not answer); `null` where unavailable (no Gemini key).
  final Future<FoodPhotoEstimate?> Function(Uint8List photo)? _estimateFood;

  /// Finds foods in the food table by name; `null` where unavailable.
  final Future<List<FoodReference>> Function(String text)? _searchFoods;

  /// Foods in the food table matching [text] (to add one by name, also
  /// when Gemini cannot be reached).
  Future<List<FoodReference>> searchFoods(String text) async {
    final search = _searchFoods;
    if (search == null || text.trim().isEmpty) return const [];
    try {
      return await search(text);
    } catch (e) {
      debugPrint('Food table not searched: $e');
      return const [];
    }
  }

  bool _estimatingFood = false;

  /// The last meal photo, so "Try again" does not need a new one.
  Uint8List? _lastFoodPhoto;

  /// A meal photo could not be checked and can be tried again.
  bool get canRetryFoodPhoto => _lastFoodPhoto != null && !_estimatingFood;

  /// Whether a meal photo can be turned into calories.
  bool get canEstimateFood => _pickers != null && _estimateFood != null;

  /// Gemini is looking at a meal photo.
  bool get estimatingFood => _estimatingFood;

  /// Takes (or chooses) a photo of a meal and asks Gemini what is in it
  /// and how many calories. Nothing is saved: the user checks the guess
  /// first and saves it with [addFoods]. The photo is not kept.
  ///
  /// [retry] checks the last photo again instead of taking a new one.
  Future<({FoodPhotoResult result, FoodPhotoEstimate? estimate})>
  estimateFoodPhoto({required bool fromCamera, bool retry = false}) async {
    const failed = (result: FoodPhotoResult.failed, estimate: null);
    final pickers = _pickers;
    final estimateFood = _estimateFood;
    if (pickers == null || estimateFood == null || _estimatingFood) {
      return failed;
    }
    final Uint8List? photo;
    if (retry && _lastFoodPhoto != null) {
      photo = _lastFoodPhoto;
    } else {
      try {
        photo = await pickers.pickFoodPhoto(fromCamera: fromCamera);
      } catch (e) {
        debugPrint('No food photo: $e');
        return failed;
      }
    }
    if (photo == null) {
      return (result: FoodPhotoResult.cancelled, estimate: null);
    }
    _estimatingFood = true;
    notifyListeners();
    FoodPhotoEstimate? estimate;
    try {
      estimate = await estimateFood(photo);
    } catch (e) {
      debugPrint('Food photo not estimated: $e');
    }
    _estimatingFood = false;
    // Kept only while it may be tried again.
    _lastFoodPhoto = estimate == null ? photo : null;
    notifyListeners();
    if (estimate == null) return failed;
    if (!estimate.isFood) {
      return (result: FoodPhotoResult.notFood, estimate: estimate);
    }
    return (result: FoodPhotoResult.estimated, estimate: estimate);
  }

  /// Saves the foods from a checked photo estimate, one entry each.
  Future<void> addFoods(List<FoodGuess> foods) async {
    final at = _clock();
    for (final f in foods) {
      await addFood(f.name, f.kcal, at: at);
    }
    // How Gemini compared with the food table, for the agreement rate.
    final userId = _userId;
    if (userId == null || foods.isEmpty) return;
    var checks = const FoodCheckStats();
    for (final f in foods) {
      final keptGemini =
          f.check == FoodCheck.differs &&
          f.aiKcal != null &&
          f.kcal == f.aiKcal &&
          f.kcal != f.tableKcal;
      checks =
          checks +
          switch (f.check) {
            FoodCheck.matches => const FoodCheckStats(matches: 1),
            FoodCheck.differs => FoodCheckStats(
              differs: 1,
              keptGemini: keptGemini ? 1 : 0,
            ),
            FoodCheck.aiOnly => const FoodCheckStats(aiOnly: 1),
          };
    }
    await _repository.addFoodChecks(userId, checks);
    notifyListeners();
  }

  /// How often Gemini's photo estimate agreed with the food table.
  FoodCheckStats get foodCheckStats => _userId == null
      ? const FoodCheckStats()
      : _repository.foodCheckStats(_userId!);

  final DailyHealthRepository _repository;
  final StepCounterService _steps;
  final HealthConnectService _healthConnect;
  final void Function(List<DailyActivity> week)? _share;

  /// Sends the watch's latest readings to caregivers (with the well-being
  /// summary, only to those the user shares it with).
  final void Function(SharedWatch? watch)? _shareWatch;

  /// Tells the user and alerts their caregivers about a worrying watch
  /// reading: a very high heart rate (bpm) or low blood oxygen (%).
  final Future<void> Function(
    String userId,
    WatchAlert kind,
    int value,
    DateTime at,
  )?
  _onWatchAlert;

  /// A watch heart rate this high or higher alerts caregivers: the
  /// "urgent" limit used for typed-in readings too.
  static const int highHeartRateAt = 130;

  /// Blood oxygen at or below this (per cent) alerts caregivers.
  static const int lowOxygenAt = 90;

  /// Only readings this recent alert (an old one is no longer news).
  static const Duration watchAlertFresh = Duration(hours: 2);

  /// At most one alert of each kind in this time, however many readings.
  static const Duration watchAlertQuiet = Duration(hours: 3);

  /// How often the watch is read while the app runs.
  static const Duration watchSyncEvery = Duration(minutes: 15);

  final Map<WatchAlert, DateTime> _lastWatchAlert = {};
  Timer? _watchTimer;
  final DateTime Function() _clock;

  /// Days shown in the week view (today included).
  static const int weekDays = 7;

  String? _userId;
  StreamSubscription<int>? _stepSubscription;
  bool _stepPermission = false;
  int _phoneStepsToday = 0;

  HealthConnectStatus _hcStatus = HealthConnectStatus.unavailable;
  bool _hcConnected = false;
  bool _hcBusy = false;
  final Map<DateTime, int> _hcSteps = {};
  List<SleepEntry> _hcSleep = const [];
  List<FoodEntry> _hcMeals = const [];
  double? _hcBurnedToday;

  bool _watchLinked = false;
  bool _watchBusy = false;
  WatchData? _watch;
  DateTime? _watchSyncedAt;

  /// The watch's data can be read (Health Connect allowed it).
  bool get watchLinked => _watchLinked;
  bool get watchBusy => _watchBusy;

  /// The latest watch summary, or null before the first sync.
  WatchData? get watch => _watch;
  DateTime? get watchSyncedAt => _watchSyncedAt;

  bool _noStepSensor = false;

  bool get stepCounting => _stepSubscription != null;

  /// The phone has no step sensor (some phones and emulators): steps can
  /// only come from Health Connect.
  bool get noStepSensor => _noStepSensor;
  bool get stepPermission => _stepPermission;
  HealthConnectStatus get healthConnectStatus => _hcStatus;
  bool get healthConnectConnected => _hcConnected;
  bool get healthConnectBusy => _hcBusy;

  DateTime get _today => dayOf(_clock());

  int get stepGoal => _userId == null
      ? DailyHealthRepository.defaultStepGoal
      : _repository.stepGoal(_userId!);

  /// Sleep aimed for each night, in minutes.
  int get sleepGoalMinutes => _userId == null
      ? DailyHealthRepository.defaultSleepGoalMinutes
      : _repository.sleepGoalMinutes(_userId!);

  /// Food aimed for each day, in kcal.
  int get kcalGoal => _userId == null
      ? DailyHealthRepository.defaultKcalGoal
      : _repository.kcalGoal(_userId!);

  int get stepsToday => math.max(_phoneStepsToday, _hcSteps[_today] ?? 0);

  bool _hcStepsStale = false;
  DateTime? _hcStepsSyncedAt;

  /// Today's steps come from an earlier Health Connect read (the last one
  /// could not read them): when that was, else `null`.
  DateTime? get stepsFromEarlierSync =>
      _hcStepsStale &&
          (_hcSteps[_today] ?? 0) > _phoneStepsToday &&
          _hcStepsSyncedAt != null
      ? _hcStepsSyncedAt
      : null;

  /// The last [weekDays] days, oldest first (today last).
  List<StepDay> get stepWeek {
    final userId = _userId;
    final stored = {
      if (userId != null)
        for (final d in _repository.stepDays(userId)) d.day: d.steps,
    };
    return [
      for (var i = weekDays - 1; i >= 0; i--)
        () {
          final day = _today.subtract(Duration(days: i));
          final steps = i == 0
              ? stepsToday
              : math.max(stored[day] ?? 0, _hcSteps[day] ?? 0);
          return StepDay(day: day, steps: steps);
        }(),
    ];
  }

  /// All sleep, newest first: entered here and from Health Connect.
  List<SleepEntry> get sleep {
    final userId = _userId;
    return [if (userId != null) ..._repository.sleep(userId), ..._hcSleep]
      ..sort((a, b) => b.to.compareTo(a.to));
  }

  /// The latest sleep that ended in the last day and a half ("last
  /// night"), if any.
  SleepEntry? get lastSleep {
    final since = _clock().subtract(const Duration(hours: 36));
    return sleep.where((s) => s.to.isAfter(since)).firstOrNull;
  }

  /// Sleep that ended on [day], in minutes (several entries are added).
  int? sleepMinutesOn(DateTime day) {
    final entries = sleep.where((s) => dayOf(s.to) == day).toList();
    if (entries.isEmpty) return null;
    return entries.fold<int>(0, (sum, s) => sum + s.length.inMinutes);
  }

  /// What was eaten today, newest first.
  List<FoodEntry> get foodToday {
    final userId = _userId;
    return [
      if (userId != null)
        ..._repository.food(userId).where((f) => dayOf(f.at) == _today),
      ..._hcMeals.where((f) => dayOf(f.at) == _today),
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  int get kcalToday => foodToday.fold(0, (sum, f) => sum + f.kcal);

  int kcalOn(DateTime day) {
    final userId = _userId;
    if (userId == null) return 0;
    return [
      ..._repository.food(userId),
      ..._hcMeals,
    ].where((f) => dayOf(f.at) == day).fold(0, (sum, f) => sum + f.kcal);
  }

  /// Calories burned today from Health Connect, if connected.
  int? get kcalBurnedToday => _hcBurnedToday?.round();

  /// Changes with every sign-in or sign-out, so a Health Connect read
  /// started for one user is dropped if it finishes after another signed
  /// in (their readings, sharing and alerts must not mix).
  int _session = 0;

  Future<void> attachUser(String? elderlyUserId) async {
    if (elderlyUserId == _userId) return;
    _session++;
    await _stepSubscription?.cancel();
    _stepSubscription = null;
    _userId = elderlyUserId;
    _watchBusy = false;
    _hcBusy = false;
    _watchAlertSending.clear();
    _phoneStepsToday = 0;
    _hcSteps.clear();
    _hcSleep = const [];
    _hcMeals = const [];
    _hcBurnedToday = null;
    _hcConnected = false;
    _watchLinked = false;
    _watch = null;
    _watchSyncedAt = null;
    _lastWatchAlert.clear();
    _watchTimer?.cancel();
    _watchTimer = null;
    notifyListeners();
    if (elderlyUserId == null) return;
    final saved = _repository.counterState(elderlyUserId);
    if (saved != null && saved.day == _today) _phoneStepsToday = saved.steps;
    _stepPermission = await _steps.hasPermission();
    if (_stepPermission) _startCounting();
    _hcStatus = await _healthConnect.status();
    if (_hcStatus == HealthConnectStatus.available &&
        await _healthConnect.hasAccess()) {
      _hcConnected = true;
      await refreshHealthConnect();
    }
    if (_hcStatus == HealthConnectStatus.available &&
        await _healthConnect.hasWatchAccess()) {
      _watchLinked = true;
      await refreshWatch();
      _startWatchSync();
    }
    notifyListeners();
    _publish();
  }

  /// Watch alerts being sent right now (one at a time per kind).
  final Set<WatchAlert> _watchAlertSending = {};

  /// Caregivers are told about a very high heart rate or low blood oxygen.
  bool get watchAlertsOn =>
      _userId != null && _repository.watchAlertsOn(_userId!);

  Future<void> setWatchAlerts(bool on) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.setWatchAlertsOn(userId, on);
    notifyListeners();
  }

  /// Reads the watch again every [watchSyncEvery] while the app runs, so
  /// alerts and caregivers' readings stay current.
  void _startWatchSync() {
    _watchTimer?.cancel();
    _watchTimer = Timer.periodic(
      watchSyncEvery,
      (_) => unawaited(refreshWatch()),
    );
  }

  /// Coming back to the app: read the watch again (when linked).
  Future<void> appResumed() async {
    if (_watchLinked && !_watchBusy) await refreshWatch();
  }

  /// Alerts caregivers once about the worst recent reading of a kind:
  /// a heart rate at or above [highHeartRateAt], or blood oxygen at or
  /// below [lowOxygenAt]. At most once per kind in [watchAlertQuiet], and
  /// only when the user has not switched watch alerts off. The quiet time
  /// starts once the alert was saved; a failed one is tried again on the
  /// next read.
  Future<void> _checkWatchAlerts({
    required String userId,
    required int session,
    required List<HcSample> heartRates,
    required List<HcSample> oxygen,
    required DateTime now,
  }) async {
    final alert = _onWatchAlert;
    if (alert == null || !_repository.watchAlertsOn(userId)) return;
    bool recent(HcSample s) =>
        !s.at.isAfter(now) && now.difference(s.at) <= watchAlertFresh;
    final checks = {
      WatchAlert.highHeartRate: [
        for (final s in heartRates)
          if (recent(s) && s.value >= highHeartRateAt) s,
      ],
      WatchAlert.lowBloodOxygen: [
        for (final s in oxygen)
          if (recent(s) && s.value <= lowOxygenAt) s,
      ],
    };
    for (final MapEntry(key: kind, value: found) in checks.entries) {
      if (found.isEmpty) continue;
      final last = _lastWatchAlert[kind];
      if (last != null && now.difference(last) < watchAlertQuiet) continue;
      // Already being sent by an overlapping read.
      if (!_watchAlertSending.add(kind)) continue;
      final worst = found.reduce(
        (a, b) => switch (kind) {
          WatchAlert.highHeartRate => b.value > a.value ? b : a,
          WatchAlert.lowBloodOxygen => b.value < a.value ? b : a,
        },
      );
      try {
        await alert(userId, kind, worst.value.round(), worst.at);
        if (session == _session) _lastWatchAlert[kind] = now;
      } catch (e) {
        debugPrint('Watch alert ${kind.name} failed: $e');
      } finally {
        if (session == _session) _watchAlertSending.remove(kind);
      }
    }
  }

  /// Reads the watch's heart rate, blood oxygen and sleep stages again.
  /// Dropped if another user signs in before it finishes.
  Future<void> refreshWatch() async {
    final userId = _userId;
    if (!_watchLinked || userId == null) return;
    final session = _session;
    _watchBusy = true;
    notifyListeners();
    try {
      final now = _clock();
      final since = _today.subtract(const Duration(days: 1));
      final heartRates = await _healthConnect.heartRates(since, now);
      final oxygen = await _healthConnect.bloodOxygen(since, now);
      final resting = await _healthConnect.restingHeartRates(
        _today.subtract(const Duration(days: weekDays)),
        now,
      );
      final stages = await _healthConnect.sleepStages(since, now);
      if (session != _session) return;
      final watch = WatchData.from(
        heartRates: heartRates,
        restingHeartRates: resting,
        oxygen: oxygen,
        stages: stages,
        now: now,
      );
      _watch = watch;
      _watchSyncedAt = now;
      _shareWatch?.call(watch.shared(now));
      await _checkWatchAlerts(
        userId: userId,
        session: session,
        heartRates: heartRates,
        oxygen: oxygen,
        now: now,
      );
    } finally {
      if (session == _session) {
        _watchBusy = false;
        notifyListeners();
      }
    }
  }

  /// Asks for the "Physical activity" permission and starts counting.
  Future<bool> enableStepCounting() async {
    _stepPermission = await _steps.requestPermission();
    if (_stepPermission) _startCounting();
    notifyListeners();
    return _stepPermission;
  }

  void _startCounting() {
    if (_stepSubscription != null) return;
    _stepSubscription = _steps.totals().listen(
      (total) => unawaited(recordTotal(total)),
      onError: (Object e) {
        // "StepCount is not available on this device".
        debugPrint('Step counter: $e');
        _stepSubscription?.cancel();
        _stepSubscription = null;
        _noStepSensor = true;
        notifyListeners();
      },
    );
  }

  /// One reading of the step sensor's running total.
  @visibleForTesting
  Future<void> recordTotal(int total) async {
    final userId = _userId;
    if (userId == null) return;
    final (state, finished) = StepCounting.update(
      _repository.counterState(userId),
      total,
      _clock(),
    );
    await _repository.saveCounterState(userId, state);
    if (finished != null) {
      await _repository.saveStepDay(userId, finished, now: _clock());
    }
    final changed = state.steps != _phoneStepsToday;
    _phoneStepsToday = state.steps;
    // Today's count is stored now and then, so the week view has it.
    await _repository.saveStepDay(
      userId,
      StepDay(day: state.day, steps: state.steps),
      now: _clock(),
    );
    if (changed) {
      notifyListeners();
      _publish();
    }
  }

  /// Connects Health Connect, where a watch's app (e.g. Mi Fitness for a
  /// Xiaomi Watch S4) and other health apps save their data. PulseChat
  /// never talks to a watch itself. Installs Health Connect first when
  /// needed, then shows one permission screen for everything read: steps,
  /// sleep, meals, calories burned, heart rate, blood oxygen and sleep
  /// stages. Returns whether anything was allowed.
  Future<bool> connectHealthConnect() async {
    _hcBusy = true;
    notifyListeners();
    try {
      _hcStatus = await _healthConnect.status();
      if (_hcStatus == HealthConnectStatus.needsInstall) {
        await _healthConnect.install();
        return false;
      }
      if (_hcStatus != HealthConnectStatus.available) return false;
      await _healthConnect.requestWatchAccess();
      _hcConnected = await _healthConnect.hasAccess();
      _watchLinked = await _healthConnect.hasWatchAccess();
      if (_hcConnected) await refreshHealthConnect();
      if (_watchLinked) {
        await refreshWatch();
        _startWatchSync();
      }
      return _hcConnected || _watchLinked;
    } finally {
      _hcBusy = false;
      notifyListeners();
      _publish();
    }
  }

  /// Debug builds only: writes a week of sample watch data to Health
  /// Connect (for presentations), then connects and reads it back.
  /// Returns how many records were written, or `null` if not allowed.
  Future<int?> addHealthConnectDemoData() async {
    _hcBusy = true;
    notifyListeners();
    try {
      _hcStatus = await _healthConnect.status();
      if (_hcStatus != HealthConnectStatus.available) return null;
      final written = await _healthConnect.writeDemoWeek(_clock());
      if (written == null) return null;
      _hcConnected = await _healthConnect.hasAccess();
      _watchLinked = await _healthConnect.hasWatchAccess();
      if (_hcConnected) await refreshHealthConnect();
      if (_watchLinked) {
        await refreshWatch();
        _startWatchSync();
      }
      return written;
    } finally {
      _hcBusy = false;
      notifyListeners();
      _publish();
    }
  }

  /// "Sync now": reads everything from Health Connect again.
  Future<void> syncHealthConnect() async {
    await refreshHealthConnect();
    await refreshWatch();
  }

  /// Reads the last week from Health Connect again.
  Future<void> refreshHealthConnect() async {
    if (!_hcConnected) return;
    final session = _session;
    final now = _clock();
    final steps = <DateTime, int>{};
    for (var i = 0; i < weekDays; i++) {
      final day = _today.subtract(Duration(days: i));
      final end = i == 0 ? now : day.add(const Duration(days: 1));
      final count = await _healthConnect.steps(day, end);
      if (count != null) steps[day] = count;
    }
    final weekStart = _today.subtract(const Duration(days: weekDays));
    final sleep = await _healthConnect.sleep(weekStart, now);
    final meals = await _healthConnect.meals(weekStart, now);
    final burned = await _healthConnect.caloriesBurned(_today, now);
    // Another user signed in meanwhile: not theirs.
    if (session != _session) return;
    _hcSteps.addAll(steps);
    // Today's count could not be read: the earlier one is shown, marked.
    _hcStepsStale = !steps.containsKey(_today) && _hcSteps.containsKey(_today);
    if (!_hcStepsStale) _hcStepsSyncedAt = now;
    _hcSleep = [
      for (final (i, s) in sleep.indexed)
        SleepEntry(
          sleepId: 'hc-sleep-$i',
          from: s.from,
          to: s.to,
          source: HealthSource.healthConnect,
        ),
    ];
    _hcMeals = [
      for (final (i, m) in meals.indexed)
        FoodEntry(
          foodId: 'hc-food-$i',
          name: m.name,
          kcal: m.kcal.round(),
          at: m.at,
          source: HealthSource.healthConnect,
        ),
    ];
    _hcBurnedToday = burned;
    notifyListeners();
    _publish();
  }

  /// Sets the goals given (for example the ones Gemini suggested).
  Future<void> setGoals({int? steps, int? sleepMinutes, int? kcal}) async {
    final userId = _userId;
    if (userId == null) return;
    if (steps != null && steps > 0) {
      await _repository.setStepGoal(userId, steps);
    }
    if (sleepMinutes != null && sleepMinutes > 0) {
      await _repository.setSleepGoalMinutes(userId, sleepMinutes);
    }
    if (kcal != null && kcal > 0) await _repository.setKcalGoal(userId, kcal);
    notifyListeners();
  }

  Future<void> setStepGoal(int goal) async {
    final userId = _userId;
    if (userId == null || goal <= 0) return;
    await _repository.setStepGoal(userId, goal);
    notifyListeners();
  }

  Future<void> addFood(String name, int kcal, {DateTime? at}) async {
    final userId = _userId;
    if (userId == null || name.trim().isEmpty || kcal < 0) return;
    await _repository.addFood(userId, name, kcal, at ?? _clock());
    notifyListeners();
    _publish();
  }

  Future<void> removeFood(FoodEntry entry) async {
    if (entry.source != HealthSource.manual) return;
    await _repository.removeFood(entry.foodId);
    notifyListeners();
    _publish();
  }

  /// Logs sleep from [from] to [to]; `false` when the times make no sense
  /// (not before now, or longer than a day).
  Future<bool> logSleep(DateTime from, DateTime to) async {
    final userId = _userId;
    final length = to.difference(from);
    if (userId == null ||
        length <= Duration.zero ||
        length > const Duration(hours: 24) ||
        to.isAfter(_clock().add(const Duration(minutes: 5)))) {
      return false;
    }
    await _repository.addSleep(userId, from, to, now: _clock());
    notifyListeners();
    _publish();
    return true;
  }

  Future<void> removeSleep(SleepEntry entry) async {
    if (entry.source != HealthSource.manual) return;
    await _repository.removeSleep(entry.sleepId);
    notifyListeners();
    _publish();
  }

  /// The daily totals of the last week, for the well-being summary.
  List<DailyActivity> get week => [
    for (final d in stepWeek)
      DailyActivity(
        day: d.day,
        steps: d.steps,
        sleepMinutes: sleepMinutesOn(d.day),
        kcalEaten: kcalOn(d.day),
      ),
  ];

  void _publish() {
    if (_userId == null) return;
    _share?.call(week);
  }

  @override
  void dispose() {
    _stepSubscription?.cancel();
    _watchTimer?.cancel();
    super.dispose();
  }
}
