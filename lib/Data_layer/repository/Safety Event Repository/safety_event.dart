import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../service/Local Database Service/local_database.dart';
import '../Alert Delivery Repository/alert_delivery.dart';
import '../Alert Delivery Repository/alert_delivery_model.dart';
import 'safety_event_model.dart';

/// Stores safety events: manual and possible-fall emergencies, confirmed
/// Safe-Zone exits, missed medication and missed daily check-ins.
///
/// Events are always recorded on the device first, so an emergency never
/// waits for the network (constraint C5). With Firebase configured
/// ([alertDeliveryRepository] is set) each event is then published and
/// alert deliveries are created for linked caregivers in the background.
class SafetyEventRepository {
  final LocalDatabaseService localDatabaseService;
  final AlertDeliveryRepository? alertDeliveryRepository;

  /// Name shown to caregivers for the signed-in elderly user.
  final String Function() elderlyName;

  SafetyEventRepository(
    this.localDatabaseService, {
    this.alertDeliveryRepository,
    String Function()? elderlyName,
  }) : elderlyName = elderlyName ?? (() => '');

  /// Whether alerts can reach linked caregiver accounts.
  bool get hasCloudAlerts => alertDeliveryRepository != null;

  static const String _collection = 'safety_events';

  /// The end of the queue of read-modify-write changes to the stored
  /// events, per phone database. Each change waits for the one before, so
  /// two at once (e.g. resolving an SOS while a missed-medicine alert is
  /// recorded) never undo each other, also across repositories sharing
  /// the database.
  static final Expando<Future<void>> _queues = Expando('safety events');

  Future<T> _serially<T>(Future<T> Function() change) {
    final done = Completer<T>();
    final previous = _queues[localDatabaseService] ?? Future<void>.value();
    _queues[localDatabaseService] = previous.then((_) async {
      try {
        done.complete(await change());
      } catch (e, s) {
        done.completeError(e, s);
      }
    });
    return done.future;
  }

  /// Stores [event] unless an event with the same idempotency key already
  /// exists, in which case the existing one is returned (no duplicates).
  Future<SafetyEvent> recordEvent(SafetyEvent event) async {
    final stored = await _serially(() async {
      final all = _readAll();
      for (final existing in all) {
        if (existing.idempotencyKey == event.idempotencyKey) return existing;
      }
      await localDatabaseService.setCollection(_collection, [
        for (final e in all) e.toMap(),
        event.toMap(),
      ]);
      return null;
    });
    if (stored != null) return stored;
    final alerts = alertDeliveryRepository;
    if (alerts != null) {
      unawaited(
        alerts.publish(event, elderlyName: elderlyName()).catchError((
          Object e,
        ) {
          debugPrint('Safety alert not published yet: $e');
          return <AlertDelivery>[];
        }),
      );
    }
    return event;
  }

  /// Publishes recent events again, e.g. ones recorded while offline
  /// (UC-01 E1.5). Publishing is idempotent, so nothing is duplicated and
  /// caregivers already alerted are not alerted again (E1.6).
  Future<void> republishRecent(
    String elderlyUserId, {
    Duration within = const Duration(days: 1),
  }) async {
    final alerts = alertDeliveryRepository;
    if (alerts == null) return;
    final since = DateTime.now().subtract(within);
    for (final event in _eventsFor(elderlyUserId)) {
      if (event.triggeredAt.isBefore(since)) continue;
      try {
        await alerts.publish(event, elderlyName: elderlyName());
      } catch (e) {
        debugPrint('Safety alert retry failed: $e');
        return;
      }
    }
  }

  /// Nobody acknowledged [event] in time: backup caregivers are alerted
  /// too (those already alerted are not alerted again). `false` when it
  /// could not be done now (try again).
  Future<bool> alertBackups(SafetyEvent event) async {
    final alerts = alertDeliveryRepository;
    if (alerts == null) return true;
    try {
      await alerts.publish(
        event,
        elderlyName: elderlyName(),
        includeBackups: true,
      );
      return true;
    } catch (e) {
      debugPrint('Backup caregivers not alerted yet: $e');
      return false;
    }
  }

  /// [elderlyUserId]'s events of [type] not yet resolved.
  List<SafetyEvent> openEvents(String elderlyUserId, SafetyEventType type) => [
    for (final e in _eventsFor(elderlyUserId))
      if (e.eventType == type && e.eventStatus == SafetyEventStatus.recorded) e,
  ];

  /// The event recorded with [idempotencyKey], if any.
  SafetyEvent? eventWithKey(String idempotencyKey) =>
      _readAll().where((e) => e.idempotencyKey == idempotencyKey).firstOrNull;

  /// Delivery states of an event's caregiver alerts (empty without
  /// Firebase).
  Stream<List<AlertDelivery>> watchDeliveries(String eventId) =>
      alertDeliveryRepository?.watchForEvent(eventId) ?? Stream.value(const []);

  /// Marks the event as resolved (e.g. the elderly user is safe again).
  Future<SafetyEvent?> resolveEvent(String eventId, DateTime at) async {
    final resolved = await _serially(() async {
      final all = _readAll();
      final index = all.indexWhere((e) => e.eventId == eventId);
      if (index < 0) return null;
      final resolved = all[index].copyWith(
        eventStatus: SafetyEventStatus.resolved,
        resolvedAt: at,
      );
      all[index] = resolved;
      await localDatabaseService.setCollection(_collection, [
        for (final e in all) e.toMap(),
      ]);
      return resolved;
    });
    if (resolved == null) return null;
    unawaited(
      alertDeliveryRepository?.publishResolved(resolved).catchError((Object e) {
        debugPrint('Resolution not published yet: $e');
      }),
    );
    return resolved;
  }

  /// Most recent first.
  Stream<List<SafetyEvent>> watchEvents(String elderlyUserId) async* {
    yield _eventsFor(elderlyUserId);
    yield* localDatabaseService
        .collectionChanges(_collection)
        .map((_) => _eventsFor(elderlyUserId));
  }

  List<SafetyEvent> _eventsFor(String elderlyUserId) =>
      _readAll().where((e) => e.elderlyUserId == elderlyUserId).toList()
        ..sort((a, b) => b.triggeredAt.compareTo(a.triggeredAt));

  List<SafetyEvent> _readAll() => localDatabaseService
      .getCollection(_collection)
      .map(SafetyEvent.fromMap)
      .toList();
}
