import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Alarm Service/alarm.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

final _en = lookupAppLocalizations(const Locale('en'));
final _start = DateTime(2030, 1, 1, 9);

/// Everything the EmergencyViewModel talks to, with simulated devices.
class _Harness {
  _Harness(this.db) {
    viewModel = EmergencyViewModel(
      safetyEventRepository: events,
      contactRepository: ContactRepository(db),
      settingsRepository: SettingsRepository(db),
      locationService: LocationService(gps),
      motionSensorService: MotionSensorService(sensors),
      alarmService: AlarmService(NotificationService(notifications)),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => _en,
      now: () => _start,
    );
  }

  final LocalDatabaseService db;
  late final SafetyEventRepository events = SafetyEventRepository(db);
  final gps = FakeLocationExternal()..current = readingNear();
  final sensors = FakeMotionSensorsExternal();
  final notifications = FakeLocalNotificationsExternal();
  final tts = FakeTextToSpeechExternal(autoComplete: true);
  late final EmergencyViewModel viewModel;

  /// What is stored on the device right now.
  List<SafetyEvent> storedEvents() =>
      db.getCollection('safety_events').map(SafetyEvent.fromMap).toList();
}

/// Runs [body] in fake time so the 15-second countdown can be skipped.
void _runFake(void Function(FakeAsync time, _Harness h) body) {
  fakeAsync((time) {
    late _Harness h;
    createTestDatabase().then((db) async {
      final contacts = ContactRepository(db);
      await contacts.saveContact(
        buildContact(id: 'b', name: 'Ben', phone: '+60111111111'),
      );
      await contacts.saveContact(
        buildContact(id: 'a', name: 'Aminah', isPrimary: true),
      );
      await contacts.saveContact(
        buildContact(
          id: 'c',
          name: 'Neighbour',
          phone: '+60122222222',
          isEmergency: false,
        ),
      );
      h = _Harness(db)..viewModel.attachUser('elder-1');
    });
    time.flushMicrotasks();
    body(time, h);
    h.viewModel.dispose();
  });
}

