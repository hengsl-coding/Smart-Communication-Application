import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/Data_layer/service/Health Suggestion Service/health_suggestion.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Health Suggestion ViewModel/health_suggestion_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Health ViewModel/health_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'test_helpers.dart';

final _now = DateTime(2026, 11, 22, 9, 30);

HealthReading _reading(HealthType type, double value, {double? value2}) =>
    HealthReading(
      readingId: '${type.name}-$value',
      userId: 'elder-1',
      type: type,
      value: value,
      value2: value2,
      measuredAt: _now.subtract(const Duration(hours: 2)),
    );

/// Gemini answering with [answer]; the requests it gets go in [requests].
http.Client _gemini(Map<String, Object?> answer, List<String> requests) =>
    MockClient((request) async {
      requests.add(request.body);
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': jsonEncode(answer)},
                ],
              },
            },
          ],
        }),
        200,
      );
    });

const _answer = {
  'summary': 'You are doing well today.',
  'items': [
    {
      'kind': 'activity',
      'title': 'Chair leg lifts',
      'detail': 'Sit and lift each leg 5 times.',
    },
    {'kind': 'food', 'title': 'Less sugar', 'detail': 'Ask for kurang manis.'},
    {'kind': 'water', 'title': 'Drink water', 'detail': 'A glass now.'},
    {'kind': 'unknown', 'title': 'Rest a little', 'detail': 'After lunch.'},
    {'kind': 'sleep', 'title': 'Fifth one', 'detail': 'Too many.'},
  ],
};

