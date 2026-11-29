import 'package:flutter/foundation.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../Caregiver Link Repository/caregiver_link.dart';
import '../Caregiver Link Repository/caregiver_link_model.dart';
import '../Safety Event Repository/safety_event_model.dart';
import 'alert_delivery_model.dart';

/// Publishes safety events to Cloud Firestore and keeps one delivery record
/// per eligible caregiver (FR1.12 – FR1.15, FR2.9).
///
/// Recipient eligibility: an accepted link with the matching alert
/// preference. The `submitSafetyAlert` Cloud Function then checks for an
/// active registered device, sends the FCM notification and records
/// Submitted or Failed. A caregiver's app also shows new deliveries live,
/// so alerts reach an open caregiver app even without the function.
class AlertDeliveryRepository {
  final CloudDatabaseService cloudDatabaseService;
  final CaregiverLinkRepository caregiverLinkRepository;
  final DateTime Function() _clock;

  AlertDeliveryRepository(
    this.cloudDatabaseService,
    this.caregiverLinkRepository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Events resolved on this phone, so deliveries created afterwards are
  /// marked resolved as well.
  final Map<String, DateTime> _resolvedAt = {};

  static String _eventPath(String eventId) => 'safety_events/$eventId';
  static String _deliveriesPath(String eventId) =>
      '${_eventPath(eventId)}/deliveries';

  /// Stores [event] in `safety_events` and creates a pending delivery for
  /// each eligible caregiver. Existing deliveries are left as they are, so
  /// calling this again never duplicates or re-sends an alert.
  ///
  /// Backup caregivers are left out unless [includeBackups] is set (the
  /// alert was not acknowledged in time) or every eligible caregiver is a
  /// backup, so nobody is left without an alert.
  Future<List<AlertDelivery>> publish(
    SafetyEvent event, {
    required String elderlyName,
    bool includeBackups = false,
  }) async {
    await cloudDatabaseService.setDocument(_eventPath(event.eventId), {
      ...event.toMap(),
      'elderlyName': elderlyName,
    });
    final links = await caregiverLinkRepository.acceptedLinks(
      event.elderlyUserId,
    );
    final allEligible = links.where(
      (l) => event.eventType == SafetyEventType.safeZoneExit
          ? l.safeZoneAlertEnabled
          : l.emergencyAlertEnabled,
    );
    final eligible = includeBackups || allEligible.every((l) => l.isBackup)
        ? allEligible
        : allEligible.where((l) => !l.isBackup);
    final stored = await cloudDatabaseService.getCollection(
      _deliveriesPath(event.eventId),
    );
    final existing = {for (final d in stored) d['caregiverLinkId']};
    final now = _clock();
    final created = [
      for (final link in eligible)
        if (!existing.contains(link.linkId)) _deliveryFor(event, link, now),
    ];
    // Resolved while the deliveries were being prepared (e.g. "I am OK"
    // right after the countdown ended): they carry the resolution too.
    final resolvedAt = _resolvedAt[event.eventId];
    if (created.isNotEmpty) {
      await cloudDatabaseService.writeBatch([
        for (final d in created)
          (
            path: '${_deliveriesPath(event.eventId)}/${d.deliveryId}',
            data: {
              ...d.toMap(),
              if (resolvedAt != null)
                'eventResolvedAt': resolvedAt.toIso8601String(),
            },
          ),
      ]);
    }
    // Resolved, but an existing caregiver's delivery does not say so yet
    // (that write failed earlier): it is marked now, so their screen does
    // not keep showing the alert as open.
    final resolved = event.resolvedAt ?? resolvedAt;
    if (resolved != null) {
      for (final d in stored) {
        if (d['eventResolvedAt'] != null) continue;
        await cloudDatabaseService.updateDocument(
          '${_deliveriesPath(event.eventId)}/${d['deliveryId']}',
          {'eventResolvedAt': resolved.toIso8601String()},
        );
      }
    }
    return created;
  }

  /// Marks the event as resolved for everyone following it.
  Future<void> publishResolved(SafetyEvent event) async {
    final resolvedAt = event.resolvedAt;
    if (resolvedAt != null) _resolvedAt[event.eventId] = resolvedAt;
    await cloudDatabaseService.setDocument(
      _eventPath(event.eventId),
      event.toMap(),
      merge: true,
    );
    try {
      final deliveries = await cloudDatabaseService.getCollection(
        _deliveriesPath(event.eventId),
      );
      for (final d in deliveries) {
        await cloudDatabaseService.updateDocument(
          '${_deliveriesPath(event.eventId)}/${d['deliveryId']}',
          {'eventResolvedAt': event.resolvedAt?.toIso8601String()},
        );
      }
    } catch (e) {
      // Caregivers may still see the alert as open; the event is resolved.
      debugPrint('Could not mark deliveries resolved: $e');
    }
  }

  /// Delivery states for one event, for the elderly user's status screen.
  Stream<List<AlertDelivery>> watchForEvent(String eventId) =>
      cloudDatabaseService
          .watchCollection(_deliveriesPath(eventId))
          .map((records) => records.map(AlertDelivery.fromMap).toList());

  /// Alerts sent to a caregiver, newest first.
  Stream<List<AlertDelivery>> watchForCaregiver(String caregiverUserId) =>
      cloudDatabaseService
          .watchGroupWhere('deliveries', 'caregiverUserId', caregiverUserId)
          .map(
            (records) =>
                records.map(AlertDelivery.fromMap).toList()
                  ..sort((a, b) => b.triggeredAt.compareTo(a.triggeredAt)),
          );

  /// The caregiver explicitly acknowledges an alert (FR1.14). Submission to
  /// FCM never sets this.
  Future<void> acknowledge(AlertDelivery delivery) {
    final now = _clock().toIso8601String();
    return cloudDatabaseService.updateDocument(
      '${_deliveriesPath(delivery.eventId)}/${delivery.deliveryId}',
      {
        'deliveryStatus': DeliveryStatus.acknowledged.name,
        'acknowledgedAt': now,
        'updatedAt': now,
      },
    );
  }

  AlertDelivery _deliveryFor(
    SafetyEvent event,
    CaregiverLink link,
    DateTime now,
  ) => AlertDelivery(
    eventId: event.eventId,
    caregiverLinkId: link.linkId,
    caregiverUserId: link.caregiverUserId,
    caregiverName: link.caregiverName,
    elderlyUserId: event.elderlyUserId,
    elderlyName: link.elderlyName,
    eventType: event.eventType,
    triggeredAt: event.triggeredAt,
    latitude: event.latitude,
    longitude: event.longitude,
    zoneLatitude: event.zoneLatitude,
    zoneLongitude: event.zoneLongitude,
    zoneRadiusMetres: event.zoneRadiusMetres,
    deliveryStatus: DeliveryStatus.pending,
    createdAt: now,
    updatedAt: now,
    detail: event.detail,
  );
}
