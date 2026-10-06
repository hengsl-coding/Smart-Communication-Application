import '../../service/Local Database Service/local_database.dart';
import 'safety_event_model.dart';

/// Stores safety events (Safe-Zone exits now, emergencies in Increment 4).
///
/// Remote caregiver alerts (`AlertDelivery` through Firebase Cloud
/// Messaging) need linked caregiver accounts and a Firebase project; until
/// then events are recorded on the device only.
class SafetyEventRepository {
  final LocalDatabaseService localDatabaseService;

  SafetyEventRepository(this.localDatabaseService);

  static const String _collection = 'safety_events';

  /// Stores [event] unless an event with the same idempotency key already
  /// exists, in which case the existing one is returned (no duplicates).
  Future<SafetyEvent> recordEvent(SafetyEvent event) async {
    final all = _readAll();
    for (final existing in all) {
      if (existing.idempotencyKey == event.idempotencyKey) return existing;
    }
    await localDatabaseService.setCollection(_collection, [
      for (final e in all) e.toMap(),
      event.toMap(),
    ]);
    return event;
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
