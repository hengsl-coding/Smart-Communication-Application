import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../External_services/Report/report_pdf.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Device Repository/registered_device.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Live Location Repository/live_location.dart';
import '../Safe Zone ViewModel/outing_text.dart';
import '../../../Data_layer/repository/Wellbeing Repository/wellbeing.dart';
import '../../../Data_layer/service/Dialler Service/dialler.dart';
import '../../../Data_layer/service/Local Database Service/local_database.dart';
import '../../../Data_layer/service/Map Service/map.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

/// The caregiver / family-member account: link requests to elderly users,
/// the elderly users who approved them and their safety alerts, with
/// explicit acknowledgement (FR1.14, FR4.13, FR4.17). Needs Firebase;
/// [isAvailable] is `false` in on-device mode.
class CaregiverHomeViewModel extends ChangeNotifier {
  CaregiverHomeViewModel({
    required this._linkRepository,
    required this._deliveryRepository,
    required this._deviceRepository,
    required this._notificationService,
    required this._mapService,
    required this._diallerService,
    this._wellbeingRepository,
    this._liveLocations,
    required this._strings,
    this._clock = DateTime.now,
    this._reports = const ReportPdfExternal(),
    this._storage,
  });

  /// Makes and shares the weekly report PDF.
  final ReportPdfExternal _reports;

  /// Makes the weekly report and opens the share sheet (WhatsApp, email,
  /// print). `false` when it could not be shared.
  Future<bool> shareReport({
    required String title,
    required String subtitle,
    required List<ReportSection> sections,
    required String footer,
    required String fileName,
    String chartsTitle = '',
    List<ReportChart> charts = const [],
  }) async {
    try {
      final bytes = await _reports.build(
        title: title,
        subtitle: subtitle,
        sections: sections,
        footer: footer,
        chartsTitle: chartsTitle,
        charts: charts,
      );
      return await _reports.share(bytes, fileName);
    } catch (e) {
      debugPrint('Report not shared: $e');
      return false;
    }
  }

  final DateTime Function() _clock;

  /// An SOS or fall alert not acknowledged is notified again this often...
  static const Duration repeatEvery = Duration(minutes: 3);

  /// ...this many more times at most, and only within [repeatFor] of it.
  static const int maxRepeats = 5;
  static const Duration repeatFor = Duration(hours: 1);
  Timer? _repeatTimer;
  final Map<String, int> _repeats = {};

  final CaregiverLinkRepository? _linkRepository;
  final AlertDeliveryRepository? _deliveryRepository;
  final DeviceRepository? _deviceRepository;
  final NotificationService _notificationService;
  final MapService _mapService;
  final DiallerService _diallerService;

  /// `null` in on-device mode.
  final WellbeingRepository? _wellbeingRepository;
  final AppLocalizations Function() _strings;
  final Map<String, StreamSubscription<WellbeingSummary?>> _wellbeingWatch = {};
  final Map<String, WellbeingSummary?> _wellbeing = {};

  /// `null` in on-device mode.
  final LiveLocationRepository? _liveLocations;
  final Map<String, StreamSubscription<LiveLocation?>> _liveWatch = {};
  final Map<String, LiveLocation?> _live = {};

  StreamSubscription<List<CaregiverLink>>? _linksSubscription;
  StreamSubscription<List<AlertDelivery>>? _alertsSubscription;
  String? _caregiverUserId;
  String _caregiverName = '';
  String _caregiverEmail = '';
  List<CaregiverLink> _links = const [];
  List<AlertDelivery> _alerts = const [];
  Set<String>? _seenAlertIds;
  bool _pushRegistered = false;
  bool _isBusy = false;

  bool get isAvailable => _linkRepository != null;

  /// `true` while a link request is being sent.
  bool get isBusy => _isBusy;

  /// `false` when this phone has no FCM token (e.g. notification
  /// permission denied), so alerts only arrive while the app is open.
  bool get pushRegistered => _pushRegistered;

  /// Requests sent and waiting for the elderly user's approval.
  List<CaregiverLink> get pendingRequests =>
      _links.where((l) => l.isRequest).toList();

