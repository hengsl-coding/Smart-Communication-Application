import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:smart_communication_app/Data_layer/service/Activity Service/activity.dart';
import 'package:smart_communication_app/Data_layer/service/Food Database Service/food_database.dart';
import 'package:smart_communication_app/Data_layer/service/Food Photo Service/food_photo.dart';
import 'package:smart_communication_app/Data_layer/service/Picker Service/picker.dart';
import 'package:smart_communication_app/External_services/Pedometer/pedometer.dart';
import 'package:smart_communication_app/UI_layer/view/Daily Health View/health_tab.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Daily Health ViewModel/daily_health_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'daily_health_test.dart' show FakeHealthConnectExternal;
import 'fakes.dart';
import 'test_helpers.dart';

/// The real table shipped with the app.
FoodDatabaseService _table() => FoodDatabaseService(
  load: () async => File(FoodDatabaseService.asset).readAsString(),
);

/// Gemini answering a meal photo with [items] (name, grams, kcal).
http.Client _gemini(List<Map<String, Object>> items) => MockClient(
  (request) async => http.Response(
    jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {
                'text': jsonEncode({'isFood': true, 'items': items}),
              },
            ],
          },
        },
      ],
    }),
    200,
  ),
);

class _NoSensor extends PedometerExternal {
  @override
  Stream<int> stepCounts() => const Stream.empty();

  @override
  Future<bool> hasPermission() async => false;
}

