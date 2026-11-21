import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Feedback Repository/complaint_detector.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_rules.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/UI_layer/view/Feedback View/feedback_view.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Feedback ViewModel/feedback_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// Gemini answering what the test scripts.
class _ScriptedGemini extends GeminiExternal {
  _ScriptedGemini({required bool configured})
    : super(apiKeys: configured ? const ['test-key'] : const []);

  Map<String, dynamic>? answer;

  @override
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
    ({String mimeType, Uint8List bytes})? media,
  }) async => answer!;
}

void main() {
  group('ComplaintDetector', () {
    test('complaints about the app or the assistant, and asking to give '
        'feedback', () {
      for (final text in [
        'your app sucks at AI chat',
        'This app is useless',
        'aplikasi ni teruk',
        "you don't understand me",
        'AI ni tak guna',
        'the chatbot is so stupid',
        'I want to give feedback',
        'saya nak buat aduan',
      ]) {
        expect(ComplaintDetector.isComplaint(text), isTrue, reason: text);
      }
    });

    test('feelings, health and everything else are not complaints', () {
      for (final text in [
        'I feel useless today',
        'my knee is bad',
        'I hate the rain',
        'the weather sucks',
        'call my daughter',
        'saya sedih hari ini',
        'remind me to take my pill at 8',
      ]) {
        expect(ComplaintDetector.isComplaint(text), isFalse, reason: text);
      }
    });

    test('the AI is named', () {
      expect(ComplaintDetector.isAboutAi('your app sucks at AI chat'), isTrue);
      expect(ComplaintDetector.isAboutAi('this app is slow'), isFalse);
    });
  });

  group('FeedbackViewModel', () {
    late FakeFirebaseFirestore firestore;
    List<String> chat = const [];

    setUp(() => firestore = FakeFirebaseFirestore());

    Future<FeedbackViewModel> viewModel({required bool cloud}) async =>
        FeedbackViewModel(
          repository: FeedbackRepository(
            await createTestDatabase(),
            cloud
                ? CloudDatabaseService(
                    FirebaseExternal(
                      auth: MockFirebaseAuth(),
                      firestore: firestore,
                    ),
                  )
                : null,
          ),
          userId: () => 'elder-1',
          role: () => 'elderly',
          languageCode: () => 'en',
          recentChat: () => chat,
          clock: () => DateTime(2030, 1, 7, 9),
        );

    test('sent to Firestore with its details; chat only when ticked', () async {
      chat = [for (var i = 1; i <= 8; i++) 'line $i'];
      final feedback = await viewModel(cloud: true);
      expect(
        await feedback.submit(
          topic: FeedbackTopic.aiAssistant,
          rating: 1,
          message: '  It did not understand me  ',
          source: FeedbackSource.aiChat,
        ),
        isTrue,
      );
      await feedback.submit(
        topic: FeedbackTopic.reminders,
        message: 'Louder please',
        includeChat: true,
      );
      await settle();
      final docs = (await firestore.collection('feedback').get()).docs
          .map((d) => d.data())
          .toList();
      expect(docs, hasLength(2));
      final ai = docs.firstWhere((d) => d['topic'] == 'aiAssistant');
      expect(ai['message'], 'It did not understand me');
      expect(ai['rating'], 1);
      expect(ai['source'], 'aiChat');
      expect(ai['role'], 'elderly');
      expect(ai['userId'], 'elder-1');
      expect(ai['recentChat'], isEmpty);
      final reminders = docs.firstWhere((d) => d['topic'] == 'reminders');
      expect(reminders.containsKey('rating'), isFalse);
      // The last 6 lines only.
      expect(reminders['recentChat'], [for (var i = 3; i <= 8; i++) 'line $i']);
    });

    test(
      'nothing to send is refused; on-device mode keeps it on the phone',
      () async {
        final feedback = await viewModel(cloud: false);
        expect(
          await feedback.submit(topic: FeedbackTopic.other, message: '   '),
          isFalse,
        );
        expect(
          await feedback.submit(
            topic: FeedbackTopic.other,
            rating: 5,
            message: '',
          ),
          isTrue,
        );
      },
    );
  });

  group('AI Assistant offers the feedback form', () {
    late AppDependencies app;
    late _ScriptedGemini gemini;

    Future<void> start({required bool withGemini}) async {
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      gemini = _ScriptedGemini(configured: withGemini);
      app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        geminiExternal: gemini,
      );
      await app.authViewModel.register(
        name: 'Ah Kow',
        age: 75,
        role: UserRole.elderly,
        email: 'ahkow@example.com',
        password: 'secret1',
      );
      await settle();
    }

    tearDown(() => app.authViewModel.logout());

    test('without Gemini: a complaint asks first, then opens the form '
        'filled in', () async {
      await start(withGemini: false);
      final assistant = app.assistantViewModel;
      await assistant.send('your app sucks at AI chat');
      await settle();
      final turn = assistant.turns.single;
      expect(turn.command.request.actionName, AssistantAction.openFeedback);
      expect(turn.state, CommandTurnState.waiting);
      expect(
        assistant.questionFor(turn),
        "Sorry it didn't work well. Would you like to give feedback?",
      );
      expect(await assistant.confirm(turn), CommandDestination.feedback);
      final draft = app.voiceCommandViewModel.feedbackDraft!;
      expect(draft.topic, FeedbackTopic.aiAssistant);
      expect(draft.message, 'your app sucks at AI chat');
    });

    test('distress is never taken for a complaint', () async {
      await start(withGemini: false);
      await app.assistantViewModel.send('I hate this app, I want to die');
      await settle();
      expect(app.assistantViewModel.turns, isEmpty);
      expect(app.chatbotViewModel.messages.last.reply.showSupportLines, isTrue);
    });

    test('with Gemini: its OPEN_FEEDBACK and topic are used', () async {
      await start(withGemini: true);
      gemini.answer = {
        'reply': 'Sorry about that.',
        'distress': false,
        'actions': [
          {'action': 'OPEN_FEEDBACK', 'topic': 'reminders'},
        ],
      };
      final assistant = app.assistantViewModel;
      await assistant.send('the reminder thing never rings loud enough lah');
      await settle();
      final turn = assistant.turns.single;
      expect(turn.command.request.actionName, AssistantAction.openFeedback);
      await assistant.confirm(turn);
      expect(
        app.voiceCommandViewModel.feedbackDraft!.topic,
        FeedbackTopic.reminders,
      );
    });
  });

  testWidgets('the form: filled in from the chat, a face and Send', (
    tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final feedback = FeedbackViewModel(
      repository: FeedbackRepository(
        await createTestDatabase(),
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      ),
      userId: () => 'elder-1',
      role: () => 'elderly',
      languageCode: () => 'en',
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: feedback,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openFeedbackView(
                Navigator.of(context),
                draft: (
                  topic: FeedbackTopic.aiAssistant,
                  message: 'your app sucks at AI chat',
                ),
                source: FeedbackSource.aiChat,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('your app sucks at AI chat'), findsOneWidget);
    final ai = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'AI Assistant'),
    );
    expect(ai.selected, isTrue);
    await tester.tap(find.byTooltip('Very unhappy'));
    await tester.pumpAndSettle();
    expect(find.text('Very unhappy'), findsOneWidget);
    // Built as it scrolls into view.
    final send = find.byIcon(Icons.send_rounded);
    await tester.dragUntilVisible(
      send,
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget, reason: 'the form closed');
    final doc = (await firestore.collection('feedback').get()).docs.single;
    expect(doc['rating'], 1);
    expect(doc['source'], 'aiChat');
  });
}
