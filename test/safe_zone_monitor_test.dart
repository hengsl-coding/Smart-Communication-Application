import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_monitor.dart';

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
    monitor.evaluate(readingNear(metresNorth: 400));
    monitor.evaluate(readingNear(metresNorth: 400));
    monitor.evaluate(readingNear(metresNorth: 50));
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isFalse,
    );
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isFalse,
    );
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isTrue,
    );
  });

  test('inaccurate readings are ignored (constraint C7)', () {
    final monitor = SafeZoneMonitor(buildZone());
    monitor.evaluate(readingNear(metresNorth: 400));
    monitor.evaluate(readingNear(metresNorth: 400));
    final rough = monitor.evaluate(
      readingNear(metresNorth: 400, accuracy: 500),
    );
    expect(rough.isValid, isFalse);
    expect(rough.exitConfirmed, isFalse);
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isTrue,
    );
  });

  test('after returning inside, a new exit can be alerted again', () {
    final monitor = SafeZoneMonitor(
      buildZone(lastKnownState: SafeZoneStatus.outsideAlerted),
    );
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isFalse,
    );
    expect(
      monitor.evaluate(readingNear(metresNorth: 10)).status,
      SafeZoneStatus.inside,
    );
    for (var i = 0; i < 2; i++) {
      monitor.evaluate(readingNear(metresNorth: 400));
    }
    expect(
      monitor.evaluate(readingNear(metresNorth: 400)).exitConfirmed,
      isTrue,
    );
  });
}
