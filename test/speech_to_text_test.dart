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

  testWidgets('saying "Call my daughter" opens the dialler', (tester) async {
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
    expect(dialler.dialled, isEmpty);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(dialler.dialled, ['+60123456789']);
    expect(onPage(find.text('Calling Mei Ling.')), findsOneWidget);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });
}
