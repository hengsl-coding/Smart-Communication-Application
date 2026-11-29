import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_result.dart';
import 'package:smart_communication_app/Data_layer/repository/Health Repository/health_reading.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/AI Assistant Service/ai_assistant.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

/// The assistant working in every module: health readings, sleep, the
/// health summary, check-in, reminders, emergency cancel and messages.
void main() {
  group('rule-based recognition', () {
    final recognizer = IntentRecognizer();
    IntentResult recognise(String text) => recognizer.recognise(text);

    test('a blood pressure with its numbers', () {
      final r = recognise('My blood pressure is 130 over 85');
      expect(r.actionCode, 'LOG_HEALTH_READING');
      expect(r.parameters, {
        'readingType': 'bloodPressure',
        'value': '130',
        'value2': '85',
      });
    });

    test('130/85 and Malay words', () {
      expect(recognise('tekanan darah saya 140/90').parameters, {
        'readingType': 'bloodPressure',
        'value': '140',
        'value2': '90',
      });
      expect(recognise('gula darah saya 6.5').parameters, {
        'readingType': 'bloodSugar',
        'value': '6.5',
      });
    });

    test('heart rate, weight and oxygen', () {
      expect(
        recognise('my heart rate is 72').parameters['readingType'],
        'heartRate',
      );
      expect(recognise('record my weight 58 kg').parameters, {
        'readingType': 'weight',
        'value': '58',
      });
      expect(recognise('my oxygen level is 97').parameters, {
        'readingType': 'bloodOxygen',
        'value': '97',
      });
    });

    test('asking without a number is the health summary', () {
      expect(
        recognise('what is my blood pressure').actionCode,
        'READ_HEALTH_SUMMARY',
      );
      expect(recognise('how is my health').actionCode, 'READ_HEALTH_SUMMARY');
    });

    test('sleep needs a number; a feeling goes to the chatbot', () {
      final r = recognise('I slept 7 hours last night');
      expect(r.actionCode, 'LOG_SLEEP');
      expect(r.parameters, {'hours': '7'});
      expect(recognise('I slept badly').isUnknown, isTrue);
    });

    test('check-in, medicine taken, plan, cancel and messages', () {
      expect(recognise("I'm OK today").actionCode, 'DAILY_CHECK_IN');
      expect(recognise('I took my medicine').actionCode, 'MARK_REMINDER_DONE');
      expect(recognise('saya dah makan ubat').actionCode, 'MARK_REMINDER_DONE');
      expect(recognise('what do I have today').actionCode, 'READ_DAILY_PLAN');
      expect(
        recognise('false alarm, I am safe').actionCode,
        'CANCEL_EMERGENCY',
      );
      final m = recognise('send a message I am home');
      expect(m.actionCode, 'SEND_MESSAGE');
      expect(m.parameters, {'messageText': 'i am home'});
    });

    test('times written with a dot or "p.m." keep their afternoon', () {
      for (final said in [
        'remind me to see doctor at 6.00pm',
        'remind me to see doctor at 6.00 p.m.',
        'remind me to see doctor at 6 p.m.',
      ]) {
        expect(recognise(said).parameters, {
          'time': '18:00',
          'title': 'See doctor',
          'category': 'appointment',
        }, reason: said);
      }
      expect(
        recognise('ingatkan saya jumpa doktor pukul 6.30 petang')
            .parameters['time'],
        '18:30',
      );
      expect(recognise('my weight is 58.25 kg').parameters['value'], '58.25');
    });

    test('reminders still win over health words', () {
      expect(
        recognise('Set a reminder for my blood pressure pill').actionCode,
        'CREATE_REMINDER',
      );
    });
  });

  test('Gemini readings are kept only as plain numbers', () {
    final turn = AiAssistantService.parse({
      'reply': 'Saving it.',
      'distress': false,
      'actions': [
        {
          'action': 'LOG_HEALTH_READING',
          'readingType': 'bloodPressure',
          'value': '135',
          'value2': 'eighty',
        },
        {'action': 'LOG_SLEEP', 'hours': '6.5'},
      ],
    });
    expect(turn.actions[0].parameters, {
      'readingType': 'bloodPressure',
      'value': '135',
    });
    expect(turn.actions[1].parameters, {'hours': '6.5'});
  });

  test('blood oxygen flags: low under 95%, urgent under 90%', () {
    HealthFlag flag(double v) => HealthReading(
      readingId: '',
      userId: '',
      type: HealthType.bloodOxygen,
      value: v,
      measuredAt: DateTime(2030),
    ).flag;
    expect(flag(98), HealthFlag.normal);
    expect(flag(93), HealthFlag.low);
    expect(flag(88), HealthFlag.urgent);
    expect(isPlausibleReading(HealthType.bloodOxygen, 140), isFalse);
    expect(isPlausibleReading(HealthType.bloodPressure, 130, 85), isTrue);
    expect(isPlausibleReading(HealthType.bloodPressure, 130), isFalse);
  });

  group('running the actions', () {
    late AppDependencies dependencies;
    late FakeTextToSpeechExternal tts;

    Future<ActionResult> send(String action, [Map<String, String>? p]) =>
        dependencies.voiceCommandViewModel.execute(
          ActionRequest(
            requestId: 'r-$action',
            actionName: action,
            parameters: p ?? const {},
          ),
        );

    setUp(() async {
      await initializeDateFormatting();
      SharedPreferences.setMockInitialValues({});
      tts = FakeTextToSpeechExternal(autoComplete: true);
      dependencies = AppDependencies(
        await SharedPreferences.getInstance(),
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: tts,
        locationExternal: FakeLocationExternal()..current = readingNear(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        phoneDiallerExternal: FakePhoneDiallerExternal(),
      );
      await dependencies.authViewModel.register(
        name: 'Ah Kow',
        age: 75,
        role: UserRole.elderly,
        email: 'ahkow@example.com',
        password: 'secret1',
      );
      await settle();
    });

    tearDown(() => dependencies.authViewModel.logout());

    test('a spoken blood pressure is saved, with its warning', () async {
      final result = await send('LOG_HEALTH_READING', {
        'readingType': 'bloodPressure',
        'value': '150',
        'value2': '95',
      });
      expect(result.status, ActionStatus.success);
      expect(result.message, startsWith('Saved your Blood pressure: 150/95'));
      final saved = dependencies.healthViewModel.latest(
        HealthType.bloodPressure,
      )!;
      expect((saved.value, saved.value2), (150.0, 95.0));
      expect(saved.flag, HealthFlag.high);
      expect(tts.spoken.last, result.message);
    });

    test('an impossible or incomplete reading asks again', () async {
      final result = await send('LOG_HEALTH_READING', {
        'readingType': 'heartRate',
        'value': '1300',
      });
      expect(result.status, ActionStatus.clarification);
      expect(result.message, contains('130 over 85'));
      expect(dependencies.healthViewModel.readings, isEmpty);

      final missing = await send('LOG_HEALTH_READING');
      expect(missing.reason, ActionReason.missingParameter);
    });

    test('blood oxygen without a watch', () async {
      final result = await send('LOG_HEALTH_READING', {
        'readingType': 'bloodOxygen',
        'value': '97',
      });
      expect(result.message, 'Saved your Blood oxygen: 97%.');
    });

    test('sleep hours are saved as last night', () async {
      final result = await send('LOG_SLEEP', {'hours': '7'});
      expect(result.status, ActionStatus.success);
      expect(
        dependencies.dailyHealthViewModel.lastSleep?.length,
        const Duration(hours: 7),
      );
    });

    test('the health summary reads back what was saved', () async {
      expect(
        (await send('READ_HEALTH_SUMMARY')).message,
        startsWith('I have no health records'),
      );
      await dependencies.healthViewModel.add(HealthType.heartRate, 72);
      final summary = await send('READ_HEALTH_SUMMARY');
      expect(summary.message, contains('Your last Heart rate was 72 bpm'));
    });

    test('"I am OK" with no emergency is the daily check-in', () async {
      expect(dependencies.checkInViewModel.checkedInToday, isFalse);
      final result = await send('CANCEL_EMERGENCY');
      expect(result.status, ActionStatus.success);
      expect(dependencies.checkInViewModel.checkedInToday, isTrue);
    });

    test('nothing due: says so instead of guessing', () async {
      final result = await send('MARK_REMINDER_DONE');
      expect(result.reason, ActionReason.notFound);
      expect(result.message, 'No reminder is waiting for you right now.');
    });

    test('no linked family: nothing to message', () async {
      final result = await send('SEND_MESSAGE', {'messageText': 'I am home'});
      expect(result.status, ActionStatus.failure);
      expect(result.reason, ActionReason.notAvailable);
    });

    test('Open Health goes to the Health page', () async {
      await send('OPEN_HEALTH');
      expect(
        dependencies.voiceCommandViewModel.takeDestination(),
        CommandDestination.health,
      );
    });
  });
}
