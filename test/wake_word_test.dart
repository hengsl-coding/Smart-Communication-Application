import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/External_services/Gemini/gemini.dart';
import 'package:smart_communication_app/UI_layer/view/Chatbot View/caregiver_chat_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/view/Chatbot View/chatbot_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Permission Service/permission.dart';
import 'package:smart_communication_app/Data_layer/service/Wake Word Service/wake_word.dart';
import 'package:smart_communication_app/External_services/Permissions/permissions.dart';
import 'package:smart_communication_app/External_services/Wake Word/ww.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Wake Word ViewModel/wake_word_viewmodel.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// Stands in for Vosk: records start / stop and lets a test "say" Hi Po.
class _FakeWakeWord implements WakeWordExternal {
  _FakeWakeWord({this.configured = true});

  final bool configured;
  bool running = false;
  int starts = 0;
  void Function()? _onWake;

  void hear() => _onWake?.call();

  @override
  Future<bool> isConfigured() async => configured;

  @override
  Future<void> start(
    void Function() onWake, {
    void Function(String message)? onError,
  }) async {
    _onWake = onWake;
    running = true;
    starts++;
  }

  @override
  Future<void> stop() async => running = false;
}

class _Permissions extends PermissionsExternal {
  bool microphone = true;

  @override
  Future<bool> isGranted(AppPermission permission) async => microphone;

  @override
  Future<bool> request(AppPermission permission) async => microphone;
}

