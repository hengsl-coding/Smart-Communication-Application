import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/chat_widgets.dart';
import 'package:intl/intl.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/UI_layer/view/Chatbot View/caregiver_chat_view.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Caregiver Chat ViewModel/caregiver_chat_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import 'package:smart_communication_app/Data_layer/service/Speech To Text Service/speech_to_text.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';

void main() {
  group('Caregiver AI Assistant', () {
    test('answers with the conversation so far; a failed answer can be '
        'asked again; another account starts empty', () async {
      final asked = <(List<(String, String)>, String)>[];
      var fail = false;
      final chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async {
          asked.add((history, message));
          return fail ? null : CaregiverAnswer('Answer to: $message');
        },
      )..attachUser('carer-1');
      expect(chat.isAvailable, isTrue);

      await chat.send('How can I prevent falls?');
      expect(chat.messages.map((m) => m.text), [
        'How can I prevent falls?',
        'Answer to: How can I prevent falls?',
      ]);

      // The earlier turns go with the next question.
      fail = true;
      await chat.send('And at night?');
      expect(asked.last.$1, [
        ('user', 'How can I prevent falls?'),
        ('assistant', 'Answer to: How can I prevent falls?'),
      ]);
      expect(chat.messages.last.failed, isTrue);

      fail = false;
      await chat.retry();
      expect(chat.messages.last.text, 'Answer to: And at night?');
      expect(
        chat.messages.where((m) => m.text == 'And at night?'),
        hasLength(1),
      );

      chat.attachUser('carer-2');
      expect(chat.messages, isEmpty);
    });

    test(
      'checked on the phone first: "contact Soon" is answered at once '
      'with Call and Chat; the wake word heard with it is taken off',
      () async {
        final asked = <String>[];
        var people = <CaregiverPerson>[(linkId: 'link-soon', name: 'Soon')];
        final chat = CaregiverChatViewModel(
          reply: (history, message, {facts = ''}) async {
            asked.add(message);
            return const CaregiverAnswer('Gemini answer');
          },
          people: () => people,
          contactText: (name) => 'Here is how to reach $name:',
        )..attachUser('carer-1');

        // As it was heard after "Hi Po".
        await chat.send('Paul can you help me contact soon');
        expect(asked, isEmpty, reason: 'no waiting for Gemini');
        expect(chat.messages.first.text, 'can you help me contact soon');
        expect(chat.messages.last.text, 'Here is how to reach Soon:');
        expect(chat.messages.last.actions, [
          (kind: CaregiverActionKind.call, linkId: 'link-soon'),
          (kind: CaregiverActionKind.chat, linkId: 'link-soon'),
        ]);

        // Malay, and "call her" with only one person.
        expect(
          chat.contactRequest('hubungi Soon sekarang')?.linkId,
          'link-soon',
        );
        expect(chat.contactRequest('please call her')?.linkId, 'link-soon');

        // Several people: found by name; unclear ones go to Gemini.
        people = [
          (linkId: 'link-soon', name: 'Soon'),
          (linkId: 'link-lian', name: 'Ah Lian'),
        ];
        expect(
          chat.contactRequest('Message Ah Lian please')?.linkId,
          'link-lian',
        );
        expect(chat.contactRequest('call her'), isNull);

        // Anything else: Gemini, without the wake word.
        await chat.send('Hi Po how do Safe Zone alerts work?');
        expect(asked.single, 'how do Safe Zone alerts work?');
        expect(chat.messages.last.text, 'Gemini answer');
        expect(chat.messages.last.actions, isEmpty);
      },
    );

    test('a question about someone takes what the caregiver can see about '
        'them; other questions take nobody\'s', () async {
      final factsFor = <List<String>>[];
      String? sentFacts;
      final chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async {
          sentFacts = facts;
          return const CaregiverAnswer(
            'Soon walked 2,300 steps and has no open alerts.',
            actions: [
              (CaregiverActionKind.report, 'Soon'),
              (CaregiverActionKind.askOk, 'Soon'),
              // Not someone they look after: dropped.
              (CaregiverActionKind.call, 'Ali'),
            ],
          );
        },
        people: () => [(linkId: 'link-soon', name: 'Soon')],
        facts: (linkIds) {
          factsFor.add(linkIds);
          return 'Soon: 2300 steps today; open alerts: none';
        },
      )..attachUser('carer-1');

      // "Today's report": about the one person they look after.
      await chat.send('can you give me a summary of today report');
      expect(factsFor.single, ['link-soon']);
      expect(sentFacts, contains('2300 steps'));
      expect(chat.messages.last.actions, [
        (kind: CaregiverActionKind.report, linkId: 'link-soon'),
        (kind: CaregiverActionKind.askOk, linkId: 'link-soon'),
      ]);

      // A general question: no one's facts are sent.
      await chat.send('What scams target older people?');
      expect(factsFor, hasLength(1));
      expect(sentFacts, isEmpty);
    });

    test('a summary with no buttons suggested offers the report; several '
        'people are told apart by name', () async {
      final chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async =>
            const CaregiverAnswer('Ah Lian is fine today.'),
        people: () => [
          (linkId: 'link-soon', name: 'Soon'),
          (linkId: 'link-lian', name: 'Ah Lian'),
        ],
        facts: (linkIds) => 'facts for $linkIds',
      )..attachUser('carer-1');
      expect(
        [for (final p in chat.aboutPeople('How is Ah Lian?')) p.linkId],
        ['link-lian'],
      );
      expect(chat.aboutPeople('any alerts today?'), hasLength(2));
      expect(chat.aboutPeople('tips for a healthy breakfast'), isEmpty);

      await chat.send('How is Ah Lian doing?');
      expect(chat.messages.last.actions, [
        (kind: CaregiverActionKind.report, linkId: 'link-lian'),
      ]);
    });

    test('Gemini\'s buttons are read: known kinds only, at most three', () {
      final answer = CaregiverChatService.read({
        'reply': 'Soon has an open SOS alert.',
        'actions': [
          {'kind': 'call', 'person': 'Soon'},
          {'kind': 'call', 'person': 'Soon'},
          {'kind': 'unlock_door', 'person': 'Soon'},
          {'kind': 'details', 'person': 'Soon'},
          {'kind': 'askOk', 'person': 'Soon'},
          {'kind': 'report', 'person': 'Soon'},
        ],
      })!;
      expect(
        [for (final a in answer.actions) a.$1],
        [
          CaregiverActionKind.call,
          CaregiverActionKind.details,
          CaregiverActionKind.askOk,
        ],
      );
      expect(CaregiverChatService.read({'reply': ''}), isNull);
      // The facts go first in the prompt, then the question.
      final prompt = CaregiverChatService.prompt(
        const [],
        'How is Soon?',
        facts: 'Soon: no open alerts',
      );
      expect(
        prompt.indexOf('Soon: no open alerts'),
        lessThan(prompt.indexOf('Caregiver: How is Soon?')),
      );
    });

    test('clear requests are carried out: call, video call, chat, report, '
        '"Are you OK?", alerts; "contact" only offers the choices', () async {
      var acts = true;
      final spoken = <String>[];
      final asked = <String>[];
      final chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async {
          asked.add(message);
          return const CaregiverAnswer('Gemini answer');
        },
        people: () => [(linkId: 'link-soon', name: 'Soon')],
        contactText: (name) => 'Here is how to reach $name:',
        doingText: (kind, name) => '${kind.name} $name',
        acts: () => acts,
        speak: spoken.add,
      )..attachUser('carer-1');

      CaregiverActionKind? kindOf(String text) => chat.commandFor(text)?.kind;
      expect(kindOf('you can directly call soon'), CaregiverActionKind.call);
      expect(
        kindOf('can you help me video call soon'),
        CaregiverActionKind.videoCall,
      );
      expect(kindOf("open Soon's report"), CaregiverActionKind.report);
      expect(kindOf('ask Soon if she is ok'), CaregiverActionKind.askOk);
      expect(
        kindOf('show me the alerts for Soon'),
        CaregiverActionKind.details,
      );
      expect(kindOf('message Soon'), CaregiverActionKind.chat);
      expect(kindOf('telefon Soon sekarang'), CaregiverActionKind.call);
      // Not a clear request: the choices, or a question for Gemini.
      expect(kindOf('help me contact soon'), isNull);
      expect(kindOf('how is Soon today'), isNull);

      // Carried out once, said, and kept as buttons.
      await chat.send('can you help me video call soon');
      expect(asked, isEmpty, reason: 'no waiting for Gemini');
      expect(chat.messages.last.text, 'videoCall Soon');
      expect(chat.messages.last.actions.first, (
        kind: CaregiverActionKind.videoCall,
        linkId: 'link-soon',
      ));
      expect(spoken.last, 'videoCall Soon');
      expect(chat.takeCommand(), (
        kind: CaregiverActionKind.videoCall,
        linkId: 'link-soon',
      ));
      expect(chat.takeCommand(), isNull, reason: 'only once');

      // "Let it do what I ask" off: only the buttons.
      acts = false;
      await chat.send('call Soon');
      expect(chat.takeCommand(), isNull);
      expect(chat.messages.last.text, 'Here is how to reach Soon:');
    });

    test('"Let it do what I ask" is kept with the profile, on by default', () {
      const profile = UserProfile(userId: 'carer-1');
      expect(profile.assistantActs, isTrue);
      final off = UserProfile.fromMap(
        profile.copyWith(assistantActs: false).toMap(),
      );
      expect(off.assistantActs, isFalse);
      expect(UserProfile.fromMap({'userId': 'carer-1'}).assistantActs, isTrue);
    });

    test('the wake word is only taken off the start', () {
      String clean(String t) => CaregiverChatViewModel.withoutWakeWord(t);
      expect(clean('Hi Po, call Soon'), 'call Soon');
      expect(
        clean('pole what scams target older people'),
        'what scams target older people',
      );
      expect(clean('Paul'), 'Paul', reason: 'nothing else said');
      expect(clean('Tell Paul I am coming'), 'Tell Paul I am coming');
      expect(clean('Poster ideas'), 'Poster ideas');
    });

    test('without Gemini there is no assistant', () async {
      final chat = CaregiverChatViewModel()..attachUser('carer-1');
      expect(chat.isAvailable, isFalse);
      await chat.send('Hello');
      expect(chat.messages, isEmpty);
    });

    test('Gemini gets only the conversation, and its reply is read', () async {
      final requests = <String>[];
      final service = CaregiverChatService(
        GeminiExternal(
          apiKeys: ['key'],
          client: MockClient((request) async {
            requests.add(request.body);
            return http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {
                          'text': jsonEncode({
                            'reply': 'Keep the floor clear and well lit.',
                          }),
                        },
                      ],
                    },
                  },
                ],
              }),
              200,
            );
          }),
        ),
      );
      expect(
        (await service.reply([
          ('user', 'Hi'),
          ('assistant', 'Hello!'),
        ], 'How can I prevent falls?'))?.text,
        'Keep the floor clear and well lit.',
      );
      final sent = requests.single;
      expect(sent, contains('Caregiver: How can I prevent falls?'));
      expect(sent, contains('Assistant: Hello!'));
      // A plain chat: no SOS or tasks in its instructions.
      expect(CaregiverChatService.system, isNot(contains('SOS button')));
      expect(CaregiverChatService.system, contains('999'));
    });

    testWidgets('the chat page: a suggested question gets an answer; no SOS', (
      tester,
    ) async {
      final chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async =>
            const CaregiverAnswer('Here are some tips.'),
      )..attachUser('carer-1');
      final speech = SpeechInputViewModel(
        SpeechToTextService(FakeSpeechRecognitionExternal()),
        () => 'en',
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: chat),
            ChangeNotifierProvider.value(value: speech),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: CaregiverChatView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('In an emergency, call 999'), findsOneWidget);
      await tester.tap(find.text('How can I prevent falls at home?'));
      await tester.pumpAndSettle();
      expect(find.text('Here are some tips.'), findsOneWidget);
      // Like the family chat: its background, the day, and each message's
      // time.
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        ChatStyle.background,
      );
      expect(find.text('Today'), findsOneWidget);
      expect(
        find.text(DateFormat.jm('en').format(chat.messages.last.at)),
        findsWidgets,
      );
      // Press and hold: the whole message is copied, without the
      // text-selection bar over the chat.
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      await tester.longPress(find.text('Here are some tips.'));
      await tester.pumpAndSettle();
      expect(copied, ['Here are some tips.']);
      expect(find.textContaining('Copied'), findsOneWidget);
      expect(find.text('Select all'), findsNothing);
      expect(find.text('SOS'), findsNothing);
      expect(find.byIcon(Icons.sos), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