  /// Elderly users who invited this caregiver, waiting for an answer.
  List<CaregiverLink> get invitations =>
      _links.where((l) => l.isInvitation).toList();

  /// Accepts (or declines) [link]'s invitation; `false` if it failed.
  Future<bool> answerInvitation(
    CaregiverLink link, {
    required bool accept,
  }) async {
    final repository = _linkRepository;
    if (repository == null) return false;
    try {
      await repository.answerInvitation(
        link,
        accept: accept,
        caregiverEmail: _caregiverEmail,
      );
      return true;
    } catch (e) {
      debugPrint('Invitation not answered: $e');
      return false;
    }
  }

  List<CaregiverLink> get linkedElderly =>
      _links.where((l) => l.isAccepted).toList();

  /// People who deleted their account in the last [deletedShownFor], not
  /// yet dismissed: "Soon deleted their account".
  List<CaregiverLink> get deletedAccounts {
    final now = _clock();
    return [
      for (final l in _links)
        if (l.elderlyDeletedAccount &&
            !_dismissedDeleted.contains(l.linkId) &&
            now.difference(l.revokedAt ?? now) < deletedShownFor)
          l,
    ];
  }

  static const Duration deletedShownFor = Duration(days: 30);

  /// Kept on this phone: the notices already dismissed.
  final LocalDatabaseService? _storage;
  Set<String> _dismissedDeleted = {};

  String get _dismissedKey => 'dismissed_deleted_links_$_caregiverUserId';

  /// "OK" on a deleted-account notice.
  Future<void> dismissDeleted(CaregiverLink link) async {
    _dismissedDeleted = {..._dismissedDeleted, link.linkId};
    notifyListeners();
    await _storage?.setValue(_dismissedKey, _dismissedDeleted.join(','));
  }

  /// Alerts from currently accepted links, newest first.
  List<AlertDelivery> get alerts {
    final accepted = {for (final l in linkedElderly) l.linkId};
    return _alerts.where((a) => accepted.contains(a.caregiverLinkId)).toList();
  }

  /// The well-being summary [link]'s elderly user shares, or `null` when
  /// they do not share it (or it has not arrived yet).
  WellbeingSummary? wellbeingOf(CaregiverLink link) =>
      link.wellbeingSharingEnabled ? _wellbeing[link.elderlyUserId] : null;

  /// [link]'s alerts from the last week (the summary's safety part).
  List<AlertDelivery> weekAlertsOf(CaregiverLink link, DateTime now) {
    final since = now.subtract(WellbeingSummary.window);
    return alerts
        .where((a) => a.caregiverLinkId == link.linkId)
        .where((a) => a.triggeredAt.isAfter(since))
        .toList();
  }

  /// Follows the summaries of elderly users who share them, and stops
  /// following the others.
  void _followWellbeing() {
    final repository = _wellbeingRepository;
    if (repository == null) return;
    final sharing = {
      for (final l in linkedElderly)
        if (l.wellbeingSharingEnabled) l.elderlyUserId,
    };
    for (final id in _wellbeingWatch.keys.toList()) {
      if (!sharing.contains(id)) {
        _wellbeingWatch.remove(id)?.cancel();
        _wellbeing.remove(id);
      }
    }
    for (final id in sharing) {
      _wellbeingWatch.putIfAbsent(
        id,
        () => repository.watch(id).listen(
          (summary) {
            _wellbeing[id] = summary;
            notifyListeners();
          },
          // Not shared (any more): nothing to show.
          onError: (Object e) => debugPrint('Well-being summary: $e'),
        ),
      );
    }
  }

  /// Where [elderlyUserId] is now, while they share it (outside their Safe
  /// Zone after an exit alert); the last one, marked inactive, afterwards.
  LiveLocation? liveLocationOf(String elderlyUserId) => _live[elderlyUserId];

