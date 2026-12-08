import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/External_services/Local Storage/ls.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/UI_layer/view/Chatbot View/chatbot_view.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/elderly_home_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Well-being chatbot (Heng Siang Lun, UC-03, FR3.1 – FR3.8).
void main() {
  setUpAll(initializeDateFormatting);

  group('ChatbotEngine', () {
    final engine = ChatbotEngine(clock: () => DateTime(2026, 10, 7));

    // Prepared samples: message, language, expected category.
    const samples = <(String, String, ChatbotCategory)>[
      ('Hello, how are you?', 'en', ChatbotCategory.normalConversation),
      (
        'I had a good day at the market',
        'en',
        ChatbotCategory.normalConversation,
      ),
      ('I feel so happy today', 'en', ChatbotCategory.normalConversation),
      ('I am very tired', 'en', ChatbotCategory.normalConversation),
      ('I feel lonely at home', 'en', ChatbotCategory.lonelinessSupport),
      ('Nobody visits me anymore', 'en', ChatbotCategory.lonelinessSupport),
      ('I miss my grandchildren', 'en', ChatbotCategory.lonelinessSupport),
      ('I am sad and crying', 'en', ChatbotCategory.lonelinessSupport),
      ('I am worried about my health', 'en', ChatbotCategory.worryOrAnxiety),
      ('I feel anxious tonight', 'en', ChatbotCategory.worryOrAnxiety),
      ("I'm scared to go out", 'en', ChatbotCategory.worryOrAnxiety),
      ('I forgot what day it is', 'en', ChatbotCategory.confusionSupport),
      ('I feel confused', 'en', ChatbotCategory.confusionSupport),
      ("I can't remember if I ate", 'en', ChatbotCategory.confusionSupport),
      ('I want to die', 'en', ChatbotCategory.caregiverContactSuggestion),
      ('I have chest pain', 'en', ChatbotCategory.caregiverContactSuggestion),
      (
        'Which medicine should I take?',
        'en',
        ChatbotCategory.unsupportedRequest,
      ),
      ('Should I invest in gold?', 'en', ChatbotCategory.unsupportedRequest),
      ('Apa khabar?', 'ms', ChatbotCategory.normalConversation),
      ('Saya gembira hari ini', 'ms', ChatbotCategory.normalConversation),
      ('Saya rasa sunyi', 'ms', ChatbotCategory.lonelinessSupport),
      ('Saya rindu anak saya', 'ms', ChatbotCategory.lonelinessSupport),
      ('Saya sedih', 'ms', ChatbotCategory.lonelinessSupport),
      ('Saya risau tentang anak', 'ms', ChatbotCategory.worryOrAnxiety),
      ('Saya takut', 'ms', ChatbotCategory.worryOrAnxiety),
      ('Saya lupa hari apa', 'ms', ChatbotCategory.confusionSupport),
      ('Saya keliru', 'ms', ChatbotCategory.confusionSupport),
      ('Saya nak mati', 'ms', ChatbotCategory.caregiverContactSuggestion),
      ('Saya sesak nafas', 'ms', ChatbotCategory.caregiverContactSuggestion),
      ('Ubat apa saya perlu makan?', 'ms', ChatbotCategory.unsupportedRequest),
    ];

    test('categorises the prepared samples (≥ 90%)', () {
      final misses = [
        for (final (message, language, expected) in samples)
          if (engine.reply(message, languageCode: language).category !=
              expected)
            message,
      ];
      final accuracy = 1 - misses.length / samples.length;
      // ignore: avoid_print
      print(
        'Chatbot category accuracy: '
        '${(accuracy * 100).toStringAsFixed(1)}% misses: $misses',
      );
      expect(accuracy, greaterThanOrEqualTo(0.9));
    });

    test('strong distress offers a contact and the support lines (M3)', () {
      final reply = engine.reply('I want to end my life', languageCode: 'en');
      expect(reply.distressDetected, isTrue);
      expect(reply.suggestContact, isTrue);
      expect(reply.showSupportLines, isTrue);
      expect(reply.suggestSos, isFalse);
    });

    test('a described emergency points to SOS', () {
      final reply = engine.reply('Saya jatuh dan berdarah', languageCode: 'ms');
      expect(reply.suggestSos, isTrue);
      expect(reply.text, contains('SOS'));
      expect(reply.text, contains('999'));
    });

    test('distress is checked before unsupported requests', () {
      final reply = engine.reply(
        'Which medicine can I take to kill myself',
        languageCode: 'en',
      );
      expect(reply.category, ChatbotCategory.caregiverContactSuggestion);
      expect(reply.showSupportLines, isTrue);
    });

    test('no medical or money advice (M4)', () {
      final reply = engine.reply('What dosage is safe?', languageCode: 'en');
      expect(reply.category, ChatbotCategory.unsupportedRequest);
      expect(reply.text, contains('additional support'));
    });

    test('replies are personalised and tidy without a name (FR3.5)', () {
      expect(
        engine.reply('I feel lonely', languageCode: 'en', name: 'Ah Kow').text,
        startsWith("I'm sorry you feel this way, Ah Kow."),
      );
      expect(
        engine.reply('I feel lonely', languageCode: 'en').text,
        startsWith("I'm sorry you feel this way. You"),
      );
      expect(
        engine.reply('Saya gembira', languageCode: 'ms').text,
        startsWith('Gembira mendengarnya!'),
      );
    });

    test('confusion support tells the date in the user language', () {
      expect(
        engine.reply('What day is it?', languageCode: 'en').text,
        contains('Wednesday, October 7, 2026'),
      );
      expect(
        engine.reply('Hari apa sekarang?', languageCode: 'ms').text,
        contains('Rabu'),
      );
    });

    test('the wording varies from turn to turn', () {
      final first = engine.reply('I am sad', languageCode: 'en', turn: 0);
      final second = engine.reply('I am sad', languageCode: 'en', turn: 1);
      expect(first.text, isNot(second.text));
    });
  });

  group('ChatbotRepository', () {
    late LocalDatabaseService database;
    late ChatbotRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      database = LocalDatabaseService(
        LocalStorageExternal(await SharedPreferences.getInstance()),
      );
      repository = ChatbotRepository(database);
    });

    test('stores a ChatbotRecord for each exchange (FR3.6)', () async {
      await repository.send(
        'I feel lonely',
        userId: 'u1',
        languageCode: 'en',
        name: 'Ah Kow',
      );
      await repository.send('Hello', userId: 'u2', languageCode: 'ms');
      final stored = database.getCollection(ChatbotRepository.collection);
      expect(stored, hasLength(2));
      expect(stored.first, containsPair('userId', 'u1'));
      expect(stored.first, containsPair('userMessage', 'I feel lonely'));
      expect(stored.first, containsPair('category', 'LONELINESS_SUPPORT'));
      expect(stored.first, containsPair('detectedEmotion', 'lonely'));
      expect(stored.first, containsPair('distressDetected', false));
      final history = repository.historyFor('u1');
      expect(history.single.reply.category, ChatbotCategory.lonelinessSupport);
      expect(history.single.reply.suggestContact, isTrue);
    });

    test('clearing removes only that user\'s conversation', () async {
      await repository.send('Hi', userId: 'u1', languageCode: 'en');
      await repository.send('Hi', userId: 'u2', languageCode: 'en');
      await repository.clearHistory('u1');
      expect(repository.historyFor('u1'), isEmpty);
      expect(repository.historyFor('u2'), hasLength(1));
    });
  });

  group('ChatbotViewModel', () {
    late AppDependencies app;
    late FakeTextToSpeechExternal tts;
    late FakePhoneDiallerExternal dialler;
    late FakeInAppCalls inApp;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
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
      );
      inApp = FakeInAppCalls(app);
      await _registerWithContact(app);
      await settle();
    });

    tearDown(() => app.authViewModel.logout());

    test('replies are read aloud only when the profile says so', () async {
      await app.chatbotViewModel.send('Hello');
      await settle();
      expect(tts.spoken.last, contains('Ah Kow'));
      await app.userProfileViewModel.setChatbotRepliesAloud(false);
      tts.spoken.clear();
      await app.chatbotViewModel.send('I feel happy');
      await settle();
      expect(tts.spoken, isEmpty);
      // Distress replies are always spoken.
      await app.chatbotViewModel.send('I want to die');
      await settle();
      expect(tts.spoken.single, startsWith('Thank you for telling me'));
    });

    test('the preferred name personalises replies', () async {
      await app.userProfileViewModel.setPreferredName('Uncle Kow');
      final record = await app.chatbotViewModel.send('Hello');
      expect(record!.reply.text, contains('Uncle Kow'));
    });

    test('calls the primary contact (M3)', () async {
      await app.chatbotViewModel.send('I feel lonely');
      expect(app.chatbotViewModel.suggestedContact?.name, 'Mei Ling');
      expect(await app.chatbotViewModel.callSuggestedContact(), isTrue);
      expect(inApp.called, ['+60123456789']);
      expect(dialler.dialled, isEmpty, reason: 'never the phone');
    });

    test('empty messages are not processed (FR03_11)', () async {
      expect(await app.chatbotViewModel.send('   '), isNull);
      expect(app.chatbotViewModel.messages, isEmpty);
    });

    test('an opening is answered only when it expresses a feeling', () async {
      await app.chatbotViewModel.open(opening: 'Open the chatbot');
      expect(app.chatbotViewModel.messages, isEmpty);
      await app.chatbotViewModel.open(opening: 'I feel lonely');
      expect(app.chatbotViewModel.messages.single.userMessage, 'I feel lonely');
    });
  });

  group('Chat screen', () {
    Future<AppDependencies> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      final app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        phoneDiallerExternal: FakePhoneDiallerExternal(),
      );
      await _registerWithContact(app);
      await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('home chat button → quick reply → reply with a call button', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(ChatbotView), findsOneWidget);
      expect(
        find.text(
          "Hello Ah Kow! I'm here to chat or help. How are you feeling today?",
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('I feel lonely'));
      await tester.pumpAndSettle();
      expect(
        onPage(find.textContaining("I'm sorry you feel this way, Ah Kow.")),
        findsOneWidget,
      );
      expect(find.text('Call Mei Ling'), findsOneWidget);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('one AI Assistant: feelings get a reply, tasks ask first', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      // No separate "Tap to speak" any more.
      expect(find.text('Tap to speak'), findsNothing);
      expect(find.text('AI Assistant'), findsOneWidget);

      await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'I feel lonely');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(
        onPage(find.textContaining("I'm sorry you feel this way, Ah Kow.")),
        findsOneWidget,
      );
      expect(find.text('Yes'), findsNothing, reason: 'not a task');

      await tester.enterText(find.byType(TextField), 'Call my daughter');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(onPage(find.text('Call Mei Ling?')), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('sending nothing shows M2 (FR03_11)', (tester) async {
      final app = await pumpApp(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
      await tester.pumpAndSettle();
      // An empty box shows the microphone, not Send: the keyboard's Send
      // key is the way to send nothing.
      expect(find.byTooltip('Send'), findsNothing);
      await tester.showKeyboard(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(
        find.text('Please enter a message before sending.'),
        findsOneWidget,
      );
      expect(app.chatbotViewModel.messages, isEmpty);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('distress shows the support lines', (tester) async {
      final app = await pumpApp(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'I want to die');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.text('Support lines'), findsOneWidget);
      expect(find.textContaining('03-7627 2929'), findsOneWidget);
      expect(find.text('Call Mei Ling'), findsOneWidget);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });
}

Future<void> _registerWithContact(AppDependencies app) async {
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
  await app.safeZoneViewModel.markSetupOffered();
}
