import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_result.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

/// The whole app wiring with simulated devices and AI subsystem.
class _App {
  final notifications = FakeLocalNotificationsExternal();
  final tts = FakeTextToSpeechExternal(autoComplete: true);
  final gps = FakeLocationExternal()..current = readingNear(accuracy: 8);
  final sensors = FakeMotionSensorsExternal();
  final dialler = FakePhoneDiallerExternal();
  late final AppDependencies dependencies;
  late final FakeInAppCalls inApp;

  VoiceCommandViewModel get commands => dependencies.voiceCommandViewModel;
  String get userId => dependencies.authViewModel.currentUser!.userId;

  /// The newest integration log (the result returned to the AI subsystem).
  Map<String, dynamic> get lastLog =>
      dependencies.intentRepository.integrationLogsFor(userId).first;

  Future<void> start() async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    dependencies = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: notifications,
      textToSpeechExternal: tts,
      locationExternal: gps,
      motionSensorsExternal: sensors,
      phoneDiallerExternal: dialler,
    );
    inApp = FakeInAppCalls(dependencies);
    await dependencies.authViewModel.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    await addContact('Mei Ling', 'Daughter', '0123456789', primary: true);
    await settle();
  }

  Future<void> addContact(
    String name,
    String relationship,
    String phone, {
    bool primary = false,
  }) async {
    final form = dependencies.createContactFormViewModel(elderlyUserId: userId)
      ..name = name
      ..phone = phone
      ..setRelationship(relationship)
      ..setEmergencyContact(true)
      ..setPrimary(primary);
    expect(await form.save(), isTrue);
    await settle();
  }

  Future<ActionResult> send(String action, [Map<String, String>? params]) =>
      commands.execute(
        ActionRequest(
          requestId: 'r-$action',
          actionName: action,
          parameters: params ?? const {},
        ),
      );
}

