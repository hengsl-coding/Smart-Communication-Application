import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../Safety Event Repository/safety_event_model.dart';

/// Pending → Submitted (FCM accepted it) or Failed; Acknowledged only when
/// the caregiver explicitly acknowledges (Chapter 4, Table 4.2.6.1).
enum DeliveryStatus { pending, submitted, failed, acknowledged }

/// `AlertDelivery` entity: one safety alert for one accepted caregiver link,
/// stored at `safety_events/{eventId}/deliveries/{caregiverLinkId}`. Using
/// the link id as the document id makes (eventId, caregiverLinkId) unique,
/// so a retry never creates a duplicate.
///
/// A summary of the event is copied in so the caregiver's app can show the
/// alert from this record alone.
class AlertDelivery {
  const AlertDelivery({
    required this.eventId,
    required this.caregiverLinkId,
    required this.caregiverUserId,
    required this.caregiverName,
    required this.elderlyUserId,
    required this.elderlyName,
    required this.eventType,
    required this.triggeredAt,
    required this.deliveryStatus,
    required this.createdAt,
    required this.updatedAt,
    this.latitude,
    this.longitude,
    this.zoneLatitude,
    this.zoneLongitude,
    this.zoneRadiusMetres,
    this.attemptCount = 0,
    this.lastAttemptAt,
    this.failureReason,
    this.acknowledgedAt,
    this.eventResolvedAt,
    this.detail,
  });

  final String eventId;
  final String caregiverLinkId;
  final String caregiverUserId;
  final String caregiverName;
  final String elderlyUserId;
  final String elderlyName;
  final SafetyEventType eventType;
  final DateTime triggeredAt;
  final double? latitude;
  final double? longitude;

  /// The Safe Zone at the time of an exit, copied from the event so the
  /// caregiver's map can draw it (no read of the elderly user's zone).
  final double? zoneLatitude;
  final double? zoneLongitude;
  final int? zoneRadiusMetres;
  final DeliveryStatus deliveryStatus;
  final int attemptCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastAttemptAt;
  final String? failureReason;
  final DateTime? acknowledgedAt;

  /// Set when the elderly user marked the event as resolved.
  final DateTime? eventResolvedAt;

  /// What the alert is about (the missed medicine, the check-in time).
  final String? detail;

  String get deliveryId => caregiverLinkId;
  bool get isAcknowledged => deliveryStatus == DeliveryStatus.acknowledged;
  bool get hasLocation => latitude != null && longitude != null;
  bool get hasZone =>
      zoneLatitude != null && zoneLongitude != null && zoneRadiusMetres != null;

  /// For a Safe-Zone exit: how far the last position was beyond the zone's
  /// edge, in metres (0 if inside). `null` without a zone or location.
  double? get metresOutsideZone =>
      hasLocation ? metresOutsideZoneAt(latitude!, longitude!) : null;

  /// How far [latitude], [longitude] (e.g. a live position) is beyond this
  /// alert's zone edge, in metres (0 if inside); `null` without a zone.
  double? metresOutsideZoneAt(double latitude, double longitude) {
    if (!hasZone) return null;
    final fromCentre = const Distance().as(
      LengthUnit.Meter,
      LatLng(zoneLatitude!, zoneLongitude!),
      LatLng(latitude, longitude),
    );
    return math.max(0, fromCentre - zoneRadiusMetres!);
  }

  Map<String, dynamic> toMap() => {
    'deliveryId': deliveryId,
    'eventId': eventId,
    'caregiverLinkId': caregiverLinkId,
    'caregiverUserId': caregiverUserId,
    'caregiverName': caregiverName,
    'elderlyUserId': elderlyUserId,
    'elderlyName': elderlyName,
    'eventType': eventType.name,
    'triggeredAt': triggeredAt.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    if (zoneRadiusMetres != null) ...{
      'zoneLatitude': zoneLatitude,
      'zoneLongitude': zoneLongitude,
      'zoneRadiusMetres': zoneRadiusMetres,
    },
    'deliveryStatus': deliveryStatus.name,
    'attemptCount': attemptCount,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'lastAttemptAt': lastAttemptAt?.toIso8601String(),
    'failureReason': failureReason,
    'acknowledgedAt': acknowledgedAt?.toIso8601String(),
    'eventResolvedAt': eventResolvedAt?.toIso8601String(),
    'detail': ?detail,
  };

  factory AlertDelivery.fromMap(Map<String, dynamic> map) => AlertDelivery(
    eventId: map['eventId'] as String,
    caregiverLinkId: map['caregiverLinkId'] as String,
    caregiverUserId: map['caregiverUserId'] as String,
    caregiverName: map['caregiverName'] as String? ?? '',
    elderlyUserId: map['elderlyUserId'] as String,
    elderlyName: map['elderlyName'] as String? ?? '',
    eventType: SafetyEventType.values.byName(map['eventType'] as String),
    triggeredAt: DateTime.parse(map['triggeredAt'] as String),
    latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
    zoneLatitude: (map['zoneLatitude'] as num?)?.toDouble(),
    zoneLongitude: (map['zoneLongitude'] as num?)?.toDouble(),
    zoneRadiusMetres: (map['zoneRadiusMetres'] as num?)?.toInt(),
    deliveryStatus: DeliveryStatus.values.byName(
      map['deliveryStatus'] as String,
    ),
    attemptCount: (map['attemptCount'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    lastAttemptAt: _date(map['lastAttemptAt']),
    failureReason: map['failureReason'] as String?,
    acknowledgedAt: _date(map['acknowledgedAt']),
    eventResolvedAt: _date(map['eventResolvedAt']),
    detail: map['detail'] as String?,
  );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);
}
