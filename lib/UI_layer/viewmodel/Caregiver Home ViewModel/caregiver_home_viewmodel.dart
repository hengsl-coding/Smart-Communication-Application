import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Device Repository/registered_device.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

/// The caregiver / family-member account: invitations, linked elderly users
/// and their safety alerts, with explicit acknowledgement (FR1.14, FR4.14,
/// FR4.17). Needs Firebase; [isAvailable] is `false` in on-device mode.
class CaregiverHomeViewModel extends ChangeNotifier {
  CaregiverHomeViewModel({
    this._isAppInForeground,
    required this._linkRepository,
    required this._deliveryRepository,
    required this._deviceRepository,
    required this._notificationService,
    required this._strings,
  });

  /// While the app is open its own screen, voice and Live Island show the
  /// alert, so the phone notification is posted without a pop-up.
  final bool Function()? _isAppInForeground;
  final CaregiverLinkRepository? _linkRepository;
  final AlertDeliveryRepository? _deliveryRepository;
  final DeviceRepository? _deviceRepository;
  final NotificationService _notificationService;
  final AppLocalizations Function() _strings;

  StreamSubscription<List<CaregiverLink>>? _linksSubscription;
  StreamSubscription<List<AlertDelivery>>? _alertsSubscription;
  String? _caregiverUserId;
  List<CaregiverLink> _links = const [];
  List<AlertDelivery> _alerts = const [];
  Set<String>? _seenAlertIds;
  bool _pushRegistered = false;

  bool get isAvailable => _linkRepository != null;

  /// `false` when this phone has no FCM token (e.g. notification
  /// permission denied), so alerts only arrive while the app is open.
  bool get pushRegistered => _pushRegistered;

  List<CaregiverLink> get invitations =>
      _links.where((l) => l.isPending).toList();
  List<CaregiverLink> get linkedElderly =>
      _links.where((l) => l.isAccepted).toList();

  /// Alerts from currently accepted links, newest first.
  List<AlertDelivery> get alerts {
    final accepted = {for (final l in linkedElderly) l.linkId};
    return _alerts.where((a) => accepted.contains(a.caregiverLinkId)).toList();
  }

  /// Alerts still needing attention.
  List<AlertDelivery> get openAlerts => alerts
      .where((a) => !a.isAcknowledged && a.eventResolvedAt == null)
      .toList();

  void attachUser(String? caregiverUserId) {
    if (caregiverUserId == _caregiverUserId) return;
    final previous = _caregiverUserId;
    _linksSubscription?.cancel();
    _alertsSubscription?.cancel();
    if (previous != null) unawaited(_deviceRepository?.unregister(previous));
    _caregiverUserId = caregiverUserId;
    _links = const [];
    _alerts = const [];
    _seenAlertIds = null;
    _pushRegistered = false;
    notifyListeners();
    if (caregiverUserId == null) return;

    final links = _linkRepository;
    final deliveries = _deliveryRepository;
    if (links == null || deliveries == null) return;
    _linksSubscription = links.watchForCaregiver(caregiverUserId).listen((
      value,
    ) {
      _links = value;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Links unavailable: $e'));
    _alertsSubscription = deliveries
        .watchForCaregiver(caregiverUserId)
        .listen(_onAlerts, onError: (Object e) => debugPrint('Alerts: $e'));
    unawaited(_registerDevice(caregiverUserId));
  }

  Future<void> respond(CaregiverLink invitation, {required bool accept}) =>
      _linkRepository!.respond(invitation, accept: accept);

  Future<void> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
  }) => _linkRepository!.setAlertPreferences(
    link,
    emergencyAlerts: emergencyAlerts,
    safeZoneAlerts: safeZoneAlerts,
  );

  Future<void> acknowledge(AlertDelivery alert) =>
      _deliveryRepository!.acknowledge(alert);

  Future<void> _registerDevice(String caregiverUserId) async {
    final registered = await _deviceRepository?.register(caregiverUserId);
    if (_caregiverUserId != caregiverUserId) return;
    _pushRegistered = registered ?? false;
    notifyListeners();
  }

  /// Shows a notification for each new open alert while the app is running
  /// (FCM covers the phone when the app is closed).
  void _onAlerts(List<AlertDelivery> alerts) {
    _alerts = alerts;
    final seen = _seenAlertIds;
    final ids = {for (final a in alerts) '${a.eventId}/${a.deliveryId}'};
    _seenAlertIds = {...?seen, ...ids};
    notifyListeners();
    if (seen == null) return; // Initial load: no notifications for history.
    for (final alert in alerts) {
      final key = '${alert.eventId}/${alert.deliveryId}';
      if (seen.contains(key) ||
          alert.isAcknowledged ||
          alert.eventResolvedAt != null) {
        continue;
      }
      unawaited(_notify(alert, key));
    }
  }

  Future<void> _notify(AlertDelivery alert, String key) async {
    final l10n = _strings();
    try {
      await _notificationService.showSafetyAlert(
        // Reminder ids stay far below this range.
        id: 100000 + key.hashCode.abs() % 800000,
        title: alertTitle(l10n, alert),
        body: l10n.caregiverAlertBody,
        quiet: _isAppInForeground?.call() ?? false,
      );
    } on Exception catch (e) {
      debugPrint('Alert notification failed: $e');
    }
  }

  static String alertTitle(AppLocalizations l10n, AlertDelivery alert) =>
      switch (alert.eventType) {
        SafetyEventType.manualEmergency => l10n.caregiverAlertEmergency(
          alert.elderlyName,
        ),
        SafetyEventType.fallEmergency => l10n.caregiverAlertFall(
          alert.elderlyName,
        ),
        SafetyEventType.safeZoneExit => l10n.caregiverAlertSafeZone(
          alert.elderlyName,
        ),
      };

  @override
  void dispose() {
    _linksSubscription?.cancel();
    _alertsSubscription?.cancel();
    super.dispose();
  }
}
