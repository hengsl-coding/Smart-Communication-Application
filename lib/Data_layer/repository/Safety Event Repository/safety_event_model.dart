enum SafetyEventType {
  manualEmergency,
  fallEmergency,
  safeZoneExit,

  /// A medication reminder not marked Taken in time ([SafetyEvent.detail]:
  /// the reminder's title).
  missedMedication,

  /// No daily check-in by the chosen time ([SafetyEvent.detail]: that
  /// time, e.g. "10:00").
  noCheckIn,

  /// A medicine is running low ([SafetyEvent.detail]: the reminder's
  /// title).
  medicineRunningLow,

  /// The phone's battery is low ([SafetyEvent.detail]: e.g. "14%").
  lowBattery,

  /// The phone has not moved for hours ([SafetyEvent.detail]: hours).
  noMovement,

  /// A linked smart watch measured a very high heart rate
  /// ([SafetyEvent.detail]: e.g. "134 bpm").
  highHeartRate,

  /// A linked smart watch measured low blood oxygen
  /// ([SafetyEvent.detail]: e.g. "88%").
  lowBloodOxygen,
}

enum SafetyEventStatus { recorded, resolved }

/// `SafetyEvent` entity (Chapter 4, Table 4.2.2.1): a manual emergency,
/// possible-fall emergency, confirmed Safe-Zone exit, missed medication or
/// missed daily check-in. Location fields are
/// optional so a missing location never blocks the event (constraint C5).
class SafetyEvent {
  const SafetyEvent({
    required this.eventId,
    required this.elderlyUserId,
    required this.eventType,
    required this.triggerSource,
    required this.triggeredAt,
    required this.idempotencyKey,
    this.safeZoneId,
    this.latitude,
    this.longitude,
    this.locationAccuracy,
    this.zoneLatitude,
    this.zoneLongitude,
    this.zoneRadiusMetres,
    this.eventStatus = SafetyEventStatus.recorded,
    this.resolvedAt,
    this.detail,
  });

  final String eventId;
  final String elderlyUserId;
  final String? safeZoneId;
  final SafetyEventType eventType;

  /// e.g. `location_monitor`, `manual_sos`, `fall_detection`, `voice_command`.
  final String triggerSource;
  final DateTime triggeredAt;
  final double? latitude;
  final double? longitude;
  final double? locationAccuracy;

  /// For a Safe-Zone exit, the zone as it was at the time (centre and
  /// radius), so a caregiver's map can draw it next to [latitude],
  /// [longitude] even if the zone is later changed.
  final double? zoneLatitude;
  final double? zoneLongitude;
  final int? zoneRadiusMetres;
  final SafetyEventStatus eventStatus;

  /// Unique per real-world event, so retries never create duplicates.
  final String idempotencyKey;
  final DateTime? resolvedAt;

  /// What the alert is about, shown to caregivers (see [SafetyEventType]).
  final String? detail;

  bool get hasLocation => latitude != null && longitude != null;

  SafetyEvent copyWith({
    SafetyEventStatus? eventStatus,
    DateTime? resolvedAt,
  }) => SafetyEvent(
    eventId: eventId,
    elderlyUserId: elderlyUserId,
    safeZoneId: safeZoneId,
    eventType: eventType,
    triggerSource: triggerSource,
    triggeredAt: triggeredAt,
    latitude: latitude,
    longitude: longitude,
    locationAccuracy: locationAccuracy,
    zoneLatitude: zoneLatitude,
    zoneLongitude: zoneLongitude,
    zoneRadiusMetres: zoneRadiusMetres,
    eventStatus: eventStatus ?? this.eventStatus,
    idempotencyKey: idempotencyKey,
    resolvedAt: resolvedAt ?? this.resolvedAt,
    detail: detail,
  );

  Map<String, dynamic> toMap() => {
    'eventId': eventId,
    'elderlyUserId': elderlyUserId,
    'safeZoneId': safeZoneId,
    'eventType': eventType.name,
    'triggerSource': triggerSource,
    'triggeredAt': triggeredAt.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'locationAccuracy': locationAccuracy,
    if (zoneRadiusMetres != null) ...{
      'zoneLatitude': zoneLatitude,
      'zoneLongitude': zoneLongitude,
      'zoneRadiusMetres': zoneRadiusMetres,
    },
    'eventStatus': eventStatus.name,
    'idempotencyKey': idempotencyKey,
    'resolvedAt': resolvedAt?.toIso8601String(),
    'detail': ?detail,
  };

  factory SafetyEvent.fromMap(Map<String, dynamic> map) => SafetyEvent(
    eventId: map['eventId'] as String,
    elderlyUserId: map['elderlyUserId'] as String,
    safeZoneId: map['safeZoneId'] as String?,
    eventType: SafetyEventType.values.byName(map['eventType'] as String),
    triggerSource: map['triggerSource'] as String,
    triggeredAt: DateTime.parse(map['triggeredAt'] as String),
    latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
    locationAccuracy: (map['locationAccuracy'] as num?)?.toDouble(),
    zoneLatitude: (map['zoneLatitude'] as num?)?.toDouble(),
    zoneLongitude: (map['zoneLongitude'] as num?)?.toDouble(),
    zoneRadiusMetres: (map['zoneRadiusMetres'] as num?)?.toInt(),
    eventStatus: SafetyEventStatus.values.byName(map['eventStatus'] as String),
    idempotencyKey: map['idempotencyKey'] as String,
    resolvedAt: map['resolvedAt'] == null
        ? null
        : DateTime.parse(map['resolvedAt'] as String),
    detail: map['detail'] as String?,
  );
}