void main() {
  late _App app;

  setUp(() async {
    app = _App();
    await app.start();
  });

  tearDown(() => app.dependencies.authViewModel.logout());

  group('CALL_CONTACT', () {
    test('one match rings in PulseChat and the result is returned', () async {
      final result = await app.send('CALL_CONTACT', {
        'contactName': 'my daughter',
      });
      expect(result.status, ActionStatus.success);
      expect(result.message, 'Calling Mei Ling.');
      expect(app.inApp.called, ['+60123456789']);
      expect(app.dialler.dialled, isEmpty, reason: 'never the phone');
      expect(app.lastLog['result']['status'], 'success');
      expect(app.tts.spoken.last, 'Calling Mei Ling.');
    });

    test('someone who cannot be called in PulseChat: says so, and the phone '
        'dialler never opens', () async {
      app.dependencies.contactListViewModel.appCall = (_) async => false;
      final result = await app.send('CALL_CONTACT', {
        'contactName': 'my daughter',
      });
      expect(result.status, ActionStatus.failure);
      expect(result.message, contains("can't be called in PulseChat"));
      expect(app.dialler.dialled, isEmpty);
    });

    test('several matches ask which one, then call the choice', () async {
      await app.addContact('Mei Hua', 'Daughter', '0198765432');
      final result = await app.send('CALL_CONTACT', {
        'contactName': 'daughter',
      });
      expect(result.status, ActionStatus.clarification);
      expect(result.reason, ActionReason.multipleMatches);
      expect(result.options, unorderedEquals(['Mei Ling', 'Mei Hua']));
      expect(app.inApp.called, isEmpty, reason: 'never guess');

      final index = result.options.indexOf('Mei Hua');
      final chosen = await app.commands.chooseOption(index);
      expect(chosen!.status, ActionStatus.success);
      expect(app.inApp.called, ['+60198765432']);
    });

    test('no match says the contact cannot be found', () async {
      final result = await app.send('CALL_CONTACT', {'contactName': 'Ali'});
      expect(result.status, ActionStatus.failure);
      expect(result.reason, ActionReason.notFound);
      expect(app.tts.spoken.last, 'I cannot find a contact called "Ali".');
    });

    test('a missing name asks who to call', () async {
      final result = await app.send('CALL_CONTACT');
      expect(result.status, ActionStatus.clarification);
      expect(result.reason, ActionReason.missingParameter);
      expect(result.message, 'Who do you want to call?');
    });
  });

  test('unsupported actions are rejected (FR6.2)', () async {
    final result = await app.send('ORDER_PIZZA');
    expect(result.status, ActionStatus.failure);
    expect(result.reason, ActionReason.unsupportedAction);
    expect(app.lastLog['result']['action'], 'ORDER_PIZZA');
  });

  group('TRIGGER_EMERGENCY (C6)', () {
    test('asks first; "yes" activates the emergency', () async {
      final pending = app.send('TRIGGER_EMERGENCY');
      await settle();
      expect(app.commands.awaitingEmergencyConfirmation, isTrue);
      expect(app.dependencies.emergencyViewModel.phase, EmergencyPhase.idle);

      await app.commands.submitUtterance('Yes');
      final result = await pending;
      await settle();
      expect(result.status, ActionStatus.success);
      final emergency = app.dependencies.emergencyViewModel;
      expect(emergency.phase, EmergencyPhase.active);
      expect(emergency.event!.triggerSource, 'voice_command');
      await emergency.resolve();
    });

    test('"No" cancels: no emergency event (A3-1)', () async {
      final pending = app.send('TRIGGER_EMERGENCY');
      await settle();
      app.commands.confirmEmergency(false);
      final result = await pending;

      expect(result.status, ActionStatus.cancelled);
      expect(result.reason, ActionReason.notConfirmed);
      expect(app.dependencies.emergencyViewModel.event, isNull);
      expect(app.tts.spoken.last, 'Emergency request cancelled.');
    });
  });

  test('no answer within 20 seconds cancels the emergency request', () {
    fakeAsync((time) {
      final app = _App();
      app.start();
      time.flushMicrotasks();
      ActionResult? result;
      app.send('TRIGGER_EMERGENCY').then((r) => result = r);
      time.elapse(const Duration(seconds: 19));
      expect(result, isNull);
      time.elapse(const Duration(seconds: 1));
      expect(result!.status, ActionStatus.cancelled);
      expect(app.dependencies.emergencyViewModel.phase, EmergencyPhase.idle);
      app.dependencies.authViewModel.logout();
      time.flushMicrotasks();
    });
  });

  group('CHECK_SAFE_ZONE', () {
    test('without a Safe Zone it says so', () async {
      final result = await app.send('CHECK_SAFE_ZONE');
      expect(result.status, ActionStatus.failure);
      expect(result.message, 'You have not set up a Safe Zone yet.');
    });

    test('reads the current status', () async {
      final form = app.dependencies.createSafeZoneFormViewModel(
        elderlyUserId: app.userId,
        defaultName: 'Home',
      );
      await form.useCurrentLocation();
      await form.save();
      await settle();
      app.gps.current = readingNear(metresNorth: 30);

      final result = await app.send('CHECK_SAFE_ZONE');
      expect(result.status, ActionStatus.success);
      expect(result.message, 'You are inside Home');
      expect(app.tts.spoken.last, 'You are inside Home');
    });
  });

  group('Voice Assistance actions', () {
    test('SET_SPEECH_RATE changes the speaking speed', () async {
      final result = await app.send('SET_SPEECH_RATE', {'speechRate': 'slow'});
      expect(result.status, ActionStatus.success);
      expect(
        app.dependencies.voiceAssistanceViewModel.speechRate,
        SpeechRate.slow,
      );
      expect(app.tts.speechRate, SpeechRate.slow.engineRate);
    });

    test('an unknown speed offers the three choices', () async {
      final result = await app.send('SET_SPEECH_RATE', {'speechRate': 'turbo'});
      expect(result.status, ActionStatus.clarification);
      expect(result.options, ['Slow', 'Normal', 'Fast']);
      await app.commands.chooseOption(2);
      expect(
        app.dependencies.voiceAssistanceViewModel.speechRate,
        SpeechRate.fast,
      );
    });

    test('SCAM_WARNING is announced before the suspicious content', () async {
      final result = await app.send('SCAM_WARNING', {
        'warningText': 'Warning, this may be a scam.',
        'riskLevel': 'high',
        'suspiciousContent': 'Send me your PIN.',
      });
      await settle();
      expect(result.status, ActionStatus.success);
      expect(
        app.tts.spoken,
        containsAllInOrder([
          'Warning, this may be a scam.',
          'Send me your PIN.',
        ]),
      );
      expect(
        app.tts.spoken.last,
        'Send me your PIN.',
        reason: 'not followed by "announced"',
      );
    });

    test('REPLAY_SPEECH with nothing spoken says so', () async {
      final result = await app.send('REPLAY_SPEECH');
      expect(result.status, ActionStatus.failure);
      expect(result.reason, ActionReason.notAvailable);
    });

    test(
      'READ_MESSAGE reads the selected text; an id alone is not found',
      () async {
        final read = await app.send('READ_MESSAGE', {
          'selectedMessage': 'See you at 5.',
        });
        await settle();
        expect(read.status, ActionStatus.success);
        expect(app.tts.spoken.last, 'See you at 5.');

        final byId = await app.send('READ_MESSAGE', {'messageId': 'm-9'});
        expect(byId.reason, ActionReason.notFound);
      },
    );
  });

  group('reminders', () {
    test('READ_REMINDER "next" reads the next reminder', () async {
      final form = app.dependencies.createReminderFormViewModel(
        elderlyUserId: app.userId,
      )..title = 'Blood pressure pill';
      expect(await form.save(), isTrue);
      await settle();

      final result = await app.send('READ_REMINDER', {
        'selectedReminder': 'next',
      });
      await settle();
      expect(result.status, ActionStatus.success);
      expect(
        result.message,
        startsWith('Medication reminder: Blood pressure pill, at'),
      );
      expect(app.tts.spoken.last, result.message);
    });

    test('READ_REMINDER without reminders says there are none', () async {
      final result = await app.send('READ_REMINDER', {
        'selectedReminder': 'next',
      });
      expect(result.message, 'You have no reminders.');
    });

    test(
      'CREATE_REMINDER opens a prefilled form; nothing is saved yet',
      () async {
        final result = await app.send('CREATE_REMINDER', {
          'title': 'Take my medicine',
          'time': '20:00',
          'category': 'medication',
        });
        expect(result.status, ActionStatus.success);
        expect(app.commands.takeDestination(), CommandDestination.newReminder);
        expect(app.commands.takeDestination(), isNull, reason: 'taken once');

        final form = app.dependencies.createReminderFormViewModel(
          elderlyUserId: app.userId,
          draft: app.commands.reminderDraft,
        );
        expect(form.title, 'Take my medicine');
        expect(form.category, ReminderCategory.medication);
        expect((form.hour, form.minute), (20, 0));
        expect(app.dependencies.reminderViewModel.reminders, isEmpty);
      },
    );

    test('an appointment said without "every day" happens once', () async {
      await app.send('CREATE_REMINDER', {
        'title': 'See doctor',
        'time': '18:00',
        'category': 'appointment',
      });
      final form = app.dependencies.createReminderFormViewModel(
        elderlyUserId: app.userId,
        draft: app.commands.reminderDraft,
      );
      expect(form.recurrence, ReminderRecurrence.once);
      expect((form.hour, form.minute), (18, 0));
    });
  });

  test('typed phrases go through the AI subsystem first', () async {
    final result = await app.commands.submitUtterance('Call my daughter');
    expect(result!.status, ActionStatus.success);
    expect(app.commands.lastRequest!.actionName, 'CALL_CONTACT');

    final unknown = await app.commands.submitUtterance('What a lovely day');
    expect(unknown!.status, ActionStatus.failure);
    expect(app.tts.spoken.last, startsWith('Sorry, I did not understand.'));
  });

  test('voice emergencies are recorded like manual ones', () async {
    final pending = app.send('TRIGGER_EMERGENCY');
    await settle();
    app.commands.confirmEmergency(true);
    await pending;
    await settle();
    final event = app.dependencies.emergencyViewModel.event!;
    expect(event.eventType, SafetyEventType.manualEmergency);
    await app.dependencies.emergencyViewModel.resolve();
  });
}
