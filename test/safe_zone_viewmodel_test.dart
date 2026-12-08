import 'dart:async';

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

/// Fails to store the first [failures] events (e.g. the phone's storage
/// is full for a moment).
class _FlakyEvents extends SafetyEventRepository {
  _FlakyEvents(super.localDatabaseService);

  int failures = 1;

  @override
  Future<SafetyEvent> recordEvent(SafetyEvent event) {
    if (failures > 0) {
      failures--;
      throw Exception('not saved');
    }
    return super.recordEvent(event);
  }
}

/// Saving an event waits for [gate].
class _SlowEvents extends SafetyEventRepository {
  _SlowEvents(super.localDatabaseService);

  final gate = Completer<void>();

  @override
  Future<SafetyEvent> recordEvent(SafetyEvent event) async {
    await gate.future;
    return super.recordEvent(event);
  }
}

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

  test('an exit whose event could not be saved still warns the user once, '
      'and is saved on the next outside fix', () async {
    final db = await createTestDatabase();
    final flaky = _FlakyEvents(db);
    viewModel.dispose();
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: flaky,
      settingsRepository: SettingsRepository(db),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 8, 59)));
    await settle();

    // Third outside fix: confirmed, but the event is not saved.
    for (var i = 0; i < 3; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    expect(await flaky.watchEvents('elder-1').first, isEmpty);
    expect(tts.spoken, hasLength(1), reason: 'warned anyway');
    expect(notifications.safetyAlerts, hasLength(1));

    // Fourth: saved now, without warning again.
    gps.emit(readingNear(metresNorth: 610, at: DateTime(2030, 1, 1, 9, 3)));
    await settle();
    final saved = await flaky.watchEvents('elder-1').first;
    expect(saved.single.eventType, SafetyEventType.safeZoneExit);
    expect(tts.spoken, hasLength(1));
    expect(notifications.safetyAlerts, hasLength(1));
    // Later fixes: nothing more.
    gps.emit(readingNear(metresNorth: 620, at: DateTime(2030, 1, 1, 9, 4)));
    await settle();
    expect(await flaky.watchEvents('elder-1').first, hasLength(1));
  });

  test('an outing does not carry over to the next account', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20));
    await settle();
    await viewModel.startOuting(OutingKind.meal);
    expect(viewModel.isOut, isTrue);

    // Someone else signs in on this phone.
    viewModel.attachUser('elder-2');
    await settle();
    expect(viewModel.isOut, isFalse);
    expect(viewModel.outing, isNull);
    final form = SafeZoneFormViewModel(
      safeZoneRepository: zones,
      locationService: locationService,
      elderlyUserId: 'elder-2',
      defaultName: 'Home',
    );
    await form.useCurrentLocation();
    expect(await form.save(), isNotNull);
    await settle();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 10)));
    await settle();
    for (var i = 1; i <= 3; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 10, i)));
      await settle();
    }
    // Their exit: warned out loud, no outing reason.
    final exit = (await events.watchEvents('elder-2').first).single;
    expect(exit.detail, isNull);
    expect(tts.spoken, isNotEmpty);
    expect(notifications.safetyAlerts, hasLength(1));
  });

  test('a late older fix changes neither the status nor the map', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 8, 59)));
    await settle();
    for (var i = 1; i <= 3; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    expect(viewModel.status, SafeZoneStatus.outsideAlerted);
    final latitude = viewModel.latitude;
    final checked = viewModel.lastCheckedAt;
    gps.emit(readingNear(metresNorth: 10, at: DateTime(2030, 1, 1, 9, 2, 30)));
    await settle();
    expect(viewModel.status, SafeZoneStatus.outsideAlerted);
    expect(viewModel.latitude, latitude);
    expect(viewModel.lastCheckedAt, checked);
    gps.emit(readingNear(metresNorth: 10, at: DateTime(2030, 1, 1, 9, 5)));
    await settle();
    expect(viewModel.status, SafeZoneStatus.inside);
  });

  test('an unsaved exit is not stored as alerted, so after a restart it is '
      'confirmed and saved again', () async {
    final db = await createTestDatabase();
    final flaky = _FlakyEvents(db);
    SafeZoneViewModel build(SafetyEventRepository repo) => SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: repo,
      settingsRepository: SettingsRepository(db),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
    )..attachUser('elder-1');
    viewModel.dispose();
    viewModel = build(flaky);
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 8, 59)));
    await settle();
    for (var i = 1; i <= 3; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    expect(await flaky.watchEvents('elder-1').first, isEmpty);
    expect(
      zones.getSafeZone('elder-1')!.lastKnownState,
      isNot(SafeZoneStatus.outsideAlerted),
    );

    // The app restarts before the next reading.
    viewModel.dispose();
    viewModel = build(flaky);
    await settle();
    for (var i = 4; i <= 6; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    expect(await flaky.watchEvents('elder-1').first, hasLength(1));
    expect(
      zones.getSafeZone('elder-1')!.lastKnownState,
      SafeZoneStatus.outsideAlerted,
    );
  });

  test('an exit still being saved when another user signs in does not warn '
      'or share for them', () async {
    final db = await createTestDatabase();
    final slow = _SlowEvents(db);
    viewModel.dispose();
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: slow,
      settingsRepository: SettingsRepository(db),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 8, 59)));
    await settle();
    for (var i = 1; i <= 3; i++) {
      gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, i)));
      await settle();
    }
    // Saving is slow; someone else signs in meanwhile.
    viewModel.attachUser('elder-2');
    slow.gate.complete();
    await settle();
    expect(tts.spoken, isEmpty);
    expect(notifications.safetyAlerts, isEmpty);
    expect(zones.getSafeZone('elder-2'), isNull);
    // A's own event is still saved.
    expect(await slow.watchEvents('elder-1').first, hasLength(1));
  });

  test(
    'when the watching time ends, an exit\'s location stops being shared',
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
      // Watched until 10:00 (1 Jan 2030 is a Tuesday).
      await viewModel.setSchedule(
        const SafeZoneSchedule(fromHour: 8, toHour: 10, days: [1, 2, 3, 4, 5]),
      );
      await settle();
      gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 9, 50)));
      await settle();
      for (var i = 1; i <= 3; i++) {
        gps.emit(
          readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, 50 + i)),
        );
        await settle();
      }
      Future<Map<String, dynamic>?> shared() async =>
          (await firestore.doc('live_locations/elder-1').get()).data();
      expect((await shared())!['isActive'], isTrue);
      // 10:01: the watching time is over.
      gps.emit(readingNear(metresNorth: 650, at: DateTime(2030, 1, 1, 10, 1)));
      await settle();
      expect((await shared())!['isActive'], isFalse);
    },
  );

  test('the share stops at the end of the watching time even without '
      'another fix; an SOS share carries on', () async {
    final firestore = FakeFirebaseFirestore();
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    var now = DateTime(2030, 1, 1, 9, 50);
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
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    await viewModel.setSchedule(
      const SafeZoneSchedule(fromHour: 8, toHour: 10, days: [1, 2, 3, 4, 5]),
    );
    await settle();
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 9, 50)));
    await settle();
    for (var i = 1; i <= 3; i++) {
      gps.emit(
        readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, 55 + i)),
      );
      await settle();
    }
    Future<Map<String, dynamic>?> shared() async =>
        (await firestore.doc('live_locations/elder-1').get()).data();
    expect((await shared())!['isActive'], isTrue);

    // 10:01, no new fix: the watching time is over.
    now = DateTime(2030, 1, 1, 10, 1);
    viewModel.checkWatchingTime();
    await settle();
    expect((await shared())!['isActive'], isFalse);

    // With an SOS sharing too, the Safe-Zone stop leaves it active.
    await live.share(
      LiveLocation(
        elderlyUserId: 'elder-1',
        latitude: 3.14,
        longitude: 101.69,
        updatedAt: now,
      ),
      reason: LiveLocationReason.emergency,
    );
    await live.stop('elder-1', now);
    expect((await shared())!['isActive'], isTrue);
  });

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
      gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 8, 59)));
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

      // A second later: not shared again; at the next GPS reading
      // (about 5 s): the new position.
      gps.emit(
        readingNear(metresNorth: 700, at: DateTime(2030, 1, 1, 9, 0, 3)),
      );
      await settle();
      expect((await shared())!['updatedAt'], first);
      gps.emit(
        readingNear(metresNorth: 800, at: DateTime(2030, 1, 1, 9, 0, 7)),
      );
      await settle();
      final moved = LiveLocation.fromMap((await shared())!);
      expect(moved.updatedAt, DateTime(2030, 1, 1, 9, 0, 7));
      expect(moved.latitude, closeTo(3.1390 + 800 / 111320, 1e-9));

      // Back inside: sharing ends, marked inactive.
      gps.emit(readingNear(metresNorth: 10, at: DateTime(2030, 1, 1, 9, 5)));
      await settle();
      expect(LiveLocation.fromMap((await shared())!).isActive, isFalse);
    },
  );

  test('"I\'m out": the family sees why and where; an exit while out is '
      'noted with the reason, quietly; back inside ends it', () async {
    final firestore = FakeFirebaseFirestore();
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    var now = DateTime(2030, 1, 1, 9);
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
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    expect(viewModel.canShareOuting, isTrue);
    Future<LiveLocation?> shared() async {
      final map = (await firestore.doc('live_locations/elder-1').get()).data();
      return map == null ? null : LiveLocation.fromMap(map);
    }

    // At home, then "Eating with friends" for 2 hours: shared at once.
    gps.emit(readingNear(metresNorth: 20, at: now));
    await settle();
    await viewModel.startOuting(OutingKind.meal);
    await settle();
    expect(viewModel.outing, OutingKind.meal);
    expect(viewModel.outingUntil, isNull, reason: 'until back home');
    var location = await shared();
    expect(location!.isActive, isTrue);
    expect(location.outing, OutingKind.meal);
    expect(location.outingUntil, isNull);

    // Leaving: expected, so no exit alert for the family and no spoken or
    // shown warning on the user's own phone.
    final spokenBefore = tts.spoken.length;
    for (var i = 0; i < 3; i++) {
      now = DateTime(2030, 1, 1, 9, 10, i);
      gps.emit(readingNear(metresNorth: 600, at: now));
      await settle();
    }
    expect(viewModel.status, SafeZoneStatus.outsideAlerted);
    expect(await events.watchEvents('elder-1').first, isEmpty);
    expect(tts.spoken.length, spokenBefore);
    expect(notifications.safetyAlerts, isEmpty);
    // Where they are now, for the family; Home is the nearest safe place.
    location = await shared();
    expect(location!.outing, OutingKind.meal);
    expect(location.latitude, closeTo(3.1390 + 600 / 111320, 1e-6));
    expect(viewModel.nearestSafePlace!.name, 'Home');
    expect(viewModel.nearestSafePlace!.metres, closeTo(600, 5));
    expect(viewModel.accuracyMetres, isNotNull);

    // Hours later, still out and still shared.
    now = DateTime(2030, 1, 1, 15);
    gps.emit(readingNear(metresNorth: 650, at: now));
    await settle();
    expect(viewModel.isOut, isTrue);
    expect((await shared())!.isActive, isTrue);

    // One GPS jump back inside (near the edge of the zone) does not end
    // it: the card still says "out", and it is still shared.
    now = DateTime(2030, 1, 1, 15, 20);
    gps.emit(readingNear(metresNorth: 185, at: now));
    await settle();
    expect(viewModel.outing, OutingKind.meal);
    expect(viewModel.showOutingCard, isTrue);
    now = DateTime(2030, 1, 1, 15, 21);
    gps.emit(readingNear(metresNorth: 600, at: now));
    await settle();
    expect(viewModel.outing, OutingKind.meal);
    expect((await shared())!.isActive, isTrue);

    // Inside near the edge for a minute: the outing ends and sharing
    // stops.
    now = DateTime(2030, 1, 1, 15, 30);
    gps.emit(readingNear(metresNorth: 185, at: now));
    await settle();
    expect(viewModel.outing, OutingKind.meal, reason: 'only just back');
    now = DateTime(2030, 1, 1, 15, 31);
    gps.emit(readingNear(metresNorth: 180, at: now));
    await settle();
    expect(viewModel.outing, isNull);
    expect((await shared())!.isActive, isFalse);
  });

  test('an exit alert sent just before "Tell my family" is closed for the '
      'family', () async {
    var now = DateTime(2030, 1, 1, 9);
    viewModel.dispose();
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: events,
      settingsRepository: SettingsRepository(await createTestDatabase()),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
      liveLocations: LiveLocationRepository(
        CloudDatabaseService(
          FirebaseExternal(
            auth: MockFirebaseAuth(),
            firestore: FakeFirebaseFirestore(),
          ),
        ),
      ),
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    for (var i = 0; i < 3; i++) {
      now = DateTime(2030, 1, 1, 9, 0, i * 5);
      gps.emit(readingNear(metresNorth: 600, at: now));
      await settle();
    }
    var exit = (await events.watchEvents('elder-1').first).single;
    expect(exit.resolvedAt, isNull);

    now = DateTime(2030, 1, 1, 9, 1);
    await viewModel.startOuting(OutingKind.shopping);
    await settle();
    exit = (await events.watchEvents('elder-1').first).single;
    expect(exit.resolvedAt, DateTime(2030, 1, 1, 9, 1));
  });

  test('back well inside the zone: the outing ends at once', () async {
    final firestore = FakeFirebaseFirestore();
    var now = DateTime(2030, 1, 1, 9);
    viewModel.dispose();
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: events,
      settingsRepository: SettingsRepository(await createTestDatabase()),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
      liveLocations: LiveLocationRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      ),
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 600, at: now));
    await settle();
    await viewModel.startOuting(OutingKind.shopping);
    await settle();

    // Home, 20 m from the centre of a 200 m zone: ended, and the family
    // no longer sees "is out".
    now = DateTime(2030, 1, 1, 9, 30);
    gps.emit(readingNear(metresNorth: 20, at: now));
    await settle();
    expect(viewModel.outing, isNull);
    expect(viewModel.showOutingCard, isFalse);
    final map = (await firestore.doc('live_locations/elder-1').get()).data();
    expect(map!['isActive'], isFalse);
  });

  test('"Tell my family" while leaving: the outing stays when GPS jumps '
      'back inside at the edge of the zone', () async {
    final firestore = FakeFirebaseFirestore();
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    var now = DateTime(2030, 1, 1, 9);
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
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);

    // Just outside: "Going out?" is offered.
    gps.emit(readingNear(metresNorth: 600, at: now));
    await settle();
    expect(viewModel.status, SafeZoneStatus.leaving);
    expect(viewModel.showOutingCard, isTrue);
    expect(viewModel.outing, isNull);

    // Buying things, 1 hour, "Tell my family".
    await viewModel.startOuting(OutingKind.shopping);
    await settle();
    expect(viewModel.outing, OutingKind.shopping);

    // The next reading lands inside, then outside again: still out, so
    // the card keeps showing "out now", not the choices again.
    now = DateTime(2030, 1, 1, 9, 0, 30);
    gps.emit(readingNear(metresNorth: 185, at: now));
    await settle();
    expect(viewModel.outing, OutingKind.shopping);
    expect(viewModel.showOutingCard, isTrue);
    now = DateTime(2030, 1, 1, 9, 1);
    gps.emit(readingNear(metresNorth: 600, at: now));
    await settle();
    expect(viewModel.outing, OutingKind.shopping);
    expect(viewModel.showOutingCard, isTrue);
  });

  test('the app closed while out: the outing comes back; one from before '
      'that ended stays ended', () async {
    final firestore = FakeFirebaseFirestore();
    LiveLocationRepository live() => LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    final database = await createTestDatabase();
    var now = DateTime(2030, 1, 1, 9);
    SafeZoneViewModel open() => SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: events,
      settingsRepository: SettingsRepository(database),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
      liveLocations: live(),
      clock: () => now,
    )..attachUser('elder-1');
    Future<bool?> sharedActive() async =>
        (await firestore.doc('live_locations/elder-1').get())
            .data()?['isActive'] as bool?;

    viewModel.dispose();
    viewModel = open();
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 600, at: now));
    await settle();
    await viewModel.startOuting(OutingKind.shopping);
    await settle();
    expect(await sharedActive(), isTrue);

    // The app is closed (e.g. updated) and opened again: still out.
    viewModel.dispose();
    now = DateTime(2030, 1, 1, 9, 20);
    viewModel = open();
    await settle();
    expect(viewModel.outing, OutingKind.shopping);
    expect(await sharedActive(), isTrue);

    // "I'm back", then closed and opened again: not out any more.
    viewModel.endOuting();
    await settle();
    viewModel.dispose();
    now = DateTime(2030, 1, 1, 10, 5);
    viewModel = open();
    await settle();
    expect(viewModel.outing, isNull);
    expect(await sharedActive(), isFalse);
  });

  test('an outing from an older version of the app (not saved on the '
      'phone) is no longer shown to the family', () async {
    final firestore = FakeFirebaseFirestore();
    await firestore.doc('live_locations/elder-1').set({
      'elderlyUserId': 'elder-1',
      'latitude': 3.2,
      'longitude': 101.7,
      'accuracyMetres': 10.0,
      'updatedAt': DateTime(2030, 1, 1, 8).toIso8601String(),
      'isActive': true,
      'outing': 'shopping',
      'outingUntil': DateTime(2030, 1, 1, 21).toIso8601String(),
    });
    viewModel.dispose();
    viewModel = SafeZoneViewModel(
      safeZoneRepository: zones,
      safetyEventRepository: events,
      settingsRepository: SettingsRepository(await createTestDatabase()),
      locationService: locationService,
      notificationService: NotificationService(notifications),
      voiceAssistanceService: VoiceAssistanceService(tts),
      strings: () => lookupAppLocalizations(const Locale('en')),
      liveLocations: LiveLocationRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      ),
      clock: () => DateTime(2030, 1, 1, 9),
    )..attachUser('elder-1');
    await settle();
    expect(viewModel.outing, isNull);
    final map = (await firestore.doc('live_locations/elder-1').get()).data();
    expect(map!['isActive'], isFalse);
  });

  test('an outing has no time limit; it ends with "I\'m back"', () async {
    final firestore = FakeFirebaseFirestore();
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    var now = DateTime(2030, 1, 1, 9);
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
      clock: () => now,
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    gps.emit(readingNear(metresNorth: 20, at: now));
    await settle();

    // No time limit: still out many hours later.
    await viewModel.startOuting(OutingKind.shopping);
    expect(viewModel.isOut, isTrue);
    now = DateTime(2030, 1, 1, 20);
    expect(viewModel.isOut, isTrue);
    expect(viewModel.outingUntil, isNull);
    viewModel.endOuting();
    expect(viewModel.outing, isNull);

    await viewModel.startOuting(OutingKind.clinic);
    expect(viewModel.outing, OutingKind.clinic);
    viewModel.endOuting();
    await settle();
    expect(viewModel.outing, isNull);
    final map = (await firestore.doc('live_locations/elder-1').get()).data();
    expect(map!['isActive'], isFalse);
  });

  test(
    'a safe place can be added by its address, without going there',
    () async {
      await createHome();
      expect(
        await viewModel.addPlaceAt('Klinik Setapak', 3.2010, 101.7150, 200),
        isTrue,
      );
      await settle();
      final place = viewModel.zone!.extraPlaces.single;
      expect(place.name, 'Klinik Setapak');
      expect(place.latitude, 3.2010);
      expect(place.longitude, 101.7150);
      expect(place.radiusMetres, 200);
      expect(
        await viewModel.addPlaceAt('  ', 3.2, 101.7, 200),
        isFalse,
        reason: 'a name is needed',
      );
    },
  );

  test('"Going out?" shows only once the user has left the zone', () async {
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(
          auth: MockFirebaseAuth(),
          firestore: FakeFirebaseFirestore(),
        ),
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
      clock: () => DateTime(2030, 1, 1, 9, 30),
    )..attachUser('elder-1');
    await settle();
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);

    // At home: not shown.
    gps.emit(readingNear(metresNorth: 20, at: DateTime(2030, 1, 1, 9)));
    await settle();
    expect(viewModel.showOutingCard, isFalse);

    // Walking away: shown, before the family is even alerted.
    gps.emit(readingNear(metresNorth: 600, at: DateTime(2030, 1, 1, 9, 1)));
    await settle();
    expect(viewModel.status, SafeZoneStatus.leaving);
    expect(viewModel.showOutingCard, isTrue);

    // Back home: gone again.
    gps.emit(readingNear(metresNorth: 10, at: DateTime(2030, 1, 1, 9, 2)));
    await settle();
    expect(viewModel.showOutingCard, isFalse);
  });

  test('the map shows only the nearest safe place', () async {
    await createHome();
    expect(await viewModel.setMonitoringEnabled(true), isTrue);
    // A clinic 1 km north (150 m).
    final clinic = readingNear(metresNorth: 1000);
    expect(
      await viewModel.addPlaceAt(
        'Clinic',
        clinic.latitude,
        clinic.longitude,
        150,
      ),
      isTrue,
    );
    await settle();

    // Near home: Home, with its own size.
    gps.emit(readingNear(metresNorth: 100, at: DateTime(2030, 1, 1, 9)));
    await settle();
    var nearest = viewModel.nearestSafePlace!;
    expect(nearest.name, 'Home');
    expect(nearest.isZone, isTrue);
    expect(nearest.radiusMetres, 200);

    // At the clinic: only the clinic.
    gps.emit(readingNear(metresNorth: 1020, at: DateTime(2030, 1, 1, 9, 5)));
    await settle();
    nearest = viewModel.nearestSafePlace!;
    expect(nearest.name, 'Clinic');
    expect(nearest.isZone, isFalse);
    expect(nearest.radiusMetres, 150);
    expect(nearest.latitude, clinic.latitude);
    expect(nearest.metres, closeTo(20, 3));
  });
}
