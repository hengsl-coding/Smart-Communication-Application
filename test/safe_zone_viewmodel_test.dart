import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Live Location Repository/live_location.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_form_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_problem.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  late FakeLocationExternal gps;
  late FakeLocalNotificationsExternal notifications;
  late FakeTextToSpeechExternal tts;
  late SafeZoneRepository zones;
  late SafetyEventRepository events;
  late LocationService locationService;
  late SafeZoneViewModel viewModel;

  setUp(() async {
    final db = await createTestDatabase();
    gps = FakeLocationExternal()..current = readingNear(accuracy: 8);
    notifications = FakeLocalNotificationsExternal();
    tts = FakeTextToSpeechExternal(autoComplete: true);
    zones = SafeZoneRepository(db);
    events = SafetyEventRepository(db);
    locationService = LocationService(gps);
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: events,
      settingsRepository: SettingsRepository(db),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
    )..attachUser('elder-1');
    await settle();
  });

  tearDown(() => viewModel.dispose());

  /// Creates "Home" (200 m) at the current GPS position through the form.
  Future<void> createHome() async {
    final form = SafeZoneFormViewModel(
      safeZoneRepository: zones,
      locationService: locationService,
      elderlyUserId: 'elder-1',
      defaultName: 'Home',
    );
    await form.useCurrentLocation();
    expect(await form.save(), isNotNull);
    await settle();
  }

  test('outside the watching times, leaving raises no alert', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    // Watched 08:00 to 20:00 on weekdays (1 Jan 2030 is a Tuesday).
    await viewModel.setSchedule(
      const SafeZoneSchedule(fromHour: 8, toHour: 20, days: [1, 2, 3, 4, 5]),
    );
    await settle();
    expect(viewModel.zone!.schedule!.fromHour, 8);
    // 22:00: outside the hours.
    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 22, i)));
      await settle();
    }
    expect(notifications.safetyAlerts, isEmpty);
    // Saturday morning: not a chosen day.
    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 5, 10, i)));
      await settle();
    }
    expect(notifications.safetyAlerts, isEmpty);
    // Wednesday 10:00: watched.
    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 2, 10, i)));
      await settle();
    }
    expect(notifications.safetyAlerts, hasLength(1));
    // Back to all the time.
    await viewModel.setSchedule(null);
    await settle();
    expect(viewModel.zone!.schedule, isNull);
  });

  test('a schedule can run past midnight', () {
    const night = SafeZoneSchedule(fromHour: 22, toHour: 6, days: [5]);
    // Friday 23:00 and the early hours of Saturday belong to Friday night.
    expect(night.covers(DateTime(2030, 1, 4, 23)), isTrue);
    expect(night.covers(DateTime(2030, 1, 5, 3)), isTrue);
    expect(night.covers(DateTime(2030, 1, 5, 7)), isFalse);
    expect(night.covers(DateTime(2030, 1, 5, 23)), isFalse);
    expect(
      const SafeZoneSchedule(fromHour: 0, toHour: 0).covers(DateTime(2030)),
      isTrue,
    );
  });

  test('the optional setup step is offered once', () async {
    expect(viewModel.needsSetupOffer, isTrue);
    await viewModel.markSetupOffered();
    expect(viewModel.needsSetupOffer, isFalse);
  });

  test('form requires a centre from the current location', () async {
    final form = SafeZoneFormViewModel(
      safeZoneRepository: zones,
      locationService: locationService,
      elderlyUserId: 'elder-1',
      defaultName: 'Home',
    );
    expect(await form.save(), isNull);

    gps.current = readingNear(accuracy: 400);
    await form.useCurrentLocation();
    expect(form.locationProblem, SafeZoneProblem.inaccurateLocation);
    expect(form.hasCentre, isFalse);
  });

  test(
    'permission denied keeps monitoring off and shows the problem',
    () async {
      await createHome();
      gps.access = LocationAccess.denied;

      expect(await viewModel.setMonitoringEnabled(true), isFalse);
      expect(viewModel.problem, SafeZoneProblem.permissionDenied);
      expect(viewModel.zone!.monitoringEnabled, isFalse);
      expect(gps.isMonitoring, isFalse);
    },
  );

  test('a place added where the user is keeps them safe there; it can be '
      'removed again', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    // At the daughter's home, 1 km away.
    gps.current = readingNear(metresNorth: 1000, accuracy: 8);
    expect(await viewModel.addPlaceHere(' Mei Ling ', 200), isTrue);
    await settle();
    final place = viewModel.zone!.extraPlaces.single;
    expect(place.name, 'Mei Ling');
    expect(place.radiusMetres, 200);

    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 1000, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    expect(viewModel.status, SafeZoneStatus.inside);
    expect(viewModel.insidePlaceName, 'Mei Ling');
    expect(notifications.safetyAlerts, isEmpty);

    // An unclear fix is not saved as a place.
    gps.current = readingNear(metresNorth: 3000, accuracy: 300);
    expect(await viewModel.addPlaceHere('Clinic', 200), isFalse);

    await viewModel.removePlace(place.placeId);
    await settle();
    expect(viewModel.zone!.extraPlaces, isEmpty);
    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 1000, at: DateTime(2030, 1, 1, 10, i)));
      await settle();
    }
    expect(notifications.safetyAlerts, hasLength(1));
  });

  test('after a location error, monitoring restarts on Check now and by '
      'itself a minute later', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    expect(gps.isMonitoring, isTrue);

    gps.failStream();
    await settle();
    expect(viewModel.problem, SafeZoneProblem.locationUnavailable);
    expect(viewModel.isMonitoring, isFalse);

    // "Check now" gets a reading and starts watching again.
    await viewModel.checkNow();
    await settle();
    expect(viewModel.problem, isNull);
    expect(viewModel.isMonitoring, isTrue);

    // Failing again: retried after a while without any tap (a minute in
    // the app; shortened here).
    final retry = SafeZoneViewModel.retryAfter;
    SafeZoneViewModel.retryAfter = const Duration(milliseconds: 50);
    addTearDown(() => SafeZoneViewModel.retryAfter = retry);
    gps.failStream();
    await settle();
    expect(viewModel.isMonitoring, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await settle();
    expect(viewModel.isMonitoring, isTrue);
  });

  test('a confirmed exit records one event, speaks and notifies', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    expect(gps.isMonitoring, isTrue);

    gps.emit(readingNear(metresNorth: 20));
    await settle();
    expect(viewModel.status, SafeZoneStatus.inside);

    for (var i = 0; i < 5; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }

    expect(viewModel.status, SafeZoneStatus.outsideAlerted);
    final recorded = await events.watchEvents('elder-1').first;
    expect(recorded, hasLength(1));
    expect(recorded.single.eventType, SafetyEventType.safeZoneExit);
    expect(recorded.single.hasLocation, isTrue);
    // The zone is copied in, so a caregiver's map can draw it.
    final zone = viewModel.zone!;
    expect(recorded.single.zoneLatitude, zone.centreLatitude);
    expect(recorded.single.zoneLongitude, zone.centreLongitude);
    expect(recorded.single.zoneRadiusMetres, zone.radiusMetres);
    expect(tts.spoken, [
      'Warning. You have moved outside your configured Safe Zone.',
    ]);
    expect(notifications.safetyAlerts.single.title, 'You have left Home');
    expect(
      zones.getSafeZone('elder-1')!.lastKnownState,
      SafeZoneStatus.outsideAlerted,
    );
  });

  test(
    'with the app open, the exit still gives a normal notification',
    () async {
      await createHome();
      expect(await viewModel.setMonitoringEnabled(true), isTrue);
      gps.emit(readingNear(metresNorth: 20));
      await settle();
      for (var i = 0; i < 5; i++) {
        gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
        await settle();
      }
      // Shown on screen, spoken, and as a normal notification.
      expect(notifications.safetyAlerts.single.title, 'You have left Home');
    },
  );

  test('turning monitoring off stops location readings', () async {
    await createHome();
    await viewModel.setMonitoringEnabled(true);
    expect(gps.isMonitoring, isTrue);

    await viewModel.setMonitoringEnabled(false);
    await settle();
    expect(gps.isMonitoring, isFalse);
    expect(viewModel.zone!.monitoringEnabled, isFalse);
  });

  test('Check now reports the current status', () async {
    await createHome();
    await viewModel.setMonitoringEnabled(true);
    gps.current = readingNear(metresNorth: 100);
    await viewModel.checkNow();
    expect(viewModel.status, SafeZoneStatus.inside);
    expect(viewModel.distanceMetres, closeTo(100, 2));
  });

  test('safety events with the same key are stored once', () async {
    final event = SafetyEvent(
      eventId: 'e1',
      elderlyUserId: 'elder-1',
      eventType: SafetyEventType.safeZoneExit,
      triggerSource: 'location_monitor',
      triggeredAt: DateTime(2030),
      idempotencyKey: 'z1-exit-1',
    );
    await events.recordEvent(event);
    await events.recordEvent(event);
    expect(await events.watchEvents('elder-1').first, hasLength(1));
  });

  test(
    'after an exit, the live location is shared until back inside',
    () async {
      final firestore = FakeFirebaseFirestore();
      final live = LiveLocationRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      );
      viewModel.dispose();
      viewModel = SafeZoneViewModel(
        safeZoneRepository: zones,
        safetyEventRepository: events,
        settingsRepository: SettingsRepository(await createTestDatabase()),
        locationService: locationService,
        notificationService: NotificationService(notifications),
        voiceAssistanceService: VoiceAssistanceService(tts),
        strings: () => lookupAppLocalizations(const Locale('en')),
        liveLocations: live,
      )..attachUser('elder-1');
      await settle();
      await createHome();
      expect(await viewModel.setMonitoringEnabled(true), isTrue);
      Future<Map<String, dynamic>?> shared() async =>
          (await firestore.doc('live_locations/elder-1').get()).data();

      // Inside: nothing shared.
      gps.emit(readingNear(metresNorth: 20));
      await settle();
      expect(await shared(), isNull);

      // Leaving: shared once the exit is confirmed (third outside reading).
      for (var i = 0; i < 3; i++) {
        gps.emit(
          readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, 0, i)),
        );
        await settle();
      }
      expect(viewModel.status, SafeZoneStatus.outsideAlerted);
      expect((await shared())!['isActive'], isTrue);
      final first = (await shared())!['updatedAt'];

      // Within a minute: not shared again; after a minute: the new position.
      gps.emit(
        readingNear(metresNorth: 700, at: DateTime(2030, 1, 1, 9, 0, 30)),
      );
      await settle();
      expect((await shared())!['updatedAt'], first);
      gps.emit(
        readingNear(metresNorth: 800, at: DateTime(2030, 1, 1, 9, 1, 5)),
      );
      await settle();
      final moved = LiveLocation.fromMap((await shared())!);
      expect(moved.updatedAt, DateTime(2030, 1, 1, 9, 1, 5));
      expect(moved.latitude, closeTo(3.1390 + 800 / 111320, 1e-9));

      // Back inside: sharing ends, marked inactive.
      gps.emit(readingNear(metresNorth: 10, at: DateTime(2030, 1, 1, 9, 5)));
      await settle();
      expect(LiveLocation.fromMap((await shared())!).isActive, isFalse);
    },
  );
}
