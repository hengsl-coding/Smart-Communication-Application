import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Caregiver Chat ViewModel/caregiver_chat_viewmodel.dart';

/// The settings, in memory.
class _Settings implements CaregiverSettingsAccess {
  final values = <String, String>{
    'language': 'en',
    'speechRate': 'normal',
    'textSize': 'standard',
    'highContrast': 'off',
    'readAloud': 'on',
    'assistantActs': 'on',
    'wakeWord': 'off',
    'emergencyAlerts:link-soon': 'on',
    'safeZoneAlerts:link-soon': 'on',
  };
  final applied = <SettingChange>[];

  static String _key(CaregiverSetting s, String? linkId) =>
      linkId == null ? s.name : '${s.name}:$linkId';

  @override
  String? current(CaregiverSetting setting, String? linkId) =>
      values[_key(setting, linkId)];

  @override
  Future<bool> apply(SettingChange change) async {
    applied.add(change);
    values[_key(change.setting, change.linkId)] = change.value;
    return true;
  }
}

void main() {
  const people = [(linkId: 'link-soon', name: 'Soon')];

  group('Understanding a setting change', () {
    final settings = _Settings();
    SettingChange? parse(String text) => const CaregiverSettingsCommands()
        .parse(text, people: people, current: settings.current);
    (CaregiverSetting, String, String?)? of(String text) =>
        switch (parse(text)) {
          final c? => (c.setting, c.value, c.linkId),
          null => null,
        };

    test('English and Malay requests', () {
      expect(of('make the text bigger'), (
        CaregiverSetting.textSize,
        'large',
        null,
      ));
      expect(of('tukar ke Bahasa Melayu'), (
        CaregiverSetting.language,
        'ms',
        null,
      ));
      expect(of('switch to English'), (CaregiverSetting.language, 'en', null));
      expect(of('please speak slower'), (
        CaregiverSetting.speechRate,
        'slow',
        null,
      ));
      expect(of('cakap laju sikit'), (
        CaregiverSetting.speechRate,
        'fast',
        null,
      ));
      expect(of('turn on high contrast'), (
        CaregiverSetting.highContrast,
        'on',
        null,
      ));
      expect(of('stop reading aloud'), (
        CaregiverSetting.readAloud,
        'off',
        null,
      ));
      expect(of('turn on hi po'), (CaregiverSetting.wakeWord, 'on', null));
      expect(of('only buttons please'), (
        CaregiverSetting.assistantActs,
        'off',
        null,
      ));
      expect(of("turn off Soon's safe zone alerts"), (
        CaregiverSetting.safeZoneAlerts,
        'off',
        'link-soon',
      ));
      expect(of('hidupkan amaran kecemasan Soon'), (
        CaregiverSetting.emergencyAlerts,
        'on',
        'link-soon',
      ));
    });

    test('questions and other requests are not changes', () {
      expect(parse('how do Safe Zone alerts work?'), isNull);
      expect(parse('what does high contrast do?'), isNull);
      expect(parse('call Soon'), isNull);
      expect(parse('give me a summary of today report'), isNull);
      expect(parse('the text is fine'), isNull, reason: 'no change asked');
    });

    test('text size goes a step at a time', () {
      settings.values['textSize'] = 'large';
      expect(parse('make the text bigger')?.value, 'extraLarge');
      expect(parse('make the words smaller')?.value, 'standard');
      expect(parse('make the text biggest')?.value, 'extraLarge');
      settings.values['textSize'] = 'standard';
    });
  });

  group('Changing settings from the chat', () {
    late _Settings settings;
    late CaregiverChatViewModel chat;
    var asked = 0;

    setUp(() {
      settings = _Settings();
      asked = 0;
      chat = CaregiverChatViewModel(
        reply: (history, message, {facts = ''}) async {
          asked++;
          return const CaregiverAnswer('Gemini answer');
        },
        people: () => people,
        settings: settings,
        settingText: (change, reply) =>
            '${reply.name}: ${change.setting.name} ${change.value}',
      )..attachUser('carer-1');
    });

    test('done at once, with Undo that puts it back', () async {
      await chat.send('make the text bigger');
      expect(asked, 0, reason: 'no waiting for Gemini');
      expect(settings.values['textSize'], 'large');
      final done = chat.messages.last;
      expect(done.text, 'done: textSize large');
      expect(done.undo, (
        setting: CaregiverSetting.textSize,
        value: 'standard',
        linkId: null,
      ));

      await chat.applySetting(done.undo!, quiet: true);
      expect(settings.values['textSize'], 'standard');
    });

    test("turning off someone's alerts is asked first; turning them on is "
        'not', () async {
      await chat.send("turn off Soon's emergency alerts");
      expect(settings.applied, isEmpty, reason: 'not yet');
      final ask = chat.messages.last;
      expect(ask.text, 'confirmOff: emergencyAlerts off');
      expect(ask.confirm?.linkId, 'link-soon');

      await chat.applySetting(ask.confirm!);
      expect(settings.values['emergencyAlerts:link-soon'], 'off');

      await chat.send("turn on Soon's emergency alerts");
      expect(settings.values['emergencyAlerts:link-soon'], 'on');
      expect(chat.messages.last.confirm, isNull);
    });
  });
}
