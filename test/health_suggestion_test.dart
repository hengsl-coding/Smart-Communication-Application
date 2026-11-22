import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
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

HealthSuggestionService _service(List<String> requests) =>
    HealthSuggestionService(
      GeminiExternal(client: _gemini(_answer, requests), apiKeys: ['key']),
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('Health suggestion service (Gemini)', () {
    test('reads the suggestions, at most four, unknown kinds as activity',
        () async {
      final requests = <String>[];
      final tips = await _service(requests).suggest(
        HealthSnapshot(now: _now, stepsToday: 1200),
        languageCode: 'ms',
      );
      expect(tips, isNotNull);
      expect(tips!.summary, 'You are doing well today.');
      expect(tips.items, hasLength(HealthSuggestionService.maxItems));
      expect(tips.items.first.kind, SuggestionKind.activity);
      expect(tips.items[3].kind, SuggestionKind.activity);
      expect(tips.fromAi, isTrue);
      expect(tips.languageCode, 'ms');
      expect(requests.single, contains('Malay'));
    });

    test('the prompt has the records, conditions and allergies, no name', () {
      final prompt = HealthSuggestionService.prompt(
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
      const system = HealthSuggestionService.system;
      expect(system, contains('older people'));
      expect(system, contains('Never suggest running'));
      expect(system, contains('Never suggest skipping meals'));
      expect(system, contains('do not name or change medicines'));
    });

    test('no key: not available and no answer', () async {
      final service = HealthSuggestionService(
        GeminiExternal(apiKeys: const []),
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
      expect(HealthSnapshot.latestReadings([newer, older, old], _now), [
        newer,
      ]);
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
                return HealthSuggestionService.read(_answer, now: s.now);
              }
            : null,
      );
      viewModel.attachUser('elder-1');
      return viewModel;
    }

    setUp(() => snapshot = HealthSnapshot(now: _now, stepsToday: 800));

    test('asks Gemini once a day; New tips asks again for other ideas',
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
    });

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

    test('simple tips: goal reached means balance, a high reading a check',
        () {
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
}
