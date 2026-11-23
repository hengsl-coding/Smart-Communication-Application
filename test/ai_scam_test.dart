import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Scam Detection Repository/scam_detection_record.dart';
import 'package:smart_communication_app/Data_layer/service/AI Scam Service/ai_scam.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';

import 'test_helpers.dart';

/// Scam checking with Gemini, and the on-device rules as its safety floor
/// and fallback. Gemini is never called: a fake HTTP client answers.
void main() {
  /// A Gemini answer whose text is [verdict] as JSON.
  http.Response answer(Map<String, Object?> verdict) => http.Response(
    jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode(verdict)},
            ],
          },
        },
      ],
    }),
    200,
  );

  const loveScam = {
    'scamProbability': 96,
    'riskLevel': 'HIGH',
    'scamType': 'LOVE',
    'reasons': ['He asks for money for a gift stuck at customs.'],
    'flaggedMessages': [3],
  };

  group('GeminiExternal', () {
    test('limits: a few keys per model, and a total cap', () async {
      final asked = <String>[];
      GeminiExternal gateway({int? perModel, int? total}) => GeminiExternal(
        apiKeys: const ['k1', 'k2', 'k3', 'k4', 'k5'],
        attemptsPerModel: perModel,
        maxAttempts: total,
        client: MockClient((request) async {
          asked.add(
            '${request.url.pathSegments.last.split(':').first} '
            '${request.headers['x-goog-api-key']}',
          );
          return http.Response('{"error":{"status":"UNAVAILABLE"}}', 503);
        }),
      );
      Future<void> ask(GeminiExternal g) => expectLater(
        g.generateJson(system: 's', prompt: 'p', schema: const {}),
        throwsA(isA<GeminiException>()),
      );
      await ask(gateway(perModel: 2));
      expect(asked, [
        'gemini-flash-latest k1',
        'gemini-flash-latest k2',
        'gemini-flash-lite-latest k1',
        'gemini-flash-lite-latest k2',
      ]);
      asked.clear();
      await ask(gateway(total: 3));
      expect(asked, hasLength(3));
    });

    test('a busy model is skipped for the next one', () async {
      final asked = <String>[];
      final gemini = GeminiExternal(
        apiKeys: const ['key-1'],
        client: MockClient((request) async {
          asked.add(request.url.pathSegments.last);
          expect(request.headers['x-goog-api-key'], 'key-1');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(
            body['generationConfig']['responseMimeType'],
            'application/json',
          );
          return request.url.path.contains('flash-latest')
              ? http.Response('{"error":{"status":"UNAVAILABLE"}}', 503)
              : answer(loveScam);
        }),
      );
      final json = await gemini.generateJson(
        system: 's',
        prompt: 'p',
        schema: const {'type': 'OBJECT'},
      );
      expect(json['scamType'], 'LOVE');
      expect(asked, [
        'gemini-flash-latest:generateContent',
        'gemini-flash-lite-latest:generateContent',
      ]);
    });

    test('a key out of quota is asked last next time; a slow model is left '
        'for the next one', () async {
      GeminiExternal.forgetRests();
      final asked = <String>[];
      var quotaGone = true;
      final gemini = GeminiExternal(
        apiKeys: const ['q1', 'q2'],
        models: const ['gemini-flash-lite-latest'],
        client: MockClient((request) async {
          final key = request.headers['x-goog-api-key']!;
          asked.add(key);
          return key == 'q1' && quotaGone
              ? http.Response('{"error":{"status":"RESOURCE_EXHAUSTED"}}', 429)
              : answer(loveScam);
        }),
      );
      await gemini.generateJson(system: 's', prompt: 'p', schema: const {});
      expect(asked, ['q1', 'q2']);
      asked.clear();
      // q1 used up its quota: q2 first now, so no wasted try.
      await gemini.generateJson(system: 's', prompt: 'p', schema: const {});
      expect(asked, ['q2']);

      // Too slow: the next model, not every key again.
      asked.clear();
      final slow = GeminiExternal(
        apiKeys: const ['s1', 's2', 's3'],
        models: const ['gemini-flash-latest', 'gemini-flash-lite-latest'],
        timeout: const Duration(milliseconds: 50),
        client: MockClient((request) async {
          final model = request.url.pathSegments.last.split(':').first;
          asked.add('$model ${request.headers['x-goog-api-key']}');
          if (model == 'gemini-flash-latest') {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
          return answer(loveScam);
        }),
      );
      await slow.generateJson(system: 's', prompt: 'p', schema: const {});
      expect(asked, ['gemini-flash-latest s1', 'gemini-flash-lite-latest s1']);
      GeminiExternal.forgetRests();
    });

    test('no key, offline or nonsense: a GeminiException', () async {
      Future<void> expectFails(GeminiExternal gemini) => expectLater(
        gemini.generateJson(system: 's', prompt: 'p', schema: const {}),
        throwsA(isA<GeminiException>()),
      );
      await expectFails(GeminiExternal(apiKeys: const []));
      await expectFails(
        GeminiExternal(
          apiKeys: const ['k'],
          client: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
        ),
      );
      await expectFails(
        GeminiExternal(
          apiKeys: const ['k'],
          client: MockClient((_) async => http.Response('not json', 200)),
        ),
      );
    });
  });

  group('Gemini with the on-device rules', () {
    late ScamDetectionRepository repository;
    late Map<String, Object?> verdict;
    late bool geminiUp;
    late String lastPrompt;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      verdict = loveScam;
      geminiUp = true;
      repository = ScamDetectionRepository(
        await createTestDatabase(),
        ai: AiScamService(
          GeminiExternal(
            apiKeys: const ['k'],
            client: MockClient((request) async {
              if (!geminiUp) throw http.ClientException('offline');
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              lastPrompt = body['contents'][0]['parts'][0]['text'] as String;
              return answer(verdict);
            }),
          ),
        ),
      );
    });

    const chat = [
      'Good morning dear, how are you?',
      'I miss you, I will visit you soon',
      'My gift for you is stuck at customs, please pay the RM800 fee',
    ];

    ScamAnalysis rulesFor(List<String> messages) =>
        repository.detector.analyseConversation(
          lines: [
            for (final (i, m) in messages.indexed)
              (text: m, sentAt: DateTime(2030, 1, 1, 9, i)),
          ],
          sender: 'Daniel',
        );

    test(
      'Gemini decides the chance, level, kind, reasons and messages',
      () async {
        final result = await repository.withAi(
          rulesFor(chat),
          messages: chat,
          sender: 'Daniel',
          languageCode: 'ms',
        );
        expect(result.checkedByAi, isTrue);
        expect(result.riskPercent, 96);
        expect(result.riskLevel, ScamRiskLevel.high);
        expect(result.scamType, ScamType.love);
        expect(result.aiReasons.single, contains('customs'));
        expect(result.flaggedMessages, [chat[2]]);
        // Numbered messages, the sender and the reply language.
        expect(lastPrompt, contains('[3] My gift for you'));
        expect(lastPrompt, contains('Sender: "Daniel"'));
        expect(lastPrompt, contains('Bahasa Melayu'));
      },
    );

    test('an OTP request is never Low, whatever Gemini says', () async {
      verdict = {
        'scamProbability': 5,
        'riskLevel': 'LOW',
        'scamType': 'NONE',
        'reasons': <String>[],
        'flaggedMessages': <int>[],
      };
      const otp = ['Please send me the OTP you just received'];
      final result = await repository.withAi(
        rulesFor(otp),
        messages: otp,
        languageCode: 'en',
      );
      expect(result.riskLevel, ScamRiskLevel.medium);
      expect(result.riskPercent, 30);
    });

    test('without Gemini the rules decide alone', () async {
      geminiUp = false;
      final rules = rulesFor(chat);
      final result = await repository.withAi(
        rules,
        messages: chat,
        languageCode: 'en',
      );
      expect(result, same(rules));
      expect(result.checkedByAi, isFalse);
    });

    test('the AI result is stored with the check', () async {
      final result = await repository.withAi(
        rulesFor(chat),
        messages: chat,
        languageCode: 'en',
      );
      final record = await repository.save(
        userId: 'u1',
        analysis: result,
        content: chat.last,
        sender: 'Daniel',
        warningText: 'w',
      );
      final stored = repository.historyFor('u1').single;
      expect(stored.detectionId, record.detectionId);
      expect(stored.checkedByAi, isTrue);
      expect(stored.riskPercent, 96);
      expect(stored.aiReasons, result.aiReasons);
      expect(stored.scamType, ScamType.love);
    });
  });
}
