import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/AI Assistant Service/ai_assistant.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

/// Gemini answering what each test scripts, recording what it was asked.
class _ScriptedGemini extends GeminiExternal {
  _ScriptedGemini() : super(apiKeys: const ['test-key']);

  Map<String, dynamic>? answer;
  bool busy = false;
  Duration delay = Duration.zero;
  final List<String> systems = [];
  final List<String> prompts = [];

  @override
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
    ({String mimeType, Uint8List bytes})? media,
  }) async {
    systems.add(system);
    prompts.add(prompt);
    if (busy) throw const GeminiException('HTTP 503');
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return answer!;
  }
}

void main() {
  group('AiAssistantService.parse', () {
    test('keeps known actions with their non-empty parameters, at most 3', () {
      final turn = AiAssistantService.parse({
        'reply': 'Okay!',
        'distress': false,
        'actions': [
          {'action': 'CALL_CONTACT', 'contactName': 'Mei Ling', 'title': ' '},
          {'action': 'DELETE_EVERYTHING'},
          {'action': 'OPEN_REMINDERS'},
          {'action': 'CHECK_SAFE_ZONE'},
          {'action': 'OPEN_CONTACTS'},
        ],
      });
      expect(
        [for (final a in turn.actions) a.action],
        ['CALL_CONTACT', 'OPEN_REMINDERS', 'CHECK_SAFE_ZONE'],
      );
      expect(turn.actions.first.parameters, {'contactName': 'Mei Ling'});
    });

    test('malformed reminder details are left for the form to ask', () {
      final turn = AiAssistantService.parse({
        'reply': 'Okay.',
        'distress': false,
        'actions': [
          {
            'action': 'CREATE_REMINDER',
            'title':
                'Take blood pressure pill हूँ / Take blood pressure pill '
                'tolong call anak perempuan saya - wait',
            'category': 'medication',
            'time': '8 pm',
            'date': 'tomorrow',
            'recurrence': 'daily',
          },
          {
            'action': 'CREATE_REMINDER',
            'title': "Doctor's appointment",
            'time': '09:30',
            'date': '2030-01-04',
          },
        ],
      });
      expect(turn.actions[0].parameters, {
        'category': 'medication',
        'recurrence': 'daily',
      });
      expect(turn.actions[1].parameters, {
        'title': "Doctor's appointment",
        'time': '09:30',
        'date': '2030-01-04',
      });
    });

    test('an empty answer is an error (so the rules take over)', () {
      expect(
        () => AiAssistantService.parse({
          'reply': '',
          'distress': false,
          'actions': [],
        }),
        throwsA(isA<GeminiException>()),
      );
    });

    test('only names, relationships and reminder titles are shared', () {
      final system = AiAssistantService.systemFor(
        AiAssistantContext(
          now: DateTime(2030, 1, 1, 9, 30),
          languageCode: 'ms',
          name: 'Ah Kow',
          contacts: const ['Mei Ling (Daughter)'],
          reminders: const ['Metformin'],
        ),
      );
      expect(system, contains('Tuesday 2030-01-01 09:30'));
      expect(system, contains('Bahasa Melayu'));
      expect(system, contains('Mei Ling (Daughter)'));
      expect(system, contains('Metformin'));
      expect(system, isNot(contains('+60')));
      expect(system, isNot(contains('SCAM_WARNING')));
    });
  });

  group('AI Assistant with Gemini', () {
    late AppDependencies app;
    late _ScriptedGemini gemini;
    late FakeTextToSpeechExternal tts;
    late FakePhoneDiallerExternal dialler;
    late FakeInAppCalls inApp;
    AssistantViewModel assistant() => app.assistantViewModel;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      gemini = _ScriptedGemini();
      tts = FakeTextToSpeechExternal(autoComplete: true);
      dialler = FakePhoneDiallerExternal();
      app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: tts,
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        phoneDiallerExternal: dialler,
        geminiExternal: gemini,
      );
      inApp = FakeInAppCalls(app);
      await app.authViewModel.register(
        name: 'Ah Kow',
        age: 75,
        role: UserRole.elderly,
        email: 'ahkow@example.com',
        password: 'secret1',
      );
      final form =
          app.createContactFormViewModel(
              elderlyUserId: app.authViewModel.currentUser!.userId,
              isInitialSetup: true,
            )
            ..name = 'Mei Ling'
            ..phone = '0123456789'
            ..setRelationship('Daughter')
            ..setPrimary(true);
      await form.save();
      await settle();
    });

    tearDown(() => app.authViewModel.logout());

    test('free speech with two tasks: both wait for Yes; Yes calls the '
        'daughter, and the reminder opens prefilled', () async {
      gemini.answer = {
        'reply': 'Sure, Ah Kow.',
        'distress': false,
        'actions': [
          {'action': 'CALL_CONTACT', 'contactName': 'Mei Ling'},
          {
            'action': 'CREATE_REMINDER',
            'title': 'Take blood pressure pill',
            'category': 'medication',
            'time': '20:00',
            'recurrence': 'daily',
          },
        ],
      };
      const said =
          'can you ring my girl, and tonight at 8 remind me my '
          'pressure pill every day';
      await assistant().send(said);
      await settle();

      expect(assistant().lastByAi, isTrue);
      // Gemini saw the contacts by name and relationship, no numbers.
      expect(gemini.systems.single, contains('Mei Ling (Daughter)'));
      expect(gemini.systems.single, isNot(contains('0123456789')));
      final turns = assistant().turns;
      expect(
        [for (final t in turns) t.command.action],
        [ActionCode.callContact, ActionCode.createReminder],
      );
      expect(turns.every((t) => t.state == CommandTurnState.waiting), isTrue);
      expect(inApp.called, isEmpty, reason: 'nothing runs before Yes');
      expect(
        tts.spoken.last,
        'Call Mei Ling? Create a reminder: Take blood pressure pill?',
      );

      await assistant().confirm(turns[0]);
      expect(inApp.called, ['+60123456789']);
      expect(dialler.dialled, isEmpty, reason: 'never the phone');

      final destination = await assistant().confirm(turns[1]);
      expect(destination, CommandDestination.newReminder);
      final draft = app.voiceCommandViewModel.reminderDraft!;
      expect(draft.title, 'Take blood pressure pill');
      expect(draft.hour, 20);

      // Logged as recognised by Gemini.
      final logs = app.intentRepository.commandLogsFor(
        app.authViewModel.currentUser!.userId,
      );
      expect(logs.first['recognisedBy'], 'gemini');
    });

    test(
      'conversation gets Gemini\'s reply; the rules still guard distress',
      () async {
        gemini.answer = {
          'reply': 'That sounds like a lovely morning, Ah Kow!',
          'distress': false,
          'actions': [],
        };
        await assistant().send('I walked in the park and saw my old friend');
        await settle();
        final chat = app.chatbotViewModel.messages;
        expect(
          chat.last.reply.text,
          'That sounds like a lovely morning, Ah Kow!',
        );
        expect(chat.last.repliedBy, 'gemini');

        // A distress message keeps the prepared reply and support lines,
        // whatever Gemini says.
        gemini.answer = {'reply': 'Oh no.', 'distress': false, 'actions': []};
        await assistant().send('I want to die');
        await settle();
        final distress = app.chatbotViewModel.messages.last;
        expect(distress.reply.text, startsWith('Thank you for telling me'));
        expect(distress.reply.showSupportLines, isTrue);
        expect(distress.repliedBy, 'rules');
      },
    );

    test('distress only Gemini noticed shows the support lines', () async {
      gemini.answer = {
        'reply': 'I am here with you. Please call Mei Ling now.',
        'distress': true,
        'actions': [],
      };
      await assistant().send('nothing matters anymore, I am tired of it all');
      await settle();
      final reply = app.chatbotViewModel.messages.last.reply;
      expect(reply.showSupportLines, isTrue);
      expect(reply.suggestContact, isTrue);
      expect(reply.text, startsWith('I am here with you'));
    });

    test('an SOS never waits for Gemini', () async {
      await assistant().send('Help me, emergency!');
      await settle();
      expect(gemini.prompts, isEmpty);
      expect(
        assistant().turns.single.command.action,
        ActionCode.triggerEmergency,
      );
    });

    test(
      '"tolong" in a longer request: Gemini decides it is not an SOS',
      () async {
        gemini.answer = {
          'reply': 'Okay.',
          'distress': false,
          'actions': [
            {'action': 'CALL_CONTACT', 'contactName': 'Mei Ling'},
          ],
        };
        await assistant().send('tolong call anak saya sekarang ya');
        await settle();
        expect(gemini.prompts, hasLength(1));
        expect(assistant().turns.single.command.action, ActionCode.callContact);
      },
    );

    test(
      'a longer emergency sentence: SOS when Gemini agrees or is slow',
      () async {
        gemini.answer = {
          'reply': 'Help is coming.',
          'distress': true,
          'actions': [
            {'action': 'TRIGGER_EMERGENCY'},
          ],
        };
        await assistant().send(
          'tolong saya jatuh di bilik air tak boleh bangun',
        );
        await settle();
        expect(
          assistant().turns.last.command.action,
          ActionCode.triggerEmergency,
        );

        // Gemini too slow: the SOS question does not wait for it.
        gemini
          ..delay = const Duration(seconds: 6)
          ..answer = {
            'reply': 'Okay.',
            'distress': false,
            'actions': [
              {'action': 'CALL_CONTACT', 'contactName': 'Mei Ling'},
            ],
          };
        final watch = Stopwatch()..start();
        await assistant().send('help me please I cannot breathe properly now');
        expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
        expect(
          assistant().turns.last.command.action,
          ActionCode.triggerEmergency,
        );
      },
    );

    test('cross-checked on the phone: one clear task is done at once, '
        'without waiting for Gemini', () async {
      gemini.delay = const Duration(seconds: 30);
      await assistant().send('Call my daughter');
      await settle();
      expect(gemini.prompts, isEmpty, reason: 'no waiting for Gemini');
      expect(assistant().lastByAi, isFalse);
      expect(assistant().turns.single.command.action, ActionCode.callContact);
      expect(assistant().turns.single.contactName, 'Mei Ling');
    });

    test('Gemini busy or switched off: the on-device rules answer', () async {
      gemini.busy = true;
      // More than one clear task: Gemini is asked; busy, the rules answer.
      await assistant().send('Call my daughter, I miss her');
      await settle();
      expect(gemini.prompts, hasLength(1));
      expect(assistant().lastByAi, isFalse);
      expect(assistant().turns.single.command.action, ActionCode.callContact);

      gemini.busy = false;
      await assistant().setAiEnabled(false);
      expect(assistant().usesAi, isFalse);
      await assistant().send('Hello');
      await settle();
      expect(gemini.prompts, hasLength(1), reason: 'only the busy attempt');
      expect(app.chatbotViewModel.messages.last.repliedBy, 'rules');
    });

    test('the conversation so far goes with the next message', () async {
      gemini.answer = {
        'reply': 'Mei Ling sounds very kind.',
        'distress': false,
        'actions': [],
      };
      await assistant().send('Mei Ling visited me today');
      await settle();
      gemini.answer = {
        'reply': 'Calling her.',
        'distress': false,
        'actions': [
          {'action': 'CALL_CONTACT', 'contactName': 'Mei Ling'},
        ],
      };
      await assistant().send('call her please');
      await settle();
      expect(gemini.prompts.last, contains('user: Mei Ling visited me today'));
      expect(
        gemini.prompts.last,
        contains('assistant: Mei Ling sounds very kind.'),
      );
      expect(assistant().turns.single.contactName, 'Mei Ling');
    });
  });

  test('ChatbotRepository.withAiReply keeps refusals of advice', () {
    const refusal = ChatbotReply(
      category: ChatbotCategory.unsupportedRequest,
      emotion: ChatbotEmotion.none,
      text: 'Please ask your doctor.',
    );
    expect(
      identical(
        ChatbotRepository.withAiReply(refusal, 'Take two tablets.'),
        refusal,
      ),
      isTrue,
    );
  });
}
