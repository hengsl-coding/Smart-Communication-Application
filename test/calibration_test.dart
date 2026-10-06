import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Emergency Repository/calibration_trial.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Alarm Service/alarm.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/calibration_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  CalibrationTrial trial(TrialActivity activity, bool detected, TrialSet set) =>
      CalibrationTrial(
        trialId: '${activity.name}-$detected-${set.name}',
        set: set,
        activity: activity,
        placement: PhonePlacement.trouserPocket,
        peakAcceleration: 30,
        peakRotation: 4,
        detected: detected,
        recordedAt: DateTime(2030),
      );

  test('summary: detection rate on falls, false-alarm rate on the rest', () {
    final summary = TrialSummary([
      for (var i = 0; i < 18; i++)
        trial(TrialActivity.simulatedFallForward, true, TrialSet.validation),
      for (var i = 0; i < 2; i++)
        trial(TrialActivity.simulatedFallBackward, false, TrialSet.validation),
      for (var i = 0; i < 37; i++)
        trial(TrialActivity.walking, false, TrialSet.validation),
      for (var i = 0; i < 3; i++)
        trial(TrialActivity.sittingDown, true, TrialSet.validation),
    ]);
    expect(summary.detectionRate, 0.9);
    expect(summary.meetsDetectionTarget, isTrue);
    expect(summary.falseAlarmRate, closeTo(0.075, 0.0001));
    expect(summary.meetsFalseAlarmLimit, isTrue);
    expect(summary.hasEnoughTrials, isTrue);
    expect(TrialSummary([]).detectionRate, isNull);
  });

  test('a fall during a trial is recorded, never turned into an emergency', () {
    fakeAsync((time) {
      late CalibrationViewModel calibration;
      late EmergencyViewModel emergency;
      late CalibrationTrialRepository trials;
      final sensors = FakeMotionSensorsExternal();
      createTestDatabase().then((db) {
        trials = CalibrationTrialRepository(db);
        emergency = EmergencyViewModel(
          safetyEventRepository: SafetyEventRepository(db),
          contactRepository: ContactRepository(db),
          settingsRepository: SettingsRepository(db),
          locationService: LocationService(FakeLocationExternal()),
          motionSensorService: MotionSensorService(sensors),
          alarmService: AlarmService(
            NotificationService(FakeLocalNotificationsExternal()),
          ),
          voiceAssistanceService: VoiceAssistanceService(
            FakeTextToSpeechExternal(autoComplete: true),
          ),
          strings: () => lookupAppLocalizations(const Locale('en')),
        )..attachUser('tester');
        calibration = CalibrationViewModel(
          repository: trials,
          emergency: emergency,
        );
      });
      time.flushMicrotasks();

      expect(calibration.canRecord, isFalse, reason: 'fall detection off');
      emergency.setFallDetectionEnabled(true);
      time.flushMicrotasks();

      calibration.select(
        set: TrialSet.calibration,
        activity: TrialActivity.simulatedFallSideways,
        placement: PhonePlacement.waistBag,
      );
      expect(calibration.record(), isTrue);
      sensors.simulateFall(DateTime(2030, 1, 1, 9));
      time.flushMicrotasks();
      expect(emergency.phase, EmergencyPhase.idle, reason: 'no countdown');

      time.elapse(
        const Duration(seconds: CalibrationViewModel.recordingSeconds),
      );
      final fall = calibration.lastTrial!;
      expect(fall.detected, isTrue);
      expect(fall.isCorrect, isTrue);
      expect(fall.peakAcceleration, greaterThan(30));
      expect(fall.peakRotation, greaterThan(4));

      calibration.select(activity: TrialActivity.walking);
      calibration.record();
      for (var ms = 0; ms < 3000; ms += 200) {
        sensors.accelerometerReadings.add(
          MotionSample(
            0,
            ms % 400 == 0 ? 14 : 6,
            0,
            DateTime(2030, 1, 1, 10).add(Duration(milliseconds: ms)),
          ),
        );
      }
      time.elapse(
        const Duration(seconds: CalibrationViewModel.recordingSeconds),
      );
      expect(calibration.lastTrial!.detected, isFalse);
      expect(calibration.trials, hasLength(2));

      // Outside a trial, a fall still starts the real countdown.
      sensors.simulateFall(DateTime(2030, 1, 1, 11));
      time.flushMicrotasks();
      expect(emergency.phase, EmergencyPhase.confirmingFall);
      emergency.confirmSafe();

      final csv = calibration.toCsv().split('\n');
      expect(csv.first, startsWith('trial,set,activity,placement,expected'));
      expect(
        csv[1],
        startsWith(
          '1,calibration,simulatedFallSideways,waistBag,fall,fall,yes,',
        ),
      );
      expect(
        csv[2],
        startsWith('2,calibration,walking,waistBag,no_fall,no_fall,yes,'),
      );

      calibration.dispose();
      emergency.dispose();
    });
  });
}
