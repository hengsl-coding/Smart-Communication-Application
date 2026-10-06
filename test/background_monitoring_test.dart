import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Alarm Service/alarm.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  test('the foreground service follows the monitoring switches', () async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    final service = FakeForegroundServiceExternal();
    final gps = FakeLocationExternal()..current = readingNear(accuracy: 8);
    final app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: gps,
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: service,
    );
    await app.authViewModel.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    await settle();
    expect(service.running, isFalse, reason: 'nothing switched on');

    await app.emergencyViewModel.setFallDetectionEnabled(true);
    await settle();
    expect(service.running, isTrue);
    expect(service.usesLocation, isFalse);
    expect(
      service.text,
      'Fall detection keeps working while you use other apps.',
    );

    final uid = app.authViewModel.currentUser!.userId;
    final form = app.createSafeZoneFormViewModel(
      elderlyUserId: uid,
      defaultName: 'Home',
    );
    await form.useCurrentLocation();
    await form.save();
    await settle();
    expect(await app.safeZoneViewModel.setMonitoringEnabled(true), isTrue);
    await settle();
    expect(service.usesLocation, isTrue, reason: 'location type added');
    expect(service.text, contains('Fall detection and the Safe Zone'));

    await app.emergencyViewModel.setFallDetectionEnabled(false);
    await app.safeZoneViewModel.setMonitoringEnabled(false);
    await settle();
    expect(service.running, isFalse);

    await app.emergencyViewModel.setFallDetectionEnabled(true);
    await settle();
    expect(service.running, isTrue);
    await app.authViewModel.logout();
    await settle();
    expect(service.running, isFalse, reason: 'stops on sign-out');
  });

  test(
    'a possible fall while the app is in the background is notified',
    () async {
      final db = await createTestDatabase();
      final notifications = FakeLocalNotificationsExternal();
      final sensors = FakeMotionSensorsExternal();
      var inForeground = false;
      final emergency = EmergencyViewModel(
        safetyEventRepository: SafetyEventRepository(db),
        contactRepository: ContactRepository(db),
        settingsRepository: SettingsRepository(db),
        locationService: LocationService(FakeLocationExternal()),
        motionSensorService: MotionSensorService(sensors),
        alarmService: AlarmService(NotificationService(notifications)),
        voiceAssistanceService: VoiceAssistanceService(
          FakeTextToSpeechExternal(autoComplete: true),
        ),
        strings: () => lookupAppLocalizations(const Locale('en')),
        notificationService: NotificationService(notifications),
        isAppInForeground: () => inForeground,
      )..attachUser('elder-1');
      await emergency.setFallDetectionEnabled(true);

      sensors.simulateFall(DateTime(2030, 1, 1, 9));
      await settle();
      expect(emergency.phase, EmergencyPhase.confirmingFall);
      final alert = notifications.safetyAlerts.single;
      expect(alert.id, NotificationService.possibleFallAlertId);
      expect(alert.title, 'Possible fall detected');

      emergency.confirmSafe();
      await settle();
      expect(
        notifications.cancelled,
        contains(NotificationService.possibleFallAlertId),
      );

      // On screen, the countdown view is enough: no extra notification.
      inForeground = true;
      sensors.simulateFall(DateTime(2030, 1, 1, 10));
      await settle();
      expect(notifications.safetyAlerts, hasLength(1));
      emergency.confirmSafe();
      emergency.dispose();
    },
  );
}
