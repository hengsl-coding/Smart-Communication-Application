import '../../service/Cloud Database Service/cloud_database.dart';

/// Where an elderly user is now, shared only while they are outside their
/// Safe Zone after an exit alert (the `live_locations/{elderlyUserId}`
/// document). [isActive] turns false when they are back inside or stop
/// monitoring, so caregivers see the sharing has ended.
class LiveLocation {
  const LiveLocation({
    required this.elderlyUserId,
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    this.accuracyMetres,
    this.isActive = true,
  });

  factory LiveLocation.fromMap(Map<String, dynamic> map) => LiveLocation(
    elderlyUserId: map['elderlyUserId'] as String,
    latitude: (map['latitude'] as num).toDouble(),
    longitude: (map['longitude'] as num).toDouble(),
    accuracyMetres: (map['accuracyMetres'] as num?)?.toDouble(),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    isActive: map['isActive'] as bool? ?? false,
  );

  final String elderlyUserId;
  final double latitude;
  final double longitude;
  final double? accuracyMetres;
  final DateTime updatedAt;
  final bool isActive;

  Map<String, dynamic> toMap() => {
    'elderlyUserId': elderlyUserId,
    'latitude': latitude,
    'longitude': longitude,
    'accuracyMetres': accuracyMetres,
    'updatedAt': updatedAt.toIso8601String(),
    'isActive': isActive,
  };
}

/// Live location while outside the Safe Zone. The elderly user's phone
/// writes it; an accepted caregiver who receives their Safe-Zone alerts can
/// read it (security rules).
class LiveLocationRepository {
  LiveLocationRepository(this.cloudDatabaseService);

  final CloudDatabaseService cloudDatabaseService;

  static const String collection = 'live_locations';

  static String _path(String elderlyUserId) => '$collection/$elderlyUserId';

  Future<void> share(LiveLocation location) => cloudDatabaseService.setDocument(
    _path(location.elderlyUserId),
    location.toMap(),
  );

  /// Sharing ended (back inside, or monitoring off): the last position
  /// stays, marked inactive.
  Future<void> stop(String elderlyUserId, DateTime at) =>
      cloudDatabaseService.setDocument(_path(elderlyUserId), {
        'elderlyUserId': elderlyUserId,
        'isActive': false,
        'updatedAt': at.toIso8601String(),
      }, merge: true);

  Stream<LiveLocation?> watch(String elderlyUserId) => cloudDatabaseService
      .watchDocument(_path(elderlyUserId))
      .map(
        (map) => map == null || map['latitude'] == null
            ? null
            : LiveLocation.fromMap(map),
      );
}
