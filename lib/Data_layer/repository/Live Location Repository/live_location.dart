import '../../service/Cloud Database Service/cloud_database.dart';

/// Why an elderly user is out, told to their caregivers ("I'm out"), so a
/// trip to the shops or breakfast with friends is not mistaken for a
/// worry.
enum OutingKind { shopping, meal, clinic, exercise, visiting, prayer, other }

/// Where an elderly user is now, shared only while they are outside their
/// Safe Zone after an exit alert, while they say they are out
/// ([outing]), or during an SOS or fall emergency (the
/// `live_locations/{elderlyUserId}` document). [isActive] turns false when
/// that is over, so caregivers see the sharing has ended.
class LiveLocation {
  const LiveLocation({
    required this.elderlyUserId,
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    this.accuracyMetres,
    this.isActive = true,
    this.outing,
    this.outingUntil,
    this.placeName,
  });

  /// What they said they are doing, if they did.
  final OutingKind? outing;

  /// Until when they expect to be out.
  final DateTime? outingUntil;

  /// The safe place they are at, if any (one of their other safe places).
  final String? placeName;

  factory LiveLocation.fromMap(Map<String, dynamic> map) => LiveLocation(
    elderlyUserId: map['elderlyUserId'] as String,
    latitude: (map['latitude'] as num).toDouble(),
    longitude: (map['longitude'] as num).toDouble(),
    accuracyMetres: (map['accuracyMetres'] as num?)?.toDouble(),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    isActive: map['isActive'] as bool? ?? false,
    outing: OutingKind.values.where((k) => k.name == map['outing']).firstOrNull,
    outingUntil: map['outingUntil'] == null
        ? null
        : DateTime.tryParse(map['outingUntil'] as String),
    placeName: map['placeName'] as String?,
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
    // Always written, so an ended outing does not linger.
    'outing': outing?.name,
    'outingUntil': outingUntil?.toIso8601String(),
    'placeName': placeName,
  };
}

/// Why the live location is being shared.
enum LiveLocationReason { safeZone, emergency, outing }

/// Live location while outside the Safe Zone or during an emergency. The
/// elderly user's phone writes it; an accepted caregiver who receives their
/// Safe-Zone or emergency alerts can read it (security rules).
///
/// Both can share at once (an SOS while outside the zone): sharing stops
/// only when neither needs it any more.
class LiveLocationRepository {
  LiveLocationRepository(this.cloudDatabaseService);

  final CloudDatabaseService cloudDatabaseService;

  /// Who is sharing on this phone now.
  final Set<LiveLocationReason> _sharingFor = {};

  bool isSharingFor(LiveLocationReason reason) => _sharingFor.contains(reason);

  static const String collection = 'live_locations';

  static String _path(String elderlyUserId) => '$collection/$elderlyUserId';

  Future<void> share(
    LiveLocation location, {
    LiveLocationReason reason = LiveLocationReason.safeZone,
  }) {
    _sharingFor.add(reason);
    return cloudDatabaseService.setDocument(
      _path(location.elderlyUserId),
      location.toMap(),
    );
  }

  /// Sharing ended (back inside, or monitoring off): the last position
  /// stays, marked inactive.
  Future<void> stop(
    String elderlyUserId,
    DateTime at, {
    LiveLocationReason reason = LiveLocationReason.safeZone,
  }) async {
    _sharingFor.remove(reason);
    // Still needed by the other reason: keep sharing.
    if (_sharingFor.isNotEmpty) return;
    await cloudDatabaseService.setDocument(_path(elderlyUserId), {
      'elderlyUserId': elderlyUserId,
      'isActive': false,
      'updatedAt': at.toIso8601String(),
    }, merge: true);
  }

  /// An "I'm out" left shown to the family from before (the app was
  /// closed while out, or its time ran out) is marked ended, unless this
  /// phone is sharing an outing now.
  Future<void> endStaleOuting(String elderlyUserId, DateTime at) async {
    if (isSharingFor(LiveLocationReason.outing)) return;
    final map = await cloudDatabaseService.getDocument(_path(elderlyUserId));
    if (map == null || map['isActive'] != true || map['outing'] == null) {
      return;
    }
    // Still sharing for an SOS or a Safe-Zone exit on this phone: kept.
    if (_sharingFor.isNotEmpty) return;
    await cloudDatabaseService.setDocument(_path(elderlyUserId), {
      'elderlyUserId': elderlyUserId,
      'isActive': false,
      'updatedAt': at.toIso8601String(),
    }, merge: true);
  }

  Stream<LiveLocation?> watch(String elderlyUserId) => cloudDatabaseService
      .watchDocument(_path(elderlyUserId))
      .map(
        (map) => map == null || map['latitude'] == null
            ? null
            : LiveLocation.fromMap(map),
      );
}
