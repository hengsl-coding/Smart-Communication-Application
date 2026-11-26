import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_result.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_validator.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_rules.dart';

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
        'LOG_HEALTH_READING',
        'LOG_SLEEP',
        'READ_HEALTH_SUMMARY',
        'OPEN_HEALTH',
        'DAILY_CHECK_IN',
        'MARK_REMINDER_DONE',
        'READ_DAILY_PLAN',
        'CANCEL_EMERGENCY',
        'SEND_MESSAGE',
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

  group('intent recognition (Heng Siang Lun, UC-02)', () {
    final recognizer = IntentRecognizer();

    List<Object?> recognise(String text, {List<String> contacts = const []}) {
      final r = recognizer.recognise(text, contactNames: contacts);
      return [r.actionCode, r.parameters];
    }

    String actionOf(String text) => recognizer.recognise(text).actionCode;

    test('English commands', () {
      expect(recognise('Call my daughter'), [
        'CALL_CONTACT',
        {'contactName': 'daughter'},
      ]);
      expect(actionOf('Am I in my safe zone?'), 'CHECK_SAFE_ZONE');
      expect(actionOf('Open safe zone settings'), 'OPEN_SAFE_ZONE');
      expect(actionOf('Help me'), 'TRIGGER_EMERGENCY');
      expect(actionOf('Repeat that'), 'REPLAY_SPEECH');
      expect(actionOf('Stop'), 'STOP_SPEAKING');
      expect(actionOf('Open my contacts'), 'OPEN_CONTACTS');
      expect(actionOf('Show my reminders'), 'OPEN_REMINDERS');
      expect(recognise('Read my next reminder'), [
        'READ_REMINDER',
        {'selectedReminder': 'next'},
      ]);
      expect(recognise('Speak slower'), [
        'SET_SPEECH_RATE',
        {'speechRate': 'slow'},
      ]);
      expect(recognise('Remind me to take my medicine at 8 pm'), [
        'CREATE_REMINDER',
        {
          'time': '20:00',
          'title': 'Take my medicine',
          'category': 'medication',
        },
      ]);
      expect(recognise('Remind me to drink water at 2 pm'), [
        'CREATE_REMINDER',
        {'time': '14:00', 'title': 'Drink water', 'category': 'dailyTask'},
      ]);
    });

    test('Bahasa Melayu commands', () {
      expect(recognise('Telefon anak perempuan saya'), [
        'CALL_CONTACT',
        {'contactName': 'anak perempuan saya'},
      ]);
      expect(actionOf('Tolong saya'), 'TRIGGER_EMERGENCY');
      expect(actionOf('Adakah saya di zon selamat?'), 'CHECK_SAFE_ZONE');
      expect(recognise('Baca peringatan seterusnya'), [
        'READ_REMINDER',
        {'selectedReminder': 'next'},
      ]);
      expect(recognise('Ingatkan saya makan ubat pukul 8 malam'), [
        'CREATE_REMINDER',
        {'time': '20:00', 'title': 'Makan ubat', 'category': 'medication'},
      ]);
    });

    test('the AI subsystem\'s own routes (Table 3.2)', () {
      expect(actionOf('Is this a scam?'), 'CHECK_SCAM_MESSAGE');
      expect(actionOf('I feel lonely'), 'OPEN_CHATBOT');
      expect(actionOf('Open my profile'), 'OPEN_PROFILE_SETTING');
      expect(actionOf('What a lovely day'), 'ASK_REPEAT_COMMAND');
      expect(recognizer.recognise('').category, IntentCategory.unknown);
    });

    test('emergency words outweigh a call ("call for help")', () {
      final r = recognizer.recognise('Call for help');
      expect(r.actionCode, 'TRIGGER_EMERGENCY');
      expect(r.requiresConfirmation, isTrue);
    });

    test('a call without a name still asks for one', () {
      expect(recognise('call'), ['CALL_CONTACT', <String, String>{}]);
    });

    test('a contact name on its own means calling them (FR5.4)', () {
      expect(recognise('Mei Ling', contacts: ['Mei Ling']), [
        'CALL_CONTACT',
        {'contactName': 'Mei Ling'},
      ]);
      expect(actionOf('Mei Ling'), 'ASK_REPEAT_COMMAND');
    });
  });
}
