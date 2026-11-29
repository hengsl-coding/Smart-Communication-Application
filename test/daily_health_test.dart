import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:smart_communication_app/Data_layer/service/Activity Service/activity.dart';
import 'package:smart_communication_app/Data_layer/service/Food Photo Service/food_photo.dart';
import 'package:smart_communication_app/Data_layer/service/Picker Service/picker.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/Data_layer/repository/Wellbeing Repository/wellbeing.dart';
import 'package:smart_communication_app/External_services/Health Connect/health_connect.dart';
import 'package:smart_communication_app/External_services/Pedometer/pedometer.dart';
import 'package:smart_communication_app/UI_layer/view/Daily Health View/health_tab.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Health ViewModel/health_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// The phone's step sensor, driven by the test.
class FakePedometerExternal extends PedometerExternal {
  final StreamController<int> totals = StreamController<int>.broadcast();
  bool granted = false;
  bool grantOnRequest = true;

  @override
  Stream<int> stepCounts() => totals.stream;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async => granted = grantOnRequest;
}

/// Health Connect with scripted data.
class FakeHealthConnectExternal extends HealthConnectExternal {
  HealthConnectStatus available = HealthConnectStatus.available;
  bool access = false;
  bool grantOnRequest = true;
  Map<DateTime, int> stepsByDay = {};
  List<HcSleep> sleepData = [];
  List<HcMeal> mealData = [];
  double? burned;

  @override
  Future<HealthConnectStatus> status() async => available;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<bool> requestAccess() async => access = grantOnRequest;

  @override
  Future<int?> steps(DateTime from, DateTime to) async =>
      stepsByDay[DateTime(from.year, from.month, from.day)];

  @override
  Future<List<HcSleep>> sleep(DateTime from, DateTime to) async => sleepData;

  @override
  Future<double?> caloriesBurned(DateTime from, DateTime to) async => burned;

  @override
  Future<List<HcMeal>> meals(DateTime from, DateTime to) async => mealData;

  // A smart watch (e.g. Xiaomi Watch S4 through Mi Fitness).
  bool watchAccess = false;
  bool grantWatchOnRequest = true;
  List<HcSample> heart = [];
  List<HcSample> resting = [];
  List<HcSample> oxygen = [];
  List<HcStage> stages = [];

  @override
  Future<bool> hasWatchAccess() async => watchAccess;

  @override
  // One permission screen: the user may allow the everyday data and not
  // heart rate / oxygen.
  Future<bool> requestWatchAccess() async {
    access = grantOnRequest;
    watchAccess = grantOnRequest && grantWatchOnRequest;
    return access || watchAccess;
  }

  /// When set, the next heart-rate read waits for it (once), returning
  /// the readings as they were when it was asked.
  Completer<void>? holdNextRead;

  @override
  Future<List<HcSample>> heartRates(DateTime from, DateTime to) async {
    final readings = heart;
    final hold = holdNextRead;
    if (hold != null) {
      holdNextRead = null;
      await hold.future;
    }
    return readings;
  }

  @override
  Future<List<HcSample>> restingHeartRates(DateTime from, DateTime to) async =>
      resting;

  @override
  Future<List<HcSample>> bloodOxygen(DateTime from, DateTime to) async =>
      oxygen;

  @override
  Future<List<HcStage>> sleepStages(DateTime from, DateTime to) async => stages;
}

/// Health Connect that counts each time the watch's heart rate is read.
class _CountingHealthConnect extends FakeHealthConnectExternal {
  _CountingHealthConnect(this.onRead);

  final void Function() onRead;

  @override
  Future<List<HcSample>> heartRates(DateTime from, DateTime to) async {
    onRead();
    return heart;
  }
}