void main() {
  group('Food table (assets/data/food_calories.csv)', () {
    test('100 foods, each traced to the source and complete', () async {
      final foods = await _table().foods();
      expect(foods, hasLength(100));
      expect(foods.map((f) => f.tkpiId).toSet(), hasLength(100));
      for (final food in foods) {
        expect(food.nameEn, isNotEmpty);
        expect(food.nameMs, isNotEmpty);
        expect(food.aliases, isNotEmpty, reason: food.nameEn);
        expect(food.kcalPer100g, inInclusiveRange(1, 900), reason: food.nameEn);
        expect(food.sourceName, isNotEmpty);
      }
      final rice = foods.firstWhere((f) => f.nameEn == 'Plain rice');
      expect(rice.kcalPer100g, 180);
      expect(rice.kcalFor(250), 450);
    });

    test(
      'finds a food by its English or Malay name, or a matching word',
      () async {
        final table = _table();
        Future<String?> en(String name) async =>
            (await table.match(name))?.nameEn;

        expect(await en('Nasi lemak'), 'Coconut milk rice');
        expect(await en('Nasi lemak with egg'), 'Coconut milk rice');
        expect(
          await en('Plate of nasi lemak (rice only)'),
          'Coconut milk rice',
        );
        expect(await en('Fried rice'), 'Fried rice');
        expect(await en('Rice'), 'Plain rice');
        expect(await en('Ayam goreng'), 'Fried chicken');
        expect(await en('Fried chicken thigh'), 'Fried chicken');
        expect(await en('Kangkung belacan'), 'Stir-fried water spinach');
        expect(await en('Pisang goreng'), 'Banana fritters');
        expect(await en('Banana'), 'Banana');
        // Not in the table: no wrong match.
        expect(await en('Chicken rice'), isNull, reason: 'not "rice"');
        expect(await en('Teh tarik'), isNull);
        expect(await en('Roti canai'), isNull);
        expect(await en(''), isNull);
      },
    );

    test('search while typing, best first', () async {
      final table = _table();
      final pisang = await table.search('pisang');
      expect(pisang.map((f) => f.nameEn), contains('Banana'));
      expect(pisang.map((f) => f.nameEn), contains('Banana fritters'));
      final nas = await table.search('nas');
      expect(nas, isNotEmpty);
      expect(nas.every((f) => f.nameMs.toLowerCase().contains('nas')), isTrue);
      expect(await table.search('pizza'), isEmpty);
    });

    test('a broken table means no checks, not a crash', () async {
      final table = FoodDatabaseService(load: () async => throw 'missing');
      expect(await table.foods(), isEmpty);
      expect(await table.match('Nasi lemak'), isNull);
    });
  });

  group('Cross-checking Gemini with the food table', () {
    test('agrees, differs, or Gemini only', () async {
      final service = FoodPhotoService.standard(
        apiKeys: const ['test-key'],
        database: _table(),
        client: _gemini([
          // 200 g of nasi lemak: the table says 507 kcal, Gemini 500.
          {'name': 'Nasi lemak', 'grams': 200, 'kcal': 500},
          // 100 g of fried chicken: the table says 287, Gemini 600.
          {'name': 'Fried chicken', 'grams': 100, 'kcal': 600},
          // Not in the table.
          {'name': 'Teh tarik', 'grams': 250, 'kcal': 150},
        ]),
      );
      final estimate = await service.estimate(Uint8List.fromList([1, 2]));
      final [rice, chicken, tea] = estimate!.items;

      expect(rice.check, FoodCheck.matches);
      expect(rice.kcal, 507, reason: 'the table value is used');
      expect(rice.aiKcal, 500);
      expect(rice.reference?.nameMs, 'Nasi lemak (nasi sahaja)');

      expect(chicken.check, FoodCheck.differs);
      expect(chicken.kcal, 287);
      expect(chicken.tableKcal, 287);
      expect(chicken.aiKcal, 600);

      expect(tea.check, FoodCheck.aiOnly);
      expect(tea.kcal, 150);
      expect(tea.reference, isNull);

      expect(estimate.totalKcal, 507 + 287 + 150);
    });

    test('without a weight or a table: Gemini only', () async {
      final noWeight = FoodPhotoService.standard(
        apiKeys: const ['test-key'],
        database: _table(),
        client: _gemini([
          {'name': 'Nasi lemak', 'grams': 0, 'kcal': 500},
        ]),
      );
      final a = await noWeight.estimate(Uint8List.fromList([1]));
      expect(a!.items.single.check, FoodCheck.aiOnly);
      expect(a.items.single.kcal, 500);

      final noTable = FoodPhotoService.standard(
        apiKeys: const ['test-key'],
        client: _gemini([
          {'name': 'Nasi lemak', 'grams': 200, 'kcal': 500},
        ]),
      );
      final b = await noTable.estimate(Uint8List.fromList([1]));
      expect(b!.items.single.check, FoodCheck.aiOnly);
    });
  });

  testWidgets(
    'the review shows each check; Gemini or the table can be picked',
    (tester) async {
      final table = _table();
      final service = FoodPhotoService.standard(
        apiKeys: const ['test-key'],
        database: table,
        client: _gemini([
          {'name': 'Nasi lemak', 'grams': 200, 'kcal': 500},
          {'name': 'Fried chicken', 'grams': 100, 'kcal': 600},
          {'name': 'Teh tarik', 'grams': 250, 'kcal': 150},
        ]),
      );
      late final DailyHealthViewModel health;
      await tester.runAsync(() async {
        health = DailyHealthViewModel(
          repository: DailyHealthRepository(await createTestDatabase()),
          steps: StepCounterService(_NoSensor()),
          healthConnect: HealthConnectService(FakeHealthConnectExternal()),
          pickers: PickerService(images: FakeImagePickerExternal()),
          estimateFood: service.estimate,
          searchFoods: table.search,
        );
        await health.attachUser('elder-1');
        // The table is read once, outside the fake clock.
        await table.foods();
      });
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
      await tester.runAsync(() async {
        await tester.tap(find.text('photo'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Checked with the food database: Coconut milk rice, about 200 g',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Gemini and the food database differ'),
        findsOneWidget,
      );
      // Each food on its own card; the last one further down.
      await tester.scrollUntilVisible(
        find.textContaining('Indonesian Food Composition Table'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.text('Not in the food database: Gemini AI estimate only'),
        findsOneWidget,
      );
      // The table's values first: 507 + 287 + 150.
      expect(find.text('Total: 944 kcal'), findsOneWidget);

      // Pick Gemini's 600 for the chicken.
      await tester.scrollUntilVisible(
        find.text('Gemini: 600 kcal'),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gemini: 600 kcal'));
      await tester.pumpAndSettle();
      expect(find.text('Total: 1,257 kcal'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(health.kcalToday, 1257);

      // The agreement count for the report: one matched, one differed
      // (and Gemini's value was kept), one was not in the table.
      final stats = health.foodCheckStats;
      expect(stats.matches, 1);
      expect(stats.differs, 1);
      expect(stats.keptGemini, 1);
      expect(stats.aiOnly, 1);
      expect(stats.agreementPercent, 50);
      expect(stats.coveragePercent, 67);
      health.dispose();
    },
  );

  testWidgets('the review fits a small phone at 200% text', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final table = _table();
    final service = FoodPhotoService.standard(
      apiKeys: const ['test-key'],
      database: table,
      client: _gemini([
        {'name': 'Nasi lemak', 'grams': 200, 'kcal': 500},
        {'name': 'Fried chicken', 'grams': 100, 'kcal': 600},
        {'name': 'Teh tarik', 'grams': 250, 'kcal': 150},
      ]),
    );
    late final DailyHealthViewModel health;
    await tester.runAsync(() async {
      health = DailyHealthViewModel(
        repository: DailyHealthRepository(await createTestDatabase()),
        steps: StepCounterService(_NoSensor()),
        healthConnect: HealthConnectService(FakeHealthConnectExternal()),
        pickers: PickerService(images: FakeImagePickerExternal()),
        estimateFood: service.estimate,
        searchFoods: table.search,
      );
      await health.attachUser('elder-1');
      // The table is read once, outside the fake clock.
      await table.foods();
    });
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
    await tester.runAsync(() async {
      await tester.tap(find.text('photo'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    for (final text in [
      'Checked with the food database: Coconut milk rice, about 200 g',
      'Gemini: 600 kcal',
      'Not in the food database: Gemini AI estimate only',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: text);
    }
    expect(find.text('Save'), findsOneWidget);
    health.dispose();
  });
}