  /// Follows the live location of linked elderly users whose Safe-Zone
  /// alerts this caregiver receives.
  void _followLiveLocations() {
    final repository = _liveLocations;
    if (repository == null) return;
    final ids = {
      // Shared after a Safe-Zone exit or during an SOS or fall.
      for (final l in linkedElderly)
        if (l.safeZoneAlertEnabled || l.emergencyAlertEnabled) l.elderlyUserId,
    };
    for (final id in _liveWatch.keys.toList()) {
      if (!ids.contains(id)) {
        _liveWatch.remove(id)?.cancel();
        _live.remove(id);
      }
    }
    for (final id in ids) {
      _liveWatch.putIfAbsent(
        id,
        () => repository.watch(id).listen((location) {
          _live[id] = location;
          notifyListeners();
        }, onError: (Object e) => debugPrint('Live location: $e')),
      );
    }
  }

  void _stopWellbeing() {
    for (final s in _wellbeingWatch.values) {
      s.cancel();
    }
    _wellbeingWatch.clear();
    _wellbeing.clear();
    for (final s in _liveWatch.values) {
      s.cancel();
    }
    _liveWatch.clear();
    _live.clear();
  }

  /// The accepted link with id [caregiverLinkId], if any.
  CaregiverLink? linkById(String caregiverLinkId) =>
      linkedElderly.where((l) => l.linkId == caregiverLinkId).firstOrNull;

  /// Opens the phone's dialler with the elderly user's number (the
  /// caregiver presses call). `false` if they shared no number or the
  /// phone cannot dial.
  Future<bool> callElderly(CaregiverLink link) async {
    if (link.elderlyPhone.isEmpty) return false;
    return _diallerService.openDialler(link.elderlyPhone);
  }

  /// Opens where [alert] happened in the phone's maps app; `false` if it
  /// has no location or no maps app could open it.
  /// Opens where they are now when their live location is still shared
  /// after [alert], otherwise where the alert happened.
  Future<bool> openLocation(AlertDelivery alert) async {
    final live = _live[alert.elderlyUserId];
    if (live != null &&
        live.isActive &&
        !live.updatedAt.isBefore(alert.triggeredAt)) {
      return _mapService.openLocation(live.latitude, live.longitude);
    }
    if (!alert.hasLocation) return false;
    return _mapService.openLocation(alert.latitude!, alert.longitude!);
  }

  /// Opens the copyright page of the map shown in an alert.
  Future<bool> openMapCopyright() => _mapService.openMapCopyright();

  /// "I'm out": what [elderlyUserId] said they are doing, with where they
  /// are, while it lasts; `null` otherwise.
  LiveLocation? outingOf(String elderlyUserId) {
    final live = _live[elderlyUserId];
    final until = live?.outingUntil;
    if (live == null || !live.isActive || live.outing == null) return null;
    if (until != null && !DateTime.now().isBefore(until)) return null;
    return live;
  }

  /// Opens where [elderlyUserId] is now in the phone's map app.
  Future<bool> openLiveLocation(String elderlyUserId) async {
    final live = _live[elderlyUserId];
    if (live == null) return false;
    return _mapService.openLocation(live.latitude, live.longitude);
  }

  /// Alerts still needing attention.
  List<AlertDelivery> get openAlerts => alerts
      .where((a) => !a.isAcknowledged && a.eventResolvedAt == null)
      .toList();

  void attachUser(
    String? caregiverUserId, {
    String name = '',
    String email = '',
  }) {
    _caregiverName = name;
    _caregiverEmail = email;
    if (caregiverUserId == _caregiverUserId) return;
    final previous = _caregiverUserId;
    _linksSubscription?.cancel();
    _alertsSubscription?.cancel();
    _repeatTimer?.cancel();
    _repeatTimer = null;
    _repeats.clear();
    _stopWellbeing();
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
    final dismissed = _storage?.getValue(_dismissedKey) ?? '';
    _dismissedDeleted = {
      for (final id in dismissed.split(','))
        if (id.isNotEmpty) id,
    };
    _linksSubscription = links.watchForCaregiver(caregiverUserId).listen((
      value,
    ) {
      _links = value;
      _followWellbeing();
      _followLiveLocations();
      notifyListeners();
    }, onError: (Object e) => debugPrint('Links unavailable: $e'));
    _alertsSubscription = deliveries
        .watchForCaregiver(caregiverUserId)
        .listen(_onAlerts, onError: (Object e) => debugPrint('Alerts: $e'));
    _repeatTimer = Timer.periodic(
      repeatEvery,
      (_) => unawaited(remindUnacknowledged()),
    );
    unawaited(_registerDevice(caregiverUserId));
  }

