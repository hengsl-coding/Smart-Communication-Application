import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Speech To Text Service/speech_to_text.dart';
import 'package:smart_communication_app/External_services/Speech Recognition/stt.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/elderly_home_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Speech-to-Text (Heng Siang Lun, UC-01, FR1.1 – FR1.6).
void main() {
  late FakeSpeechRecognitionExternal mic;
  late SpeechInputViewModel speech;
  var language = 'en';

  setUp(() {
    mic = FakeSpeechRecognitionExternal();
    language = 'en';
    speech = SpeechInputViewModel(SpeechToTextService(mic), () => language);
  });

  tearDown(() => speech.dispose());

  test('recognised words are passed on (M1)', () async {
    final heard = <String>[];
    await speech.start(heard.add);
    expect(speech.isListening, isTrue);
    expect(mic.lastLocale, 'en_US');
    mic.say('Call my daughter');
    await settle();
    expect(heard, ['Call my daughter']);
    expect(speech.recognised, isTrue);
    expect(speech.isListening, isFalse);
  });

  test('Bahasa Melayu is recognised with the Malay locale', () async {
    language = 'ms';
    await speech.start((_) {});
    expect(mic.lastLocale, 'ms_MY');
  });

  test('each failure gives the matching retry message', () async {
    for (final failure in SpeechFailure.values) {
      await speech.start((_) => fail('nothing should be recognised'));
      mic.fail(failure);
      await settle();
      expect(speech.failure, failure);
      expect(speech.isListening, isFalse);
    }
  });

  test('stopping with nothing heard means no speech (M7)', () async {
    await speech.start((_) => fail('nothing heard'));
    await speech.stop();
    await settle();
    expect(speech.failure, SpeechFailure.noSpeech);
  });

  test('microphone permission refused (M3) vs service missing (M6)', () async {
    mic.permission = false;
    await speech.start((_) {});
    expect(speech.failure, SpeechFailure.permissionDenied);
    mic
      ..permission = true
      ..available = false;
    await speech.start((_) {});
    expect(speech.failure, SpeechFailure.unavailable);
  });

  group('a pause does not cut the user off', () {
    late SpeechInputViewModel patient;
    setUp(() {
      patient = SpeechInputViewModel(
        SpeechToTextService(mic),
        () => language,
        keepListeningFor: const Duration(milliseconds: 400),
      );
    });
    tearDown(() => patient.dispose());

    test('words after a pause are added, not lost', () async {
      final heard = <String>[];
      await patient.start(heard.add);
      mic.say('Remind me to take');
      await settle();
      // The recogniser stopped at the pause: still listening, nothing lost.
      expect(patient.isListening, isTrue);
      expect(patient.words, 'Remind me to take');
      await Future<void>.delayed(const Duration(milliseconds: 320));
      mic.say('my medicine at 8 pm');
      await settle();
      expect(patient.words, 'Remind me to take my medicine at 8 pm');
      // Then a longer silence: what was said is used, in one piece.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await settle();
      expect(heard, ['Remind me to take my medicine at 8 pm']);
      expect(patient.isListening, isFalse);
    });

    test('Stop during the pause ends at once with what was said', () async {
      final heard = <String>[];
      await patient.start(heard.add);
      mic.say('Call my daughter');
      await settle();
      await patient.stop();
      await settle();
      expect(heard, ['Call my daughter']);
    });

    test('nothing said at all is still "no speech"', () async {
      await patient.start((_) => fail('nothing heard'));
      mic.fail(SpeechFailure.noSpeech);
      await settle();
      expect(patient.failure, SpeechFailure.noSpeech);
    });

    test('a recogniser error after some words keeps those words', () async {
      final heard = <String>[];
      await patient.start(heard.add);
      mic.say('I need');
      await settle();
      await Future<void>.delayed(const Duration(milliseconds: 320));
      mic.fail(SpeechFailure.noSpeech);
      await settle();
      expect(heard, ['I need']);
    });
  });

  test('Android recogniser errors are mapped', () {
    expect(
      SpeechRecognitionExternal.failureFor('error_no_match'),
      SpeechFailure.unclear,
    );
    expect(
      SpeechRecognitionExternal.failureFor('error_speech_timeout'),
      SpeechFailure.noSpeech,
    );
    expect(
      SpeechRecognitionExternal.failureFor('error_insufficient_permissions'),
      SpeechFailure.permissionDenied,
    );
    expect(
      SpeechRecognitionExternal.failureFor('error_audio_error'),
      SpeechFailure.captureFailed,
    );
    expect(
      SpeechRecognitionExternal.failureFor('error_network'),
      SpeechFailure.unavailable,
    );
  });

  testWidgets('saying "Call my daughter" rings her in PulseChat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    final dialler = FakePhoneDiallerExternal();
    final app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      speechRecognitionExternal: mic,
      phoneDiallerExternal: dialler,
    );
    final inApp = FakeInAppCalls(app);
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
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();

    // Speaking to the AI Assistant: a task is confirmed, then done.
    await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Say your message'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Listening… tap to stop'), findsOneWidget);

    mic.say('Call my daughter');
    await tester.pumpAndSettle();
    expect(onPage(find.text('Call Mei Ling?')), findsOneWidget);
    expect(inApp.called, isEmpty);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(inApp.called, ['+60123456789']);
    expect(dialler.dialled, isEmpty, reason: 'never the phone');
    expect(onPage(find.text('Calling Mei Ling.')), findsOneWidget);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });
}