void main() {
  setUpAll(() => initializeDateFormatting());

  group('StepCounting', () {
    final mon = DateTime(2030, 1, 7, 9);
    test('counts from the first reading of the day', () {
      var (state, done) = StepCounting.update(null, 5000, mon);
      expect(state.steps, 0);
      expect(done, isNull);
      (state, done) = StepCounting.update(state, 6200, mon);
      expect(state.steps, 1200);
    });

    test('a new day finishes yesterday and starts from its last total', () {
      var (state, _) = StepCounting.update(null, 5000, mon);
      (state, _) = StepCounting.update(state, 8000, mon);
      final (next, done) = StepCounting.update(
        state,
        8300,
        mon.add(const Duration(days: 1)),
      );
      expect(done!.day, DateTime(2030, 1, 7));
      expect(done.steps, 3000);
      expect(next.day, DateTime(2030, 1, 8));
      expect(next.steps, 300);
    });

    test('a phone restart keeps the steps already counted', () {
      var (state, _) = StepCounting.update(null, 5000, mon);
      (state, _) = StepCounting.update(state, 7000, mon);
      // Restarted: the sensor starts again from 0.
      (state, _) = StepCounting.update(state, 150, mon);
      expect(state.steps, 2150);
      // ... and the next day after a restart.
      final (next, done) = StepCounting.update(
        state,
        40,
        mon.add(const Duration(days: 1)),
      );
      expect(done!.steps, 2150);
      expect(next.steps, 40);
    });
  });

  group('DailyHealthViewModel', () {
    late FakePedometerExternal pedometer;
    late FakeHealthConnectExternal hc;
    late DailyHealthViewModel health;
    late DateTime now;
    List<DailyActivity>? shared;
    SharedWatch? sharedWatch;

    setUp(() async {
      now = DateTime(2030, 1, 7, 18);
      pedometer = FakePedometerExternal();
      hc = FakeHealthConnectExternal();
      shared = null;
      sharedWatch = null;
      health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        share: (week) => shared = week,
        shareWatch: (w) => sharedWatch = w,
        clock: () => now,
      );
    });

    tearDown(() => health.dispose());

    test('steps: asks for permission, then counts from the sensor', () async {
      await health.attachUser('elder-1');
      expect(health.stepCounting, isFalse);
      expect(await health.enableStepCounting(), isTrue);
      expect(health.stepCounting, isTrue);
      pedometer.totals.add(10000);
      await settle();
      pedometer.totals.add(13250);
      await settle();
      expect(health.stepsToday, 3250);
      expect(health.stepWeek.last.steps, 3250);
      expect(health.stepWeek, hasLength(7));
      await health.setStepGoal(3000);
      expect(health.stepGoal, 3000);
      // Shared totals: steps, no food names.
      expect(shared!.last.steps, 3250);
    });

    test('a phone without a step sensor says so', () async {
      pedometer.granted = true;
      await health.attachUser('elder-1');
      expect(health.stepCounting, isTrue);
      pedometer.totals.addError(Exception('StepCount not available'));
      await settle();
      expect(health.noStepSensor, isTrue);
      expect(health.stepCounting, isFalse);
    });

    test('a refused permission leaves counting off', () async {
      pedometer.grantOnRequest = false;
      await health.attachUser('elder-1');
      expect(await health.enableStepCounting(), isFalse);
      expect(health.stepCounting, isFalse);
    });

    test('food: added, totalled for today, removed', () async {
      await health.attachUser('elder-1');
      await health.addFood(
        'Nasi lemak',
        400,
        at: now.subtract(const Duration(hours: 2)),
      );
      await health.addFood('Teh tarik', 200);
      await health.addFood(
        'Yesterday',
        900,
        at: now.subtract(const Duration(days: 1)),
      );
      expect(health.foodToday.map((f) => f.name), ['Teh tarik', 'Nasi lemak']);
      expect(health.kcalToday, 600);
      await health.removeFood(health.foodToday.first);
      expect(health.kcalToday, 400);
      expect(shared!.last.kcalEaten, 400);
      // Nonsense is not saved.
      await health.addFood('  ', 100);
      expect(health.foodToday, hasLength(1));
    });

    test('sleep: logged, shown as last night, bad times refused', () async {
      await health.attachUser('elder-1');
      expect(health.lastSleep, isNull);
      final ok = await health.logSleep(
        DateTime(2030, 1, 6, 22, 40),
        DateTime(2030, 1, 7, 6, 10),
      );
      expect(ok, isTrue);
      expect(health.lastSleep!.length, const Duration(hours: 7, minutes: 30));
      expect(health.sleepMinutesOn(DateTime(2030, 1, 7)), 450);
      expect(shared!.last.sleepMinutes, 450);
      // In the future, or longer than a day.
      expect(
        await health.logSleep(now, now.add(const Duration(hours: 2))),
        isFalse,
      );
      expect(
        await health.logSleep(
          DateTime(2030, 1, 5, 20),
          DateTime(2030, 1, 7, 6),
        ),
        isFalse,
      );
    });

    test(
      'Health Connect: connect, then steps (the higher), sleep, meals '
      'and calories burned are shown; its records cannot be removed',
      () async {
        hc
          ..stepsByDay = {
            DateTime(2030, 1, 7): 5400,
            DateTime(2030, 1, 6): 7000,
          }
          ..sleepData = [
            (from: DateTime(2030, 1, 6, 23), to: DateTime(2030, 1, 7, 6, 45)),
          ]
          ..mealData = [
            (name: 'Oats', kcal: 150.4, at: DateTime(2030, 1, 7, 8)),
          ]
          ..burned = 1650.6;
        await health.attachUser('elder-1');
        expect(health.healthConnectConnected, isFalse);
        expect(await health.connectHealthConnect(), isTrue);

        // The phone counted fewer: Health Connect's count is shown.
        pedometer.granted = true;
        await health.enableStepCounting();
        pedometer.totals.add(100);
        await settle();
        pedometer.totals.add(1100);
        await settle();
        expect(health.stepsToday, 5400);
        expect(health.stepWeek[5].steps, 7000);

        expect(health.lastSleep!.source, HealthSource.healthConnect);
        expect(health.kcalToday, 150);
        expect(health.kcalBurnedToday, 1651);
        final oats = health.foodToday.single;
        await health.removeFood(oats);
        expect(health.foodToday, hasLength(1), reason: 'read only');
      },
    );

    test('Health Connect missing or refused', () async {
      hc.available = HealthConnectStatus.unavailable;
      await health.attachUser('elder-1');
      expect(await health.connectHealthConnect(), isFalse);
      hc
        ..available = HealthConnectStatus.available
        ..grantOnRequest = false;
      expect(await health.connectHealthConnect(), isFalse);
      expect(health.healthConnectConnected, isFalse);
    });

    test('smart watch: linking reads heart rate, blood oxygen and sleep '
        'stages written by Mi Fitness', () async {
      hc
        ..heart = [
          (
            at: DateTime(2030, 1, 7, 9),
            value: 61,
            source: 'com.xiaomi.wearable',
          ),
          (
            at: DateTime(2030, 1, 7, 17, 50),
            value: 78,
            source: 'com.xiaomi.wearable',
          ),
          (
            at: DateTime(2030, 1, 7, 12),
            value: 104,
            source: 'com.xiaomi.wearable',
          ),
        ]
        ..resting = [
          (
            at: DateTime(2030, 1, 7, 7),
            value: 63,
            source: 'com.xiaomi.wearable',
          ),
        ]
        ..oxygen = [
          (
            at: DateTime(2030, 1, 7, 6),
            value: 97,
            source: 'com.xiaomi.wearable',
          ),
        ]
        ..stages = [
          (
            from: DateTime(2030, 1, 6, 23),
            to: DateTime(2030, 1, 7, 1),
            stage: HcSleepStage.light,
          ),
          (
            from: DateTime(2030, 1, 7, 1),
            to: DateTime(2030, 1, 7, 2, 30),
            stage: HcSleepStage.deep,
          ),
          (
            from: DateTime(2030, 1, 7, 2, 30),
            to: DateTime(2030, 1, 7, 2, 45),
            stage: HcSleepStage.awake,
          ),
        ];
      await health.attachUser('elder-1');
      expect(health.watchLinked, isFalse);
      expect(health.watch, isNull);

      expect(await health.connectHealthConnect(), isTrue);
      final watch = health.watch!;
      expect(watch.source, 'Mi Fitness');
      expect(watch.latestHeartRate!.value, 78);
      expect(watch.restingHeartRate, 63);
      expect(watch.lowestHeartRateToday, 61);
      expect(watch.highestHeartRateToday, 104);
      expect(watch.latestOxygen!.value, 97);
      expect(watch.lastNight[HcSleepStage.deep], const Duration(minutes: 90));
      // Time awake is not counted as sleep.
      expect(watch.lastNightAsleep, const Duration(hours: 3, minutes: 30));
      expect(health.watchSyncedAt, now);
      // Sent to caregivers with the well-being summary.
      expect(sharedWatch!.heartRate, 78);
      expect(sharedWatch!.source, 'Mi Fitness');
      expect(sharedWatch!.sleepMinutes, 210);
      // The everyday Health Connect data is allowed on the same screen.
      expect(health.healthConnectConnected, isTrue);

      // A new reading arrives after the watch syncs again.
      hc.heart = [
        ...hc.heart,
        (
          at: DateTime(2030, 1, 7, 18),
          value: 82,
          source: 'com.xiaomi.wearable',
        ),
      ];
      await health.refreshWatch();
      expect(health.watch!.latestHeartRate!.value, 82);

      // Linked already: opening the app again reads it straight away.
      await health.attachUser(null);
      await health.attachUser('elder-1');
      expect(health.watchLinked, isTrue);
      expect(health.watch!.latestHeartRate!.value, 82);
    });

    test('a very high watch heart rate alerts caregivers once', () async {
      final alerts = <(String, int, DateTime)>[];
      final watched = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        onWatchAlert: (userId, kind, bpm, at) async {
          expect(kind, WatchAlert.highHeartRate);
          alerts.add((userId, bpm, at));
        },
        clock: () => now,
      );
      addTearDown(watched.dispose);
      const mi = 'com.xiaomi.wearable';
      hc
        ..watchAccess = true
        ..heart = [
          // Three hours ago: too old to alert.
          (at: now.subtract(const Duration(hours: 3)), value: 150, source: mi),
          // Just under the limit.
          (
            at: now.subtract(const Duration(minutes: 40)),
            value: 129,
            source: mi,
          ),
          (
            at: now.subtract(const Duration(minutes: 30)),
            value: 135,
            source: mi,
          ),
          (
            at: now.subtract(const Duration(minutes: 10)),
            value: 142,
            source: mi,
          ),
        ];
      await watched.attachUser('elder-1');
      // The highest recent reading, once.
      expect(alerts, hasLength(1));
      expect(alerts.single.$1, 'elder-1');
      expect(alerts.single.$2, 142);
      expect(alerts.single.$3, now.subtract(const Duration(minutes: 10)));

      // More high readings within three hours: no second alert.
      now = now.add(const Duration(hours: 1));
      hc.heart = [
        ...hc.heart,
        (at: now.subtract(const Duration(minutes: 5)), value: 138, source: mi),
      ];
      await watched.refreshWatch();
      expect(alerts, hasLength(1));

      // Later, a new high reading alerts again.
      now = now.add(const Duration(hours: 3));
      hc.heart = [
        ...hc.heart,
        (at: now.subtract(const Duration(minutes: 5)), value: 133, source: mi),
      ];
      await watched.refreshWatch();
      expect(alerts, hasLength(2));
      expect(alerts.last.$2, 133);
    });

    test('a watch read still running when another user signs in is '
        'dropped: no readings, sharing or alert for the new user', () async {
      final alerts = <(String, int)>[];
      final shares = <SharedWatch?>[];
      final watched = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        shareWatch: shares.add,
        onWatchAlert: (userId, _, bpm, _) async => alerts.add((userId, bpm)),
        clock: () => now,
      );
      addTearDown(watched.dispose);
      hc
        ..watchAccess = true
        ..heart = [
          (
            at: now.subtract(const Duration(minutes: 5)),
            value: 80,
            source: 'x',
          ),
        ];
      await watched.attachUser('user-a');
      shares.clear();

      // A's refresh is held while Health Connect has a very high reading.
      hc
        ..heart = [
          (
            at: now.subtract(const Duration(minutes: 2)),
            value: 150,
            source: 'x',
          ),
        ]
        ..holdNextRead = Completer<void>();
      final hold = hc.holdNextRead!;
      final aRefresh = watched.refreshWatch();
      await settle();

      // B signs in; their own read sees a normal heart rate.
      hc.heart = [
        (at: now.subtract(const Duration(minutes: 1)), value: 75, source: 'x'),
      ];
      await watched.attachUser('user-b');
      expect(watched.watch!.latestHeartRate!.value, 75);
      final sharedForB = shares.length;

      // A's read finishes now: it changes nothing.
      hold.complete();
      await aRefresh;
      expect(watched.watch!.latestHeartRate!.value, 75);
      expect(shares, hasLength(sharedForB), reason: 'not shared for B');
      expect(alerts, isEmpty);
      expect(watched.watchBusy, isFalse);
    });

    test(
      'a watch alert that fails to send is tried again on the next read',
      () async {
        var fail = true;
        final alerts = <int>[];
        final watched = DailyHealthViewModel(
          repository: DailyHealthRepository(await createTestDatabase()),
          steps: StepCounterService(pedometer),
          healthConnect: HealthConnectService(hc),
          onWatchAlert: (_, _, bpm, _) async {
            if (fail) throw Exception('offline');
            alerts.add(bpm);
          },
          clock: () => now,
        );
        addTearDown(watched.dispose);
        hc
          ..watchAccess = true
          ..heart = [
            (
              at: now.subtract(const Duration(minutes: 5)),
              value: 140,
              source: 'x',
            ),
          ];
        await watched.attachUser('elder-1');
        expect(alerts, isEmpty);

        // Back online a few minutes later: the alert is sent, then quiet.
        fail = false;
        now = now.add(const Duration(minutes: 15));
        await watched.refreshWatch();
        expect(alerts, [140]);
        await watched.refreshWatch();
        expect(alerts, [140]);
      },
    );

    test('a normal or old heart rate does not alert', () async {
      final alerts = <int>[];
      final watched = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        onWatchAlert: (_, _, value, _) async => alerts.add(value),
        clock: () => now,
      );
      addTearDown(watched.dispose);
      hc
        ..watchAccess = true
        ..heart = [
          (
            at: now.subtract(const Duration(minutes: 5)),
            value: 96,
            source: 'x',
          ),
          (at: now.subtract(const Duration(hours: 5)), value: 160, source: 'x'),
        ]
        ..oxygen = [
          (
            at: now.subtract(const Duration(minutes: 5)),
            value: 95,
            source: 'x',
          ),
          (at: now.subtract(const Duration(hours: 5)), value: 82, source: 'x'),
        ];
      await watched.attachUser('elder-1');
      expect(alerts, isEmpty);
    });

    test('low blood oxygen alerts with the lowest recent reading; the '
        'switch turns watch alerts off', () async {
      final alerts = <(WatchAlert, int)>[];
      final watched = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        onWatchAlert: (_, kind, value, _) async => alerts.add((kind, value)),
        clock: () => now,
      );
      addTearDown(watched.dispose);
      hc
        ..watchAccess = true
        ..oxygen = [
          (
            at: now.subtract(const Duration(minutes: 50)),
            value: 91,
            source: 'x',
          ),
          (
            at: now.subtract(const Duration(minutes: 20)),
            value: 88,
            source: 'x',
          ),
          (
            at: now.subtract(const Duration(minutes: 5)),
            value: 90,
            source: 'x',
          ),
        ]
        ..heart = [
          (
            at: now.subtract(const Duration(minutes: 5)),
            value: 131,
            source: 'x',
          ),
        ];
      await watched.attachUser('elder-1');
      expect(watched.watchAlertsOn, isTrue);
      // Both kinds, each once; oxygen with its lowest reading.
      expect(
        alerts,
        containsAll([
          (WatchAlert.lowBloodOxygen, 88),
          (WatchAlert.highHeartRate, 131),
        ]),
      );
      expect(alerts, hasLength(2));

      // Switched off: no more alerts, even after the quiet time.
      await watched.setWatchAlerts(false);
      expect(watched.watchAlertsOn, isFalse);
      now = now.add(const Duration(hours: 4));
      hc.oxygen = [
        (at: now.subtract(const Duration(minutes: 5)), value: 85, source: 'x'),
      ];
      await watched.refreshWatch();
      expect(alerts, hasLength(2));
      // ... and the choice is kept for next time.
      await watched.attachUser(null);
      await watched.attachUser('elder-1');
      expect(watched.watchAlertsOn, isFalse);
    });

    test('the watch is read again every 15 minutes and on coming back to '
        'the app', () async {
      final db = await createTestDatabase();
      fakeAsync((async) {
        var reads = 0;
        final counting = _CountingHealthConnect(() => reads++)
          ..watchAccess = true;
        final watched = DailyHealthViewModel(
          repository: DailyHealthRepository(db),
          steps: StepCounterService(pedometer),
          healthConnect: HealthConnectService(counting),
          clock: () => now,
        );
        watched.attachUser('elder-1');
        async.flushMicrotasks();
        expect(reads, 1);
        async.elapse(const Duration(minutes: 15));
        expect(reads, 2);
        async.elapse(const Duration(minutes: 30));
        expect(reads, 4);
        watched.appResumed();
        async.flushMicrotasks();
        expect(reads, 5);
        // Signed out: no more reads.
        watched.attachUser(null);
        async.elapse(const Duration(hours: 1));
        expect(reads, 5);
        watched.dispose();
      });
    });

    test('smart watch: refused or no data yet', () async {
      hc.grantWatchOnRequest = false;
      await health.attachUser('elder-1');
      // Steps and sleep allowed, heart rate and oxygen refused.
      expect(await health.connectHealthConnect(), isTrue);
      expect(health.healthConnectConnected, isTrue);
      expect(health.watchLinked, isFalse);
      hc.grantWatchOnRequest = true;
      expect(await health.connectHealthConnect(), isTrue);
      expect(health.watchLinked, isTrue);
      expect(health.watch!.hasData, isFalse);
    });
  });

  group('WatchData', () {
    test('today\'s range, last night only, and readable app names', () {
      final now = DateTime(2030, 1, 7, 10);
      final watch = WatchData.from(
        heartRates: [
          // Yesterday: not part of today's range.
          (at: DateTime(2030, 1, 6, 20), value: 140, source: 'com.mi.health'),
          (at: DateTime(2030, 1, 7, 8), value: 70, source: 'com.mi.health'),
        ],
        restingHeartRates: const [],
        oxygen: [
          // A fraction is turned into a percentage by Health Connect's
          // gateway; here it is already a percentage.
          (at: DateTime(2030, 1, 7, 6), value: 95, source: 'Samsung Health'),
        ],
        stages: [
          // The night before last: ignored.
          (
            from: DateTime(2030, 1, 5, 23),
            to: DateTime(2030, 1, 6, 6),
            stage: HcSleepStage.light,
          ),
          (
            from: DateTime(2030, 1, 6, 23),
            to: DateTime(2030, 1, 7, 6),
            stage: HcSleepStage.light,
          ),
        ],
        now: now,
      );
      expect(watch.lowestHeartRateToday, 70);
      expect(watch.highestHeartRateToday, 70);
      expect(watch.lastNight[HcSleepStage.light], const Duration(hours: 7));
      expect(watch.source, 'Mi Fitness');
      expect(
        WatchData.appName('com.sec.android.app.shealth'),
        'Samsung Health',
      );
      expect(WatchData.appName('My Watch'), 'My Watch');
      expect(const WatchData().hasData, isFalse);
    });
  });

  testWidgets('the Heart rate card shows the watch reading until a newer '
      'one is typed in', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = await createTestDatabase();
    final hc = FakeHealthConnectExternal()
      ..watchAccess = true
      ..heart = [
        (
          at: DateTime.now().subtract(const Duration(minutes: 30)),
          value: 92,
          source: 'com.xiaomi.wearable',
        ),
      ];
    final health = DailyHealthViewModel(
      repository: DailyHealthRepository(db),
      steps: StepCounterService(FakePedometerExternal()),
      healthConnect: HealthConnectService(hc),
    );
    await health.attachUser('elder-1');
    final readings = HealthViewModel(HealthRepository(db), share: (_) {})
      ..attachUser('elder-1');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: health),
          ChangeNotifierProvider.value(value: readings),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HealthTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fromWatch = find.textContaining('From your watch at');
    for (var i = 0; i < 30 && fromWatch.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    // The Heart rate card (not only the watch card) shows 92 bpm.
    expect(fromWatch, findsOneWidget);
    expect(find.text('92 /min'), findsOneWidget);
    // Blood pressure stays typed-in only.
    expect(find.text('No readings yet'), findsWidgets);

    // A reading typed in now is newer: the card shows it instead.
    await readings.add(HealthType.heartRate, 70);
    await tester.pumpAndSettle();
    expect(fromWatch, findsNothing);
    expect(find.text('70 /min'), findsOneWidget);
    health.dispose();
  });

  testWidgets('the watch card shows the readings and advice at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = await createTestDatabase();
    final now = DateTime.now();
    final hc = FakeHealthConnectExternal()
      ..watchAccess = true
      ..heart = [(at: now, value: 118, source: 'com.xiaomi.wearable')]
      ..oxygen = [(at: now, value: 92, source: 'com.xiaomi.wearable')];
    final health = DailyHealthViewModel(
      repository: DailyHealthRepository(db),
      steps: StepCounterService(FakePedometerExternal()),
      healthConnect: HealthConnectService(hc),
    );
    await health.attachUser('elder-1');
    final readings = HealthViewModel(HealthRepository(db), share: (_) {})
      ..attachUser('elder-1');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: health),
          ChangeNotifierProvider.value(value: readings),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const HealthTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.text('Health Connect');
    for (var i = 0; i < 30 && card.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    expect(find.text('118 bpm'), findsOneWidget);
    expect(find.text('92 %'), findsOneWidget);
    expect(find.textContaining('Higher than usual'), findsOneWidget);
    expect(find.textContaining('Low. Sit up'), findsOneWidget);
    expect(find.textContaining('From Mi Fitness'), findsOneWidget);
    expect(tester.takeException(), isNull);
    health.dispose();
  });

  test('the well-being summary carries the daily totals', () {
    final summary = WellbeingSummary(
      elderlyUserId: 'elder-1',
      updatedAt: DateTime(2030, 1, 7, 18),
      activity: [
        DailyActivity(
          day: DateTime(2030, 1, 7),
          steps: 3250,
          sleepMinutes: 450,
          kcalEaten: 600,
        ),
      ],
    );
    final back = WellbeingSummary.fromMap(summary.toMap());
    final today = back.activityOn(DateTime(2030, 1, 7, 9))!;
    expect(today.steps, 3250);
    expect(today.sleepMinutes, 450);
    expect(today.kcalEaten, 600);
    expect(back.activityOn(DateTime(2030, 1, 6)), isNull);
    expect(summary.toMap().toString(), isNot(contains('Nasi')));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the Health tab fits at ${(scale * 100).round()}% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final db = await createTestDatabase();
      final pedometer = FakePedometerExternal();
      final health = DailyHealthViewModel(
        repository: DailyHealthRepository(db),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
      );
      await health.attachUser('elder-1');
      await health.addFood('Nasi lemak', 400);
      await health.logSleep(
        DateTime.now().subtract(const Duration(hours: 9)),
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      final readings = HealthViewModel(HealthRepository(db), share: (_) {})
        ..attachUser('elder-1');
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: health),
            ChangeNotifierProvider.value(value: readings),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const HealthTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The Steps ring label (and the Steps card lower down, built only
      // when scrolled near at large text) opens the steps page.
      expect(find.text('Steps'), findsWidgets);
      expect(find.text('Count my steps'), findsNothing);
      // At 200% the label can sit below the screen, so its tap action is
      // run directly instead of tapping a point.
      final stepsLink = find
          .ancestor(
            of: find.text('Steps').first,
            matching: find.byType(InkWell),
          )
          .first;
      tester.widget<InkWell>(stepsLink).onTap!();
      await tester.pumpAndSettle();
      // The steps page is a list too; at large text the button is lower.
      final countButton = find.text('Count my steps');
      for (var i = 0; i < 20 && countButton.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      expect(countButton, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Lower cards are built as they scroll into view.
      for (final text in ['Last night: 8 h 0 min', 'Eaten today: 400 kcal']) {
        await tester.dragUntilVisible(
          find.textContaining(text),
          find.byType(Scrollable).first,
          const Offset(0, -300),
        );
        expect(find.textContaining(text), findsOneWidget);
      }
      // Scroll through the whole tab: no overflow anywhere.
      await tester.dragUntilVisible(
        find.text('Health Connect'),
        find.byType(Scrollable).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      health.dispose();
    });
  }

  group('Food photo', () {
    test('Gemini reads the photo; checked foods are saved', () async {
      final picker = FakeImagePickerExternal();
      FoodPhotoEstimate? answer = const FoodPhotoEstimate(
        isFood: true,
        items: [
          FoodGuess(name: 'Nasi lemak', kcal: 650),
          FoodGuess(name: 'Teh tarik', kcal: 150),
        ],
      );
      final seen = <Uint8List>[];
      final health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(FakePedometerExternal()),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
        clock: () => DateTime(2030, 1, 7, 8),
        pickers: PickerService(images: picker),
        estimateFood: (photo) async {
          seen.add(photo);
          return answer;
        },
      );
      await health.attachUser('elder-1');
      expect(health.canEstimateFood, isTrue);

      // A guess comes back; nothing is saved until it is checked.
      final first = await health.estimateFoodPhoto(fromCamera: true);
      expect(first.result, FoodPhotoResult.estimated);
      expect(first.estimate!.totalKcal, 800);
      expect(picker.lastFromCamera, isTrue);
      expect(seen.single, picker.nextChatPhoto);
      expect(health.foodToday, isEmpty);
      expect(health.estimatingFood, isFalse);

      // The user keeps the rice only.
      await health.addFoods([first.estimate!.items.first]);
      expect(health.kcalToday, 650);
      expect(health.foodToday.single.name, 'Nasi lemak');

      // Not food, Gemini unreachable, and no photo taken.
      answer = const FoodPhotoEstimate(isFood: false, items: []);
      expect(
        (await health.estimateFoodPhoto(fromCamera: false)).result,
        FoodPhotoResult.notFood,
      );
      answer = null;
      expect(
        (await health.estimateFoodPhoto(fromCamera: true)).result,
        FoodPhotoResult.failed,
      );
      picker.nextChatPhoto = null;
      expect(
        (await health.estimateFoodPhoto(fromCamera: true)).result,
        FoodPhotoResult.cancelled,
      );
      expect(health.kcalToday, 650);
      health.dispose();
    });

    testWidgets('the guess is checked, corrected and saved', (tester) async {
      final health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(FakePedometerExternal()),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
        pickers: PickerService(images: FakeImagePickerExternal()),
        estimateFood: (_) async => const FoodPhotoEstimate(
          isFood: true,
          items: [
            FoodGuess(name: 'Nasi lemak', kcal: 650),
            FoodGuess(name: 'Teh tarik', kcal: 150),
          ],
        ),
      );
      await health.attachUser('elder-1');
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: health,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => takeFoodPhoto(context, fromCamera: true),
                  child: const Text('photo'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();

      // Gemini's guess, with the total.
      expect(find.text('Is this right?'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nasi lemak'), findsOneWidget);
      expect(find.text('Total: 800 kcal'), findsOneWidget);

      // Take away the drink and make the rice a smaller plate.
      await tester.tap(find.byTooltip('Remove Teh tarik'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '650'), '500');
      await tester.pumpAndSettle();
      expect(find.text('Total: 500 kcal'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(health.foodToday.single.name, 'Nasi lemak');
      expect(health.kcalToday, 500);
      expect(find.text('Added 500 kcal.'), findsOneWidget);
      health.dispose();
    });

    test(
      'the fast Lite model first; a busy model is skipped at once',
      () async {
        final asked = <String>[];
        var busy = <String>{};
        final client = MockClient((request) async {
          final model = request.url.pathSegments.last.split(':').first;
          asked.add(model);
          if (busy.contains(model)) return http.Response('busy', 503);
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'isFood': true,
                          'items': [
                            {'name': 'Nasi lemak', 'kcal': 650},
                          ],
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        });
        final service = FoodPhotoService.standard(
          apiKeys: const ['test-key'],
          client: client,
        );
        final photo = Uint8List.fromList([0xFF, 0xD8, 1]);

        // Normally one quick answer from Lite.
        expect((await service.estimate(photo))!.totalKcal, 650);
        expect(asked, ['gemini-flash-lite-latest']);

        // Lite busy: the full model straight away (not Lite three times).
        asked.clear();
        busy = {'gemini-flash-lite-latest'};
        expect((await service.estimate(photo))!.totalKcal, 650);
        expect(asked, ['gemini-flash-lite-latest', 'gemini-flash-latest']);

        // Both busy: three tries in all, then it gives up.
        asked.clear();
        busy = {'gemini-flash-lite-latest', 'gemini-flash-latest'};
        expect(await service.estimate(photo), isNull);
        expect(asked, [
          'gemini-flash-lite-latest',
          'gemini-flash-latest',
          'gemini-flash-lite-latest',
        ]);
      },
    );

    test('Try again checks the same photo without a new one', () async {
      final picker = FakeImagePickerExternal();
      var answers = 0;
      FoodPhotoEstimate? answer;
      final health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(FakePedometerExternal()),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
        pickers: PickerService(images: picker),
        estimateFood: (photo) async {
          answers++;
          return answer;
        },
      );
      await health.attachUser('elder-1');
      expect(
        (await health.estimateFoodPhoto(fromCamera: true)).result,
        FoodPhotoResult.failed,
      );
      expect(health.canRetryFoodPhoto, isTrue);

      // No camera this time (it would return nothing now).
      picker.nextChatPhoto = null;
      answer = const FoodPhotoEstimate(
        isFood: true,
        items: [FoodGuess(name: 'Roti canai', kcal: 300)],
      );
      final again = await health.estimateFoodPhoto(
        fromCamera: true,
        retry: true,
      );
      expect(again.result, FoodPhotoResult.estimated);
      expect(answers, 2);
      expect(health.canRetryFoodPhoto, isFalse, reason: 'photo not kept');
      health.dispose();
    });

    test('without a Gemini key there is no photo button', () async {
      final health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(FakePedometerExternal()),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
        pickers: PickerService(images: FakeImagePickerExternal()),
      );
      expect(health.canEstimateFood, isFalse);
      health.dispose();
    });

    test('the service sends the photo and reads a sensible answer', () async {
      final gemini = _PhotoGemini({
        'isFood': true,
        'items': [
          {'name': 'Roti canai', 'kcal': 300},
          {'name': '', 'kcal': 100},
          {'name': 'Mystery', 'kcal': 99999},
          {'name': 'Kopi O', 'kcal': 60.4},
        ],
      });
      final service = FoodPhotoService(gemini);
      final photo = Uint8List.fromList([0xFF, 0xD8, 1, 2]);
      final estimate = await service.estimate(photo, languageCode: 'ms');
      expect(gemini.media?.mimeType, 'image/jpeg');
      expect(gemini.media?.bytes, photo);
      expect(gemini.prompt, contains('Malay'));
      // Blank names and impossible amounts are left out.
      expect(
        [for (final f in estimate!.items) f.name],
        ['Roti canai', 'Kopi O'],
      );
      expect(estimate.totalKcal, 360);

      gemini.answer = {'isFood': false, 'items': <Object>[]};
      expect((await service.estimate(photo))!.isFood, isFalse);
      gemini.answer = null;
      expect(await service.estimate(photo), isNull);
    });
  });
}

/// Gemini answering a photo with a fixed reply (`null`: unreachable).
class _PhotoGemini extends GeminiExternal {
  _PhotoGemini(this.answer) : super(apiKeys: const ['test-key']);

  Map<String, dynamic>? answer;
  String? prompt;
  ({String mimeType, Uint8List bytes})? media;

  @override
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
    ({String mimeType, Uint8List bytes})? media,
  }) async {
    this.prompt = prompt;
    this.media = media;
    final reply = answer;
    if (reply == null) throw const GeminiException('HTTP 503');
    return reply;
  }
}
