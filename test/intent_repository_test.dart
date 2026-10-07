import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/command_log.dart';
import 'package:smart_communication_app/Data_layer/repository/Intent Repository/intent_recognizer.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/Data_layer/service/Text Preprocessing Service/text_preprocessing.dart';
import 'package:smart_communication_app/External_services/Local Storage/ls.dart';

/// Text preprocessing (FR02_1) and command records (FR02_11) of Heng Siang
/// Lun's Intent Recognition and Command Routing (UC-02).
void main() {
  group('TextPreprocessingService (FR02_1)', () {
    final service = TextPreprocessingService();

    test('lower case, symbols removed, single spaces', () {
      final text = service.preprocess('  Call   my DAUGHTER, please!!  ');
      expect(text.cleaned, 'call my daughter please');
      expect(text.words, ['call', 'my', 'daughter', 'please']);
    });

    test('links and phone numbers are picked out first', () {
      final text = service.preprocess(
        'Pay at bit.ly/abc or https://x.example.com now, call 012-345 6789',
      );
      expect(text.links, containsAll(['bit.ly/abc', 'https://x.example.com']));
      expect(text.phoneNumbers, ['0123456789']);
    });

    test('messaging and scam-site links are recognised', () {
      final text = service.preprocess(
        'WhatsApp wa.me/601122334455 or join t.me/promo, claim at prize.vip',
      );
      expect(
        text.links,
        containsAll(['wa.me/601122334455', 't.me/promo,', 'prize.vip']),
      );
      // A known ending must close the word.
      expect(service.preprocess('maybank.company').links, isEmpty);
    });

    test('phrases match whole words only', () {
      final text = service.preprocess('Remind me to take medicine');
      expect(text.contains('remind me'), isTrue);
      expect(text.contains('mind'), isFalse);
      expect(text.textAfter(['remind me to']), 'take medicine');
    });
  });

  group('IntentRepository command logs (FR02_11)', () {
    late LocalDatabaseService database;
    late IntentRepository intents;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      database = LocalDatabaseService(
        LocalStorageExternal(await SharedPreferences.getInstance()),
      );
      intents = IntentRepository(database, IntentRecognizer());
    });

    test('every recognised command is recorded with its intent', () async {
      final result = await intents.recognise(
        'Call my daughter',
        userId: 'u1',
        languageCode: 'en',
      );
      expect(result.actionCode, 'CALL_CONTACT');
      final log = intents.commandLogsFor('u1').single;
      expect(log['commandText'], 'Call my daughter');
      expect(log['actionCode'], 'CALL_CONTACT');
      expect(log['intentCategory'], result.category.code);
      expect(log['recognitionStatus'], 'recognised');
      expect(log['languageCode'], 'en');
      expect(log['confidence'], result.confidence);
    });

    test('unrecognised commands are recorded as unknown', () async {
      final result = await intents.recognise(
        'banana purple sky',
        userId: 'u1',
        languageCode: 'en',
      );
      expect(result.isUnknown, isTrue);
      expect(
        intents.commandLogsFor('u1').single['recognitionStatus'],
        'unknown',
      );
    });

    test('logs belong to their user and are capped at 200', () async {
      for (var i = 0; i < 205; i++) {
        await intents.recognise('Help me', userId: 'u1', languageCode: 'en');
      }
      await intents.recognise('Help me', userId: 'u2', languageCode: 'en');
      expect(intents.commandLogsFor('u1'), hasLength(200));
      expect(intents.commandLogsFor('u2'), hasLength(1));
    });

    test('nothing is recorded when nobody is signed in', () async {
      await intents.recognise('Help me', userId: null, languageCode: 'en');
      expect(database.getCollection(IntentRepository.commandLogs), isEmpty);
    });
  });
}
