import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/profile.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  late FakeTextToSpeechExternal tts;
  late VoiceAssistanceService service;

  setUp(() {
    tts = FakeTextToSpeechExternal();
    service = VoiceAssistanceService(tts);
  });

  group('VoiceAssistanceService priority', () {
    test('equal or lower priority waits, in priority order', () async {
      service.speak('reminder', priority: SpeechPriority.reminder);
      await settle();
      service.speak('normal', priority: SpeechPriority.normal);
      service.speak('message', priority: SpeechPriority.message);
      service.speak('reminder 2', priority: SpeechPriority.reminder);
      await settle();
      expect(tts.spoken, ['reminder']);

      for (var i = 0; i < 3; i++) {
        tts.finishCurrent();
        await settle();
      }
      expect(tts.spoken, ['reminder', 'reminder 2', 'message', 'normal']);
    });

    test('a safety warning interrupts normal speech immediately', () async {
      service.speak('long message', priority: SpeechPriority.message);
      await settle();
      service.speak('Emergency!', priority: SpeechPriority.emergency);
      await settle();
      expect(tts.spoken, ['long message', 'Emergency!']);
      expect(service.current!.priority, SpeechPriority.emergency);
    });

    test(
      'stop hides speaking at once, even if the engine never confirms',
      () async {
        tts.silentEngine = true;
        service.speak('Medication reminder');
        await settle();
        expect(service.isSpeaking, isTrue);
        unawaited(service.stop());
        expect(service.isSpeaking, isFalse);
        expect(service.canReplay, isTrue);
      },
    );

    test('stop clears the queue; replay repeats the last item', () async {
      service.speak('first');
      service.speak('second');
      await settle();
      await service.stop();
      await settle();
      expect(service.isSpeaking, isFalse);
      expect(tts.spoken, ['first']);

      await service.replay();
      await settle();
      expect(tts.spoken, ['first', 'first']);
    });

    test(
      'a failed utterance marks voice as unavailable until it works',
      () async {
        tts.failNext = true;
        service.speak('hello');
        await Future<void>.delayed(VoiceAssistanceService.retryDelay * 2);
        await settle();
        expect(service.isUnavailable, isTrue);

        service.speak('again');
        await settle();
        tts.finishCurrent();
        await settle();
        expect(service.isUnavailable, isFalse);
      },
    );

    test('one failed attempt is retried before voice is unavailable', () async {
      tts.failOnce();
      service.speak('hello');
      await Future<void>.delayed(VoiceAssistanceService.retryDelay * 2);
      await settle();
      expect(tts.spoken, ['hello', 'hello']);
      tts.finishCurrent();
      await settle();
      expect(service.isUnavailable, isFalse);
    });

    test('falls back to English when no Malay voice is installed', () async {
      tts.availableLanguages = {'en-US'};
      expect(await service.setLanguage('ms'), isTrue);
      expect(tts.language, 'en-US');

      tts.availableLanguages = {};
      expect(await service.setLanguage('ms'), isFalse);
      expect(service.isUnavailable, isTrue);
    });
  });

  group('VoiceAssistanceViewModel', () {
    late ProfileRepository profiles;
    late VoiceAssistanceViewModel viewModel;

    setUp(() async {
      profiles = ProfileRepository(await createTestDatabase());
      viewModel = VoiceAssistanceViewModel(service, profiles)
        ..attachUser('elder-1');
    });

    test('scam warning is spoken before the suspicious content', () async {
      viewModel.announceScamWarning(
        'Warning: possible scam',
        suspiciousContent: 'Send your OTP now',
      );
      await settle();
      tts.finishCurrent();
      await settle();
      expect(tts.spoken, ['Warning: possible scam', 'Send your OTP now']);
    });

    test(
      'suspicious content is not read when automatic reading is off',
      () async {
        await viewModel.setAutomaticReading(false);
        viewModel.announceScamWarning(
          'Warning: possible scam',
          suspiciousContent: 'Send your OTP now',
        );
        await settle();
        tts.finishCurrent();
        await settle();
        expect(tts.spoken, ['Warning: possible scam']);
      },
    );

    test('the panel stays after speech ends (nothing moves), with what was '
        'said; Close or another screen removes it', () async {
      expect(viewModel.showPanel, isFalse);
      viewModel.speak('Call Mei Ling?');
      await settle();
      expect(viewModel.showPanel, isTrue);
      // A new screen while speaking: it stays.
      viewModel.screenChanged();
      expect(viewModel.showPanel, isTrue);
      tts.finishCurrent();
      await settle();
      expect(viewModel.isSpeaking, isFalse);
      expect(viewModel.showPanel, isTrue);
      expect(viewModel.panelText, 'Call Mei Ling?');
      viewModel.screenChanged();
      expect(viewModel.showPanel, isFalse);

      viewModel.speak('Calling Mei Ling.');
      await settle();
      await viewModel.closePanel();
      await settle();
      expect(viewModel.showPanel, isFalse);
      expect(viewModel.isSpeaking, isFalse);
    });

    test('speech rate is applied and saved to the profile', () async {
      await viewModel.setSpeechRate(SpeechRate.slow);
      expect(tts.speechRate, SpeechRate.slow.engineRate);
      expect(profiles.getProfile('elder-1').speechRate, SpeechRate.slow);
    });
  });
}
