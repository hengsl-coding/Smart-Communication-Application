import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:smart_communication_app/Data_layer/service/Activity Service/activity.dart';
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

    setUp(() async {
      now = DateTime(2030, 1, 7, 18);
      pedometer = FakePedometerExternal();
      hc = FakeHealthConnectExternal();
      shared = null;
      health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(pedometer),
        healthConnect: HealthConnectService(hc),
        share: (week) => shared = week,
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
      // The Steps ring and the Steps card; the card opens its own page.
      expect(find.text('Steps'), findsNWidgets(2));
      expect(find.text('Count my steps'), findsNothing);
      final stepsCard = find.byIcon(Icons.directions_walk_rounded).first;
      await tester.ensureVisible(stepsCard);
      await tester.tap(stepsCard);
      await tester.pumpAndSettle();
      expect(find.text('Count my steps'), findsOneWidget);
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
}
