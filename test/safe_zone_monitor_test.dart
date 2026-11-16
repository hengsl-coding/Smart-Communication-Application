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
    final first = monitor.evaluate(
      readingNear(metresNorth: 400, at: DateTime(2030, 1, 1, 9, 0)),
    );
    final second = monitor.evaluate(readingNear(metresNorth: 420));
    expect(first.status, SafeZoneStatus.leaving);
    expect(second.exitConfirmed, isFalse);

    final third = monitor.evaluate(readingNear(metresNorth: 450));
    expect(third.exitConfirmed, isTrue);
    expect(third.status, SafeZoneStatus.outsideAlerted);
    expect(third.exitStartedAt, DateTime(2030, 1, 1, 9, 0));

    // Staying outside does not alert again (constraint C6).
    expect(
      monitor.evaluate(readingNear(metresNorth: 500)).exitConfirmed,
      isFalse,
    );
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
}