  /// Asks the elderly user registered with [elderlyEmail] to link (FR4.13),
  /// with the caregiver's [phone] (normalised here, so the elderly user's
  /// existing contact with that number is found). Returns the error, or
  /// `null` once the request is waiting for their approval.
  Future<CaregiverLinkError?> requestLink({
    required String elderlyEmail,
    required String phone,
    required String relationship,
  }) async {
    final repository = _linkRepository;
    final caregiverUserId = _caregiverUserId;
    if (repository == null || caregiverUserId == null) {
      return CaregiverLinkError.unavailable;
    }
    _isBusy = true;
    notifyListeners();
    try {
      await repository.request(
        caregiverUserId: caregiverUserId,
        caregiverName: _caregiverName,
        caregiverEmail: _caregiverEmail,
        caregiverPhone: PhoneNumber.normalise(phone) ?? phone.trim(),
        relationshipType: relationship.trim(),
        elderlyEmail: elderlyEmail,
      );
      return null;
    } on CaregiverLinkException catch (e) {
      return e.error;
    } catch (e) {
      debugPrint('Link request failed: $e');
      return CaregiverLinkError.unavailable;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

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

  /// Notifies again about each SOS or fall alert nobody has acknowledged
  /// yet, so a missed first notification is not the end of it.
  @visibleForTesting
  Future<void> remindUnacknowledged() async {
    final now = _clock();
    for (final alert in openAlerts) {
      if (alert.eventType != SafetyEventType.manualEmergency &&
          alert.eventType != SafetyEventType.fallEmergency) {
        continue;
      }
      if (now.difference(alert.triggeredAt) > repeatFor) continue;
      final key = '${alert.eventId}/${alert.deliveryId}';
      final count = _repeats[key] ?? 0;
      if (count >= maxRepeats) continue;
      _repeats[key] = count + 1;
      await _notify(alert, key, repeat: true);
    }
  }

  Future<void> _notify(
    AlertDelivery alert,
    String key, {
    bool repeat = false,
  }) async {
    final l10n = _strings();
    try {
      await _notificationService.showSafetyAlert(
        // Reminder ids stay far below this range.
        id: 100000 + key.hashCode.abs() % 800000,
        title: alertTitle(l10n, alert),
        body: repeat ? l10n.caregiverAlertRepeatBody : l10n.caregiverAlertBody,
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
        // Said they are out (buying things, eating with friends…).
        SafetyEventType.safeZoneExit => switch (OutingText.fromDetail(
          alert.detail,
        )) {
          final outing? => l10n.caregiverAlertSafeZoneOuting(
            alert.elderlyName,
            OutingText.label(l10n, outing),
          ),
          null => l10n.caregiverAlertSafeZone(alert.elderlyName),
        },
        SafetyEventType.missedMedication => l10n.caregiverAlertMedication(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.noCheckIn => l10n.caregiverAlertNoCheckIn(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.medicineRunningLow => l10n.caregiverAlertLowMedicine(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.lowBattery => l10n.caregiverAlertLowBattery(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.noMovement => l10n.caregiverAlertNoMovement(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.highHeartRate => l10n.caregiverAlertHighHeartRate(
          alert.elderlyName,
          alert.detail ?? '',
        ),
        SafetyEventType.lowBloodOxygen => l10n.caregiverAlertLowOxygen(
          alert.elderlyName,
          alert.detail ?? '',
        ),
      };

  @override
  void dispose() {
    _linksSubscription?.cancel();
    _alertsSubscription?.cancel();
    _repeatTimer?.cancel();
    _stopWellbeing();
    super.dispose();
  }
}
