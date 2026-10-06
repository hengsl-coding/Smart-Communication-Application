import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_result.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_validator.dart';
import 'package:smart_communication_app/External_services/AI Subsystem/ai_subsystem.dart';

void main() {
  group('action request contract (Table 3.1.6.1)', () {
    test('parses the JSON sent by the AI subsystem', () {
      final request = ActionRequest.fromJson({
        'requestId': 'r-1',
        'action': 'CALL_CONTACT',
        'parameters': {'contactName': ' daughter ', 'ignored': null},
        'languageCode': 'ms',
      });
      expect(request.action, ActionCode.callContact);
      expect(request.parameter('contactName'), 'daughter');
      expect(request.parameters.containsKey('ignored'), isFalse);
      expect(request.languageCode, 'ms');
    });

    test('every agreed action code is supported', () {
      const agreed = [
        'CALL_CONTACT',
        'OPEN_CONTACTS',
        'READ_MESSAGE',
        'READ_NOTIFICATION',
        'READ_CONTACT_NAME',
        'CREATE_REMINDER',
        'READ_REMINDER',
        'OPEN_REMINDERS',
        'TRIGGER_EMERGENCY',
        'CHECK_SAFE_ZONE',
        'OPEN_SAFE_ZONE',
        'STOP_SPEAKING',
        'REPLAY_SPEECH',
        'SET_SPEECH_RATE',
        'SCAM_WARNING',
      ];
      expect([for (final c in ActionCode.values) c.wireName], agreed);
    });

    test('results serialise for the AI subsystem', () {
      const result = ActionResult(
        requestId: 'r-1',
        actionName: 'CALL_CONTACT',
        status: ActionStatus.clarification,
        reason: ActionReason.multipleMatches,
        message: 'Which one?',
        options: ['Mei Ling', 'Mei Hua'],
      );
      expect(result.toJson(), {
        'requestId': 'r-1',
        'action': 'CALL_CONTACT',
        'status': 'clarification',
        'reason': 'multipleMatches',
        'message': 'Which one?',
        'options': ['Mei Ling', 'Mei Hua'],
      });
    });
  });

  group('validation (FR6.2)', () {
    ActionValidation validate(String action, [Map<String, String>? params]) =>
        ActionValidator.validate(
          ActionRequest(
            requestId: 'r',
            actionName: action,
            parameters: params ?? const {},
          ),
        );

    test('unknown codes are unsupported', () {
      expect(validate('ORDER_PIZZA').issue, ValidationIssue.unsupportedAction);
    });

    test('required parameters must be present', () {
      expect(validate('CALL_CONTACT').issue, ValidationIssue.missingParameter);
      expect(
        validate('CALL_CONTACT', {'contactName': '  '}).issue,
        ValidationIssue.missingParameter,
      );
      expect(validate('CALL_CONTACT', {'contactName': 'son'}).isValid, isTrue);
      expect(validate('OPEN_CONTACTS').isValid, isTrue);
    });

    test('either alternative parameter is enough', () {
      expect(validate('READ_REMINDER', {'reminderId': 'r1'}).isValid, isTrue);
      expect(
        validate('READ_REMINDER', {'selectedReminder': 'pill'}).isValid,
        isTrue,
      );
      expect(validate('READ_REMINDER').parameters, [
        'reminderId',
        'selectedReminder',
      ]);
    });

    test('scam warnings need both text and risk level', () {
      expect(validate('SCAM_WARNING', {'warningText': 'Careful'}).parameters, [
        'riskLevel',
      ]);
      expect(
        validate('SCAM_WARNING', {
          'warningText': 'Careful',
          'riskLevel': 'extreme',
        }).issue,
        ValidationIssue.invalidParameter,
      );
      expect(
        validate('SCAM_WARNING', {
          'warningText': 'Careful',
          'riskLevel': 'HIGH',
        }).isValid,
        isTrue,
      );
    });

    test('speech rate must be slow, normal or fast', () {
      expect(
        validate('SET_SPEECH_RATE', {'speechRate': 'turbo'}).issue,
        ValidationIssue.invalidParameter,
      );
      expect(
        validate('SET_SPEECH_RATE', {'speechRate': 'slow'}).isValid,
        isTrue,
      );
    });
  });

  group('simulated AI subsystem', () {
    final ai = SimulatedAiSubsystemExternal();

    /// [action, parameters]; lists and maps are compared deeply.
    Future<List<Object?>> recognise(String text) async {
      final json = await ai.recognise(text, languageCode: 'en');
      return [json?['action'], json?['parameters']];
    }

    Future<Object?> actionOf(String text) async => (await recognise(text))[0];

    test('English commands', () async {
      expect(await recognise('Call my daughter'), [
        'CALL_CONTACT',
        {'contactName': 'my daughter'},
      ]);
      expect(await actionOf('Am I in my safe zone?'), 'CHECK_SAFE_ZONE');
      expect(await actionOf('Open safe zone settings'), 'OPEN_SAFE_ZONE');
      expect(await actionOf('Help me'), 'TRIGGER_EMERGENCY');
      expect(await actionOf('Repeat that'), 'REPLAY_SPEECH');
      expect(await actionOf('Stop'), 'STOP_SPEAKING');
      expect(await actionOf('Open my contacts'), 'OPEN_CONTACTS');
      expect(await actionOf('Show my reminders'), 'OPEN_REMINDERS');
      expect(await recognise('Read my next reminder'), [
        'READ_REMINDER',
        {'selectedReminder': 'next'},
      ]);
      expect(await recognise('Speak slower'), [
        'SET_SPEECH_RATE',
        {'speechRate': 'slow'},
      ]);
      expect(await recognise('Remind me to take my medicine at 8 pm'), [
        'CREATE_REMINDER',
        {
          'time': '20:00',
          'title': 'Take my medicine',
          'category': 'medication',
        },
      ]);
    });

    test('Bahasa Melayu commands', () async {
      expect(await recognise('Telefon anak perempuan saya'), [
        'CALL_CONTACT',
        {'contactName': 'anak perempuan saya'},
      ]);
      expect(await actionOf('Tolong saya'), 'TRIGGER_EMERGENCY');
      expect(await actionOf('Adakah saya di zon selamat?'), 'CHECK_SAFE_ZONE');
      expect(await recognise('Baca peringatan seterusnya'), [
        'READ_REMINDER',
        {'selectedReminder': 'next'},
      ]);
      expect(await recognise('Ingatkan saya makan ubat pukul 8 malam'), [
        'CREATE_REMINDER',
        {'time': '20:00', 'title': 'Makan ubat', 'category': 'medication'},
      ]);
    });

    test('a call without a name still asks for one', () async {
      expect(await recognise('call'), ['CALL_CONTACT', <String, String>{}]);
    });

    test('unrecognised phrases produce no request', () async {
      expect(
        await ai.recognise('What a lovely day', languageCode: 'en'),
        isNull,
      );
    });
  });
}
