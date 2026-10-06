import '../../service/Local Database Service/local_database.dart';
import 'safe_zone_model.dart';

/// The elderly user's Safe Zone (UC-02). The prototype restricts monitoring
/// to one active Safe Zone per user (Chapter 4, Table 4.2.2.1).
class SafeZoneRepository {
  final LocalDatabaseService localDatabaseService;

  SafeZoneRepository(this.localDatabaseService);

  static const String _collection = 'safe_zones';

  SafeZone? getSafeZone(String elderlyUserId) {
    for (final map in localDatabaseService.getCollection(_collection)) {
      final zone = SafeZone.fromMap(map);
      if (zone.elderlyUserId == elderlyUserId && zone.isActive) return zone;
    }
    return null;
  }

  Stream<SafeZone?> watchSafeZone(String elderlyUserId) async* {
    yield getSafeZone(elderlyUserId);
    yield* localDatabaseService
        .collectionChanges(_collection)
        .map((_) => getSafeZone(elderlyUserId));
  }

  /// Creates or replaces the user's Safe Zone.
  Future<SafeZone> saveSafeZone(SafeZone zone) async {
    await localDatabaseService.setCollection(_collection, [
      for (final map in localDatabaseService.getCollection(_collection))
        if (map['elderlyUserId'] != zone.elderlyUserId) map,
      zone.toMap(),
    ]);
    return zone;
  }

  /// Records the latest monitoring state (no location history is kept).
  Future<void> updateMonitoringState(
    SafeZone zone,
    SafeZoneStatus state,
    DateTime checkedAt,
  ) => saveSafeZone(
    zone.copyWith(lastKnownState: state, lastCheckedAt: checkedAt),
  );
}