HealthSuggestionRepository _service(List<String> requests) =>
    HealthSuggestionRepository(
      HealthSuggestionService(
        GeminiExternal(client: _gemini(_answer, requests), apiKeys: ['key']),
      ),
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('Health suggestion service (Gemini)', () {
    test(
      'reads the suggestions, at most four, unknown kinds as activity',
      () async {
        final requests = <String>[];
        final tips = await _service(requests).suggest(
          HealthSnapshot(now: _now, stepsToday: 1200),
          languageCode: 'ms',
        );
        expect(tips, isNotNull);
        expect(tips!.summary, 'You are doing well today.');
        expect(tips.items, hasLength(HealthSuggestionRepository.maxItems));
        expect(tips.items.first.kind, SuggestionKind.activity);
        expect(tips.items[3].kind, SuggestionKind.activity);
        expect(tips.fromAi, isTrue);
        expect(tips.languageCode, 'ms');
        expect(requests.single, contains('Malay'));
      },
    );

    test('the prompt has the records, conditions and allergies, no name', () {
      final prompt = HealthSuggestionRepository.prompt(
        HealthSnapshot(
          now: _now,
          stepsToday: 1500,
          stepGoal: 4000,
          sleepLastNightMinutes: 330,
          kcalToday: 900,
          readings: [_reading(HealthType.bloodPressure, 150, value2: 95)],
          conditions: 'Diabetes, knee pain',
          allergies: 'Peanuts',
        ),
        avoid: const ['Chair leg lifts'],
      );
      expect(prompt, contains('Steps today so far: 1500 (daily goal 4000)'));
      expect(prompt, contains('Sleep last night: 5 h 30 min'));
      expect(prompt, contains('900 kcal'));
      expect(prompt, contains('Blood pressure 150/95 mmHg (HIGH)'));
      expect(prompt, contains('Diabetes, knee pain'));
      expect(prompt, contains('Peanuts'));
      expect(prompt, contains('Time now: 09:30'));
      expect(prompt, contains('different ideas'));
      expect(prompt, contains('English'));
    });

    test('the instructions keep it gentle and safe for older people', () {
      const system = HealthSuggestionRepository.system;
      expect(system, contains('older people'));
      expect(system, contains('Never suggest running'));
      expect(system, contains('Never suggest skipping meals'));
      expect(system, contains('do not name or change medicines'));
    });

    test('no key: not available and no answer', () async {
      final service = HealthSuggestionRepository(
        HealthSuggestionService(GeminiExternal(apiKeys: const [])),
      );
      expect(service.isAvailable, isFalse);
      expect(await service.suggest(HealthSnapshot(now: _now)), isNull);
    });

    test('only the latest reading of each kind from two weeks', () {
      final old = HealthReading(
        readingId: 'old',
        userId: 'elder-1',
        type: HealthType.heartRate,
        value: 70,
        measuredAt: _now.subtract(const Duration(days: 20)),
      );
      final newer = _reading(HealthType.bloodSugar, 6.1);
      final older = HealthReading(
        readingId: 'older',
        userId: 'elder-1',
        type: HealthType.bloodSugar,
        value: 9,
        measuredAt: _now.subtract(const Duration(days: 2)),
      );
      expect(HealthSnapshot.latestReadings([newer, older, old], _now), [newer]);
    });
  });

  group('Health suggestion view model', () {
    late HealthSnapshot snapshot;
    late int calls;
    late List<List<String>> avoided;

    Future<HealthSuggestionViewModel> build({bool ai = true}) async {
      calls = 0;
      avoided = [];
      final viewModel = HealthSuggestionViewModel(
        storage: await createTestDatabase(),
        snapshot: () => snapshot,
        strings: () => l10n,
        suggest: ai
            ? (s, {avoid = const []}) async {
                calls++;
                avoided.add(avoid);
                return HealthSuggestionRepository.read(_answer, now: s.now);
              }
            : null,
      );
      viewModel.attachUser('elder-1');
      return viewModel;
    }

    setUp(() => snapshot = HealthSnapshot(now: _now, stepsToday: 800));

    test(
      'asks Gemini once a day; New tips asks again for other ideas',
      () async {
        final viewModel = await build();
        await viewModel.load();
        expect(calls, 1);
        expect(viewModel.suggestions!.items.first.title, 'Chair leg lifts');

        await viewModel.load();
        expect(calls, 1, reason: 'kept for the day');

        await viewModel.load(refresh: true);
        expect(calls, 2);
        expect(avoided.last, contains('Chair leg lifts'));
      },
    );

    test('a very high reading is not sent to Gemini: rest instead', () async {
      snapshot = HealthSnapshot(
        now: _now,
        readings: [_reading(HealthType.bloodPressure, 190, value2: 125)],
      );
      final viewModel = await build();
      await viewModel.load();
      expect(calls, 0);
      expect(viewModel.urgentReading?.type, HealthType.bloodPressure);
    });

    test('without Gemini: simple tips from the records', () async {
      snapshot = HealthSnapshot(
        now: _now,
        stepsToday: 500,
        sleepLastNightMinutes: 300,
      );
      final viewModel = await build(ai: false);
      await viewModel.load();
      final tips = viewModel.suggestions!;
      expect(tips.fromAi, isFalse);
      expect(
        [for (final s in tips.items) s.title],
        containsAll([
          l10n.healthTipWalkTitle,
          l10n.healthTipStretchTitle,
          l10n.healthTipSleepTitle,
          l10n.healthTipWaterTitle,
        ]),
      );
    });

    test('simple tips: goal reached means balance, a high reading a check', () {
      final goal = HealthSuggestionViewModel.basicTips(
        HealthSnapshot(now: _now, stepsToday: 5000, stepGoal: 4000),
        l10n,
      );
      expect(goal.items.first.title, l10n.healthTipGoalTitle);
      final high = HealthSuggestionViewModel.basicTips(
        HealthSnapshot(
          now: _now,
          readings: [_reading(HealthType.bloodSugar, 12)],
        ),
        l10n,
      );
      expect(high.items.first.kind, SuggestionKind.checkup);
    });
  });

  group('Suggested goals', () {
    test('Gemini gets "about you" and the goals now, never a name', () {
      final snapshot = HealthSnapshot(
        now: _now,
        age: 72,
        heightCm: 160,
        sex: Sex.female,
        mobility: Mobility.some,
        sleepGoalMinutes: 450,
        readings: [_reading(HealthType.weight, 64)],
      );
      final lines = snapshot.describe();
      expect(lines, contains('Age: 72'));
      expect(lines, contains('Sex: female'));
      expect(lines, contains('Height: 160 cm'));
      expect(lines, contains('BMI: 25.0'));
      expect(lines, contains('walks a little'));
      expect(lines, contains('4000 steps a day, 7 h 30 min sleep'));
    });

    test("Gemini's goals are kept within safe limits and rounded", () {
      final read = HealthSuggestionRepository.read({
        ..._answer,
        'goals': {
          'steps': 25000,
          'sleepHours': 4,
          'kcal': 1734,
          'reason': 'Fits your knees.',
        },
      }, now: _now)!;
      final goals = read.goals!;
      expect(goals.steps, SuggestedGoals.maxSteps);
      expect(goals.sleepMinutes, SuggestedGoals.minSleepMinutes);
      expect(goals.kcal, 1750);
      expect(goals.reason, 'Fits your knees.');

      // Kept with the day's tips.
      final again = HealthSuggestions.fromMap(read.toMap());
      expect(again.goals!.steps, goals.steps);

      // No goals in the answer: the app's own.
      final fallback = SuggestedGoals.basic(HealthSnapshot(now: _now));
      expect(
        HealthSuggestionRepository.read(
          _answer,
          now: _now,
          fallbackGoals: fallback,
        )!.goals,
        fallback,
      );
    });

    test('the simple rule: steps by how much they move, building up slowly; '
        'food from weight, height, age and sex', () {
      final sits = SuggestedGoals.basic(
        HealthSnapshot(now: _now, mobility: Mobility.limited),
      );
      expect(sits.steps, 1500);
      expect(sits.sleepMinutes, 450);
      expect(sits.kcal, 1800, reason: 'no weight or height');

      // Walks 2,000 a day now and walks easily: 1,000 more, not 5,000.
      final walker = SuggestedGoals.basic(
        HealthSnapshot(
          now: _now,
          averageSteps: 2000,
          mobility: Mobility.active,
          age: 70,
          heightCm: 165,
          sex: Sex.male,
          readings: [_reading(HealthType.weight, 65)],
        ),
      );
      expect(walker.steps, 3000);
      // (10*65 + 6.25*165 - 5*70 + 5) * 1.45 = 1,938 -> 1,950.
      expect(walker.kcal, 1950);

      // Over 80: at most 3,000.
      final older = SuggestedGoals.basic(
        HealthSnapshot(now: _now, age: 85, mobility: Mobility.active),
      );
      expect(older.steps, 3000);
    });

    test('height and sex are kept with the profile; how much they move '
        'comes from their steps', () {
      final profile = UserProfile(userId: 'elder-1')
          .copyWith(heightCm: 158, sex: Sex.female);
      final again = UserProfile.fromMap(profile.toMap());
      expect(again.heightCm, 158);
      expect(again.sex, Sex.female);
      // Older profiles without them still load.
      expect(UserProfile.fromMap({'userId': 'elder-1'}).heightCm, isNull);
      expect(again.copyWith(clearHeight: true).heightCm, isNull);

      expect(Mobility.fromSteps(null), isNull);
      expect(Mobility.fromSteps(900), Mobility.limited);
      expect(Mobility.fromSteps(2500), Mobility.some);
      expect(Mobility.fromSteps(6000), Mobility.active);
    });

    test('the user sets only the goals they tick', () async {
      final set = <(int?, int?, int?)>[];
      final viewModel = HealthSuggestionViewModel(
        storage: await createTestDatabase(),
        snapshot: () => HealthSnapshot(now: _now, mobility: Mobility.limited),
        strings: () => l10n,
        setGoals: ({steps, sleepMinutes, kcal}) async =>
            set.add((steps, sleepMinutes, kcal)),
      );
      viewModel.attachUser('elder-1');
      await viewModel.load();
      expect(viewModel.suggestions!.goals!.steps, 1500);

      expect(await viewModel.useGoals(food: false), isTrue);
      expect(set.single, (1500, 450, null));
      expect(
        await viewModel.useGoals(steps: false, sleep: false, food: false),
        isFalse,
      );
      expect(set, hasLength(1));
    });
  });
}
