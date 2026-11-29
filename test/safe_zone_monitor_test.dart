import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_monitor.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';

import 'fakes.dart';

SafeZone buildZone({
  int radius = 200,
  SafeZoneStatus lastKnownState = SafeZoneStatus.unknown,
}) => SafeZone(
  safeZoneId: 'z1',
  elderlyUserId: 'elder-1',
  name: 'Home',
  centreLatitude: 3.1390,
  centreLongitude: 101.6869,
  radiusMetres: radius,
  monitoringEnabled: true,
  lastKnownState: lastKnownState,
  createdAt: DateTime(2030),
  updatedAt: DateTime(2030),
);

void main() {
  // A new fix every 15 s, as the phone delivers them.
  var clock = DateTime(2030, 1, 1, 9);
  setUp(() => clock = DateTime(2030, 1, 1, 9));
  LocationReading next(double metresNorth, {double accuracy = 10}) {
    clock = clock.add(const Duration(seconds: 15));
    return readingNear(metresNorth: metresNorth, accuracy: accuracy, at: clock);
  }

  test('distance is accurate to within a few metres', () {
    final reading = readingNear(metresNorth: 500);
    final d = SafeZoneMonitor.distanceMetres(
      reading.latitude,
      reading.longitude,
      3.1390,
      101.6869,
    );
    expect(d, closeTo(500, 2));
  });

  test('inside when D <= R', () {
    final monitor = SafeZoneMonitor(buildZone());
    final check = monitor.evaluate(readingNear(metresNorth: 150));
    expect(check.status, SafeZoneStatus.inside);
    expect(check.distanceMetres, closeTo(150, 2));
  });

  test('three consecutive valid outside readings confirm one exit', () {
    final monitor = SafeZoneMonitor(buildZone());
    final first = monitor.evaluate(next(400));
    final second = monitor.evaluate(next(420));
    expect(first.status, SafeZoneStatus.leaving);
    expect(second.exitConfirmed, isFalse);

    final third = monitor.evaluate(next(450));
    expect(third.exitConfirmed, isTrue);
    expect(third.status, SafeZoneStatus.outsideAlerted);
    expect(third.exitStartedAt, DateTime(2030, 1, 1, 9, 0, 15));
    monitor.exitRecorded();

    // Staying outside does not alert again (constraint C6).
    expect(monitor.evaluate(next(500)).exitConfirmed, isFalse);
  });

  test('a late older "inside" fix does not say the user came back', () {
    final monitor = SafeZoneMonitor(buildZone());
    for (var i = 0; i < 3; i++) {
      monitor.evaluate(next(400));
    }
    monitor.exitRecorded();
    expect(monitor.status, SafeZoneStatus.outsideAlerted);
    // 10:04 inside, arriving after the 10:05 outside fix.
    final late = readingNear(
      metresNorth: 10,
      at: clock.subtract(const Duration(minutes: 1)),
    );
    final check = monitor.evaluate(late);
    expect(check.isStale, isTrue);
    expect(monitor.status, SafeZoneStatus.outsideAlerted);
    // A genuinely newer inside fix ends the exit.
    expect(monitor.evaluate(next(10)).status, SafeZoneStatus.inside);
  });

  test('a delayed older fix does not count as a new one', () {
    final monitor = SafeZoneMonitor(buildZone());
    final a = next(400);
    final b = next(420);
    expect(monitor.evaluate(a).exitConfirmed, isFalse);
    expect(monitor.evaluate(b).exitConfirmed, isFalse);
    // A arrives again late: two real fixes are not three.
    expect(monitor.evaluate(a).exitConfirmed, isFalse);
    expect(monitor.evaluate(a).status, SafeZoneStatus.leaving);
    // A genuinely newer fix confirms it.
    expect(monitor.evaluate(next(440)).exitConfirmed, isTrue);
  });

  test('an exit whose alert was not saved is confirmed again on the next '
      'outside fix, with the same start; once saved, no more', () {
    final monitor = SafeZoneMonitor(buildZone());
    monitor.evaluate(next(400));
    monitor.evaluate(next(400));
    final third = monitor.evaluate(next(400));
    expect(third.exitConfirmed, isTrue);
    // Saving failed: the fourth fix tries again.
    final fourth = monitor.evaluate(next(410));
    expect(fourth.exitConfirmed, isTrue);
    expect(fourth.exitStartedAt, third.exitStartedAt);
    monitor.exitRecorded();
    expect(monitor.evaluate(next(420)).exitConfirmed, isFalse);
  });

  test('a GPS jump back inside resets the count', () {
    final monitor = SafeZoneMonitor(buildZone());
    monitor.evaluate(next(400));
    monitor.evaluate(next(400));
    monitor.evaluate(next(50));
    expect(monitor.evaluate(next(400)).exitConfirmed, isFalse);
    expect(monitor.evaluate(next(400)).exitConfirmed, isFalse);
    expect(monitor.evaluate(next(400)).exitConfirmed, isTrue);
  });

  test('inaccurate readings are ignored (constraint C7)', () {
    final monitor = SafeZoneMonitor(buildZone());
    monitor.evaluate(next(400));
    monitor.evaluate(next(400));
    final rough = monitor.evaluate(next(400, accuracy: 500));
    expect(rough.isValid, isFalse);
    expect(rough.exitConfirmed, isFalse);
    expect(monitor.evaluate(next(400)).exitConfirmed, isTrue);
  });

  test('after returning inside, a new exit can be alerted again', () {
    final monitor = SafeZoneMonitor(
      buildZone(lastKnownState: SafeZoneStatus.outsideAlerted),
    );
    expect(monitor.evaluate(next(400)).exitConfirmed, isFalse);
    expect(monitor.evaluate(next(10)).status, SafeZoneStatus.inside);
    for (var i = 0; i < 2; i++) {
      monitor.evaluate(next(400));
    }
    expect(monitor.evaluate(next(400)).exitConfirmed, isTrue);
  });

  test('standing still indoors: a drifting fix within its accuracy is not '
      'an exit', () {
    final monitor = SafeZoneMonitor(buildZone());
    expect(monitor.evaluate(next(150)).status, SafeZoneStatus.inside);
    // 244 m from the centre of a 200 m zone, but only accurate to 60 m:
    // could still be inside, so it neither counts nor resets.
    for (var i = 0; i < 6; i++) {
      final check = monitor.evaluate(next(244, accuracy: 60));
      expect(check.isValid, isTrue);
      expect(check.exitConfirmed, isFalse);
      expect(check.status, SafeZoneStatus.inside);
    }
  });

  test('the same fix delivered again counts once', () {
    final monitor = SafeZoneMonitor(buildZone());
    final stale = next(400);
    for (var i = 0; i < 5; i++) {
      expect(monitor.evaluate(stale).exitConfirmed, isFalse);
    }
    expect(monitor.evaluate(next(400)).exitConfirmed, isFalse);
    expect(monitor.evaluate(next(400)).exitConfirmed, isTrue);
  });

  test('other safe places count as inside; an exit needs leaving them all', () {
    // Home (200 m), and the clinic 1 km north (150 m).
    final clinicReading = readingNear(metresNorth: 1000);
    final zone = buildZone().copyWith(
      extraPlaces: [
        SafePlace(
          placeId: 'p1',
          name: 'Clinic',
          latitude: clinicReading.latitude,
          longitude: clinicReading.longitude,
          radiusMetres: 150,
        ),
      ],
    );
    final monitor = SafeZoneMonitor(zone);

    // On the way: leaving, then safe again at the clinic.
    expect(monitor.evaluate(next(500)).status, SafeZoneStatus.leaving);
    expect(monitor.evaluate(next(700)).status, SafeZoneStatus.leaving);
    final atClinic = monitor.evaluate(next(1050));
    expect(atClinic.status, SafeZoneStatus.inside);
    expect(atClinic.placeName, 'Clinic');
    expect(atClinic.exitConfirmed, isFalse);

    // A drifting fix that could still be in the clinic does not count,
    // and it still says the clinic, never "inside Home" 1.2 km away.
    for (var i = 0; i < 4; i++) {
      final drifting = monitor.evaluate(next(1200, accuracy: 60));
      expect(drifting.exitConfirmed, isFalse);
      expect(drifting.status, SafeZoneStatus.inside);
      expect(drifting.placeName, 'Clinic');
    }

    // Leaving the clinic too: three clear readings alert.
    monitor.evaluate(next(1400));
    monitor.evaluate(next(1450));
    expect(monitor.evaluate(next(1500)).exitConfirmed, isTrue);

    // Back home: inside, not at a place.
    final home = monitor.evaluate(next(20));
    expect(home.status, SafeZoneStatus.inside);
    expect(home.placeName, isNull);
  });

  test('other safe places are stored with the zone', () {
    final zone = buildZone().copyWith(
      extraPlaces: const [
        SafePlace(
          placeId: 'p1',
          name: 'Mei Ling',
          latitude: 3.2,
          longitude: 101.7,
          radiusMetres: 100,
        ),
      ],
    );
    final back = SafeZone.fromMap(zone.toMap());
    expect(back.extraPlaces.single.name, 'Mei Ling');
    expect(back.hasSameAreaAs(zone), isTrue);
    expect(back.hasSameAreaAs(buildZone()), isFalse);
    // Older zones without places still load.
    final old = buildZone().toMap()..remove('extraPlaces');
    expect(SafeZone.fromMap(old).extraPlaces, isEmpty);
  });
}