void main() {
  test('SOS records the emergency with location and primary contact first', () {
    _runFake((time, h) {
      h.viewModel.triggerManualSos();
      expect(h.viewModel.phase, EmergencyPhase.active);
      expect(h.viewModel.isProcessing, isTrue);
      time.flushMicrotasks();

      final vm = h.viewModel;
      expect(vm.isProcessing, isFalse);
      expect(vm.type, SafetyEventType.manualEmergency);
      expect(vm.emergencyContacts.map((c) => c.name), ['Aminah', 'Ben']);
      expect(vm.event!.hasLocation, isTrue);
      expect(vm.event!.triggerSource, 'manual_sos');
      expect(vm.isAlarmPlaying, isFalse, reason: 'alarm is for falls only');
      expect(
        h.storedEvents().single.eventType,
        SafetyEventType.manualEmergency,
      );
      expect(
        h.tts.spoken.last,
        '${_en.emergencyActivatedMessage} ${_en.emergencyCallPrompt('Aminah')}',
      );
    });
  });

  test('missing location never stops the emergency (C5)', () {
    _runFake((time, h) {
      h.gps.access = LocationAccess.denied;
      h.viewModel.triggerManualSos();
      time.flushMicrotasks();

      expect(h.viewModel.event, isNotNull);
      expect(h.viewModel.event!.hasLocation, isFalse);
      expect(
        h.viewModel.locationProblem,
        EmergencyLocationProblem.permissionMissing,
      );
      expect(h.gps.permissionRequests, 0, reason: 'no prompt in an emergency');
      expect(h.tts.spoken.last, contains(_en.emergencyLocationUnavailable));
    });
  });

  test('a second SOS while active does not create another event', () {
    _runFake((time, h) {
      h.viewModel.triggerManualSos();
      time.flushMicrotasks();
      h.viewModel.triggerManualSos();
      time.flushMicrotasks();
      expect(h.storedEvents(), hasLength(1));
    });
  });

  test('"I am safe now" resolves the event', () {
    _runFake((time, h) {
      h.viewModel.triggerManualSos();
      time.flushMicrotasks();
      h.viewModel.resolve();
      time.flushMicrotasks();

      expect(h.viewModel.phase, EmergencyPhase.idle);
      final event = h.storedEvents().single;
      expect(event.eventStatus, SafetyEventStatus.resolved);
      expect(event.resolvedAt, _start);
    });
  });

  test('falls are ignored while fall detection is off', () {
    _runFake((time, h) {
      expect(h.viewModel.fallDetectionEnabled, isFalse);
      expect(h.sensors.isListening, isFalse);
      h.sensors.simulateFall(_start);
      time.flushMicrotasks();
      expect(h.viewModel.phase, EmergencyPhase.idle);
    });
  });

  test('a possible fall starts the 15-second countdown', () {
    _runFake((time, h) {
      h.viewModel.setFallDetectionEnabled(true);
      expect(h.sensors.isListening, isTrue);
      h.sensors.simulateFall(_start);
      time.flushMicrotasks();

      expect(h.viewModel.phase, EmergencyPhase.confirmingFall);
      expect(h.viewModel.secondsRemaining, 15);
      expect(h.tts.spoken.last, _en.possibleFallPrompt(15));

      time.elapse(const Duration(seconds: 5));
      expect(h.viewModel.secondsRemaining, 10);
    });
  });

  test('"I am OK" cancels: no event and no alarm (A2-1)', () {
    _runFake((time, h) {
      h.viewModel.setFallDetectionEnabled(true);
      h.sensors.simulateFall(_start);
      time.flushMicrotasks();
      time.elapse(const Duration(seconds: 3));

      h.viewModel.confirmSafe();
      time.elapse(const Duration(seconds: 30));

      expect(h.viewModel.phase, EmergencyPhase.idle);
      expect(h.storedEvents(), isEmpty);
      expect(h.notifications.alarmsShown, 0);
      expect(h.tts.spoken.last, _en.emergencyCancelledMessage);
    });
  });

  test('no answer: alarm sounds and the emergency is activated (FR1.8, '
      'FR1.16)', () {
    _runFake((time, h) {
      h.viewModel.setFallDetectionEnabled(true);
      h.sensors.simulateFall(_start);
      time.flushMicrotasks();

      time.elapse(const Duration(seconds: 14));
      expect(h.viewModel.phase, EmergencyPhase.confirmingFall);
      time.elapse(const Duration(seconds: 1));

      expect(h.viewModel.phase, EmergencyPhase.active);
      expect(h.notifications.isAlarmShowing, isTrue);
      final event = h.storedEvents().single;
      expect(event.eventType, SafetyEventType.fallEmergency);
      expect(event.triggerSource, 'fall_detection');
      expect(h.tts.spoken.last, startsWith(_en.fallEmergencyActivatedMessage));

      h.viewModel.stopAlarm();
      time.flushMicrotasks();
      expect(h.notifications.isAlarmShowing, isFalse);
    });
  });

  test('"Send Help Now" activates at once without waiting', () {
    _runFake((time, h) {
      h.viewModel.setFallDetectionEnabled(true);
      h.sensors.simulateFall(_start);
      time.flushMicrotasks();

      h.viewModel.sendHelpNow();
      time.flushMicrotasks();
      expect(h.viewModel.phase, EmergencyPhase.active);
      expect(h.viewModel.event!.eventType, SafetyEventType.fallEmergency);
      expect(h.notifications.alarmsShown, 0);

      time.elapse(const Duration(seconds: 30));
      expect(h.storedEvents(), hasLength(1));
    });
  });

  test('the fall detection switch is remembered per user', () {
    _runFake((time, h) {
      h.viewModel.setFallDetectionEnabled(true);
      time.flushMicrotasks();
      h.viewModel.attachUser(null);
      expect(h.sensors.isListening, isFalse);

      h.viewModel.attachUser('elder-1');
      expect(h.viewModel.fallDetectionEnabled, isTrue);
      expect(h.sensors.isListening, isTrue);

      h.viewModel.attachUser('elder-2');
      expect(h.viewModel.fallDetectionEnabled, isFalse);
    });
  });
}
