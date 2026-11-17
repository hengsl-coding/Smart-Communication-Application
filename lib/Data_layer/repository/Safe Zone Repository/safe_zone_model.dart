/// Monitoring state of a Safe Zone (Chapter 4, UC-02 A4).
enum SafeZoneStatus {
  /// No valid reading since monitoring started.
  unknown,
  inside,

  /// Outside, but fewer than three consecutive valid outside readings.
  leaving,

  /// Exit confirmed and alerted; no new alert until a valid reading
  /// confirms the user is back inside.
  outsideAlerted,
}

/// When a Safe Zone is watched: from [fromHour] to [toHour] (24-hour
/// clock; past midnight when [toHour] is earlier, e.g. 22 to 6) on [days]
/// (1 = Monday ... 7 = Sunday; all days when empty).
class SafeZoneSchedule {
  const SafeZoneSchedule({
    required this.fromHour,
    required this.toHour,
    this.days = const [],
  });

  factory SafeZoneSchedule.fromMap(Map<String, dynamic> map) =>
      SafeZoneSchedule(
        fromHour: (map['fromHour'] as num).toInt(),
        toHour: (map['toHour'] as num).toInt(),
        days: [for (final d in (map['days'] as List? ?? const [])) d as int],
      );

  final int fromHour;
  final int toHour;
  final List<int> days;

  /// Whether the zone is watched at [time].
  bool covers(DateTime time) {
    final hour = time.hour;
    final inHours = fromHour == toHour
        ? true
        : fromHour < toHour
        ? hour >= fromHour && hour < toHour
        : hour >= fromHour || hour < toHour;
    if (!inHours) return false;
    if (days.isEmpty) return true;
    // A night that started yesterday belongs to yesterday's day.
    final day = fromHour > toHour && hour < toHour
        ? time.subtract(const Duration(days: 1)).weekday
        : time.weekday;
    return days.contains(day);
  }

  Map<String, dynamic> toMap() => {
    'fromHour': fromHour,
    'toHour': toHour,
    'days': days,
  };
}

/// `SafeZone` entity (Chapter 4, Table 4.2.2.1): a circular area defined by a
/// centre and a radius. The prototype keeps one Safe Zone per elderly user.
class SafeZone {
  const SafeZone({
    required this.safeZoneId,
    required this.elderlyUserId,
    required this.name,
    required this.centreLatitude,
    required this.centreLongitude,
    required this.radiusMetres,
    required this.createdAt,
    required this.updatedAt,
    this.monitoringEnabled = false,
    this.lastKnownState = SafeZoneStatus.unknown,
    this.lastCheckedAt,
    this.isActive = true,
    this.schedule,
  });

  final String safeZoneId;
  final String elderlyUserId;
  final String name;
  final double centreLatitude;
  final double centreLongitude;
  final int radiusMetres;
  final bool monitoringEnabled;
  final SafeZoneStatus lastKnownState;
  final DateTime? lastCheckedAt;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// When it is watched; `null`: all the time.
  final SafeZoneSchedule? schedule;

  /// Whether exits are watched at [time] (always without a [schedule]).
  bool isWatchedAt(DateTime time) => schedule?.covers(time) ?? true;

  /// `true` when [other] describes the same area (same centre and radius).
  bool hasSameAreaAs(SafeZone other) =>
      safeZoneId == other.safeZoneId &&
      centreLatitude == other.centreLatitude &&
      centreLongitude == other.centreLongitude &&
      radiusMetres == other.radiusMetres;

  SafeZone copyWith({
    String? name,
    double? centreLatitude,
    double? centreLongitude,
    int? radiusMetres,
    bool? monitoringEnabled,
    SafeZoneStatus? lastKnownState,
    DateTime? lastCheckedAt,
    DateTime? updatedAt,
    SafeZoneSchedule? schedule,
    bool clearSchedule = false,
  }) => SafeZone(
    safeZoneId: safeZoneId,
    elderlyUserId: elderlyUserId,
    name: name ?? this.name,
    centreLatitude: centreLatitude ?? this.centreLatitude,
    centreLongitude: centreLongitude ?? this.centreLongitude,
    radiusMetres: radiusMetres ?? this.radiusMetres,
    monitoringEnabled: monitoringEnabled ?? this.monitoringEnabled,
    lastKnownState: lastKnownState ?? this.lastKnownState,
    lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    isActive: isActive,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    schedule: clearSchedule ? null : schedule ?? this.schedule,
  );

  Map<String, dynamic> toMap() => {
    'safeZoneId': safeZoneId,
    'elderlyUserId': elderlyUserId,
    'name': name,
    'centreLatitude': centreLatitude,
    'centreLongitude': centreLongitude,
    'radiusMetres': radiusMetres,
    'monitoringEnabled': monitoringEnabled,
    'lastKnownState': lastKnownState.name,
    'lastCheckedAt': lastCheckedAt?.toIso8601String(),
    'isActive': isActive,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'schedule': schedule?.toMap(),
  };

  factory SafeZone.fromMap(Map<String, dynamic> map) => SafeZone(
    safeZoneId: map['safeZoneId'] as String,
    elderlyUserId: map['elderlyUserId'] as String,
    name: map['name'] as String,
    centreLatitude: (map['centreLatitude'] as num).toDouble(),
    centreLongitude: (map['centreLongitude'] as num).toDouble(),
    radiusMetres: map['radiusMetres'] as int,
    monitoringEnabled: map['monitoringEnabled'] as bool,
    lastKnownState: SafeZoneStatus.values.byName(
      map['lastKnownState'] as String,
    ),
    lastCheckedAt: map['lastCheckedAt'] == null
        ? null
        : DateTime.parse(map['lastCheckedAt'] as String),
    isActive: map['isActive'] as bool? ?? true,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    schedule: map['schedule'] == null
        ? null
        : SafeZoneSchedule.fromMap(
            Map<String, dynamic>.from(map['schedule'] as Map),
          ),
  );
}