void main() {
  late _FakeWakeWord engine;
  late _Permissions permissions;
  late WakeWordViewModel wake;
  String? userId = 'elder-1';

  Future<WakeWordViewModel> create({bool configured = true}) async {
    engine = _FakeWakeWord(configured: configured);
    permissions = _Permissions();
    final viewModel = WakeWordViewModel(
      WakeWordService(engine),
      SettingsRepository(await createTestDatabase()),
      PermissionService(permissions),
      userId: () => userId,
    );
    await viewModel.initialise();
    await settle();
    return viewModel;
  }

  setUp(() => userId = 'elder-1');

  test('off until switched on; then listens while the app is open', () async {
    wake = await create();
    expect(wake.isAvailable, isTrue);
    expect(wake.isEnabled, isFalse);
    expect(engine.running, isFalse);

    expect(await wake.setEnabled(true), isTrue);
    await settle();
    expect(engine.running, isTrue);
    expect(wake.isListening, isTrue);

    // Leaving the app stops it; coming back starts it again.
    wake.setAppVisible(false);
    await settle();
    expect(engine.running, isFalse);
    wake.setAppVisible(true);
    await settle();
    expect(engine.running, isTrue);
  });

  test('pauses while something else uses the microphone', () async {
    wake = await create();
    await wake.setEnabled(true);
    await settle();
    wake.setMicBusy(true);
    await settle();
    expect(engine.running, isFalse);
    wake.setMicBusy(false);
    await settle();
    expect(engine.running, isTrue);
  });

  test('"Hi Po" hands the microphone over, then listens again', () async {
    wake = await create();
    await wake.setEnabled(true);
    await settle();
    var heard = 0;
    wake.wakeUps.listen((_) => heard++);
    engine.hear();
    engine.hear(); // while handing over: ignored
    await settle();
    expect(heard, 1);
    expect(engine.running, isFalse, reason: 'released for the request');

    // The assistant listens for the request, then finishes.
    wake.setSpeechListening(true);
    await settle();
    expect(engine.running, isFalse);
    wake.setSpeechListening(false);
    await settle();
    expect(engine.running, isTrue);
    engine.hear();
    await settle();
    expect(heard, 2);
  });

  test('without the microphone, or not set up, it stays off', () async {
    wake = await create();
    permissions.microphone = false;
    expect(await wake.setEnabled(true), isFalse);
    await settle();
    expect(wake.isEnabled, isFalse);
    expect(engine.running, isFalse);

    wake = await create(configured: false);
    expect(wake.isAvailable, isFalse);
    expect(await wake.setEnabled(true), isFalse);
    expect(engine.starts, 0);
  });

  test('signing out stops listening', () async {
    wake = await create();
    await wake.setEnabled(true);
    await settle();
    userId = null;
    wake.userChanged();
    await settle();
    expect(engine.running, isFalse);
  });

  testWidgets('"Hi Po" opens the AI Assistant listening for the request', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    final engine = _FakeWakeWord();
    final mic = FakeSpeechRecognitionExternal();
    final app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      speechRecognitionExternal: mic,
      permissionsExternal: _Permissions(),
      wakeWordExternal: engine,
    );
    await app.authViewModel.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    await (app.createContactFormViewModel(
            elderlyUserId: app.authViewModel.currentUser!.userId,
            isInitialSetup: true,
          )
          ..name = 'Mei Ling'
          ..phone = '0123456789'
          ..setRelationship('Daughter')
          ..setPrimary(true))
        .save();
    await app.safeZoneViewModel.markSetupOffered();
    await app.wakeWordViewModel.initialise();
    expect(await app.wakeWordViewModel.setEnabled(true), isTrue);
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
    expect(engine.running, isTrue);

    engine.hear();
    await tester.pumpAndSettle();
    expect(find.byType(ChatbotView), findsOneWidget);
    expect(app.speechInputViewModel.isListening, isTrue);

    mic.say('Call my daughter');
    await tester.pumpAndSettle();
    expect(onPage(find.text('Call Mei Ling?')), findsOneWidget);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  testWidgets('a caregiver: "Hi Po" opens their AI Assistant (a plain chat) '
      'listening, and the question is answered', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    final engine = _FakeWakeWord();
    final mic = FakeSpeechRecognitionExternal();
    final asked = <String>[];
    final tts = FakeTextToSpeechExternal(autoComplete: true);
    final app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: tts,
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      speechRecognitionExternal: mic,
      permissionsExternal: _Permissions(),
      wakeWordExternal: engine,
      geminiExternal: GeminiExternal(
        apiKeys: ['key'],
        client: MockClient((request) async {
          asked.add(request.body);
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
    await app.authViewModel.register(
      name: 'Mei Ling',
      age: 45,
      role: UserRole.caregiver,
      email: 'meiling@example.com',
      password: 'secret1',
    );
    await app.wakeWordViewModel.initialise();
    expect(await app.wakeWordViewModel.setEnabled(true), isTrue);
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
    expect(engine.running, isTrue);

    engine.hear();
    await tester.pumpAndSettle();
    expect(find.byType(CaregiverChatView), findsOneWidget);
    expect(
      find.byType(ChatbotView),
      findsNothing,
      reason: 'not the elderly one',
    );
    expect(app.speechInputViewModel.isListening, isTrue);

    mic.say('How can I prevent falls?');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(asked.single, contains('Caregiver: How can I prevent falls?'));
    // In the chat, and read aloud ("Read answers aloud" is on by default,
    // so the speaking panel shows it too).
    expect(
      find.descendant(
        of: find.byType(CaregiverChatView),
        matching: find.text('Keep the floor clear and well lit.'),
      ),
      findsOneWidget,
    );
    expect(tts.spoken.last, 'Keep the floor clear and well lit.');

    // It changes the app's settings when asked, through the real ones.
    final chat = app.caregiverChatViewModel;
    await tester.runAsync(() => chat.send('make the text bigger'));
    await tester.pumpAndSettle();
    expect(
      app.userProfileViewModel.profile?.textSize,
      TextSizePreference.large,
    );
    expect(chat.messages.last.undo?.value, 'standard');
    await tester.runAsync(() => chat.send('tukar ke Bahasa Melayu'));
    await tester.pumpAndSettle();
    expect(app.languageViewModel.language, AppLanguage.malay);
    // Said in the new language at once.
    expect(chat.messages.last.text, startsWith('Siap:'));
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });
}
