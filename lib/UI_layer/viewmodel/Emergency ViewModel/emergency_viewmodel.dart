import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Emergency Repository/fall_detector.dart';
import '../../../Data_layer/repository/Live Location Repository/live_location.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Alarm Service/alarm.dart';
import '../../../Data_layer/service/Location Service/location.dart';
import '../../../Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import '../../../l10n/app_localizations.dart';

enum EmergencyPhase {
  /// No emergency.
  idle,

  /// A possible fall was detected; the 15-second countdown is running.
  confirmingFall,

  /// The emergency response has been activated.
  active,
}

/// Why the emergency location is missing (A1, FR1.11).
enum EmergencyLocationProblem {
  permissionMissing,
  serviceDisabled,
  unavailable,
}

/// Current acceleration and rotation magnitudes, shown on the fall
/// detection screen to support the threshold calibration trials.
typedef MotionLevels = ({double acceleration, double rotation});

/// Readings collected during one calibration trial.
class TrialCapture {
  double peakAcceleration = 0;
  double peakRotation = 0;

  /// Whether the detector reported a possible fall during the trial.
  bool detected = false;
}

/// The next step suggested when nobody has acknowledged an emergency.
enum EmergencyEscalation {
  none,

  /// Call the next emergency contact.
  callNextContact,

  /// Call the emergency number (999).
  callEmergencyServices,
}

/// Emergency and Fall Response for the signed-in elderly user (UC-01,
/// FR1.1 – FR1.17).
///
/// Remote caregiver alerts (FR1.12, FR1.14, FR1.15) need linked caregiver
/// accounts, Firebase Cloud Messaging and a Cloud Function. Until a
/// Firebase project exists the event is recorded on the device, the
/// elderly user is told that no remote alert was sent, and the primary
/// emergency contact can be called with one tap.
class EmergencyViewModel extends ChangeNotifier {
  EmergencyViewModel({
    required this._safetyEventRepository,
    required this._contactRepository,
    required this._settingsRepository,
    required this._locationService,
    required this._motionSensorService,
    required this._alarmService,
    required this._voiceAssistanceService,
    required this._strings,
    this._notificationService,
    this._isAppInForeground,
    this._liveLocations,
    this._dial,
    this._medicalSummary,
    this._openUri,
    FallDetectionConfig fallDetectionConfig = const FallDetectionConfig(),
    this._uuid = const Uuid(),
    this._now = DateTime.now,
  }) : _fallDetector = FallDetector(fallDetectionConfig);

  final SafetyEventRepository _safetyEventRepository;
  final ContactRepository _contactRepository;
  final SettingsRepository _settingsRepository;
  final LocationService _locationService;
  final MotionSensorService _motionSensorService;
  final AlarmService _alarmService;
  final VoiceAssistanceService _voiceAssistanceService;
  final AppLocalizations Function() _strings;

  /// Shows the possible-fall prompt when the app is not on screen.
  final NotificationService? _notificationService;
  final bool Function()? _isAppInForeground;

  /// Shares where the user is with caregivers until the emergency is
  /// resolved; `null` without Firebase.
  final LiveLocationRepository? _liveLocations;

  /// Opens the phone's dialler (999 when escalating).
  final Future<bool> Function(String phoneNumber)? _dial;

  /// The medical card in a few lines ('' when empty), shown on the lock
  /// screen during an emergency so paramedics can read it.
  final String Function()? _medicalSummary;

  /// Opens a link outside the app (the SMS app for [sendSmsToContacts]).
  final Future<bool> Function(Uri uri)? _openUri;
  final FallDetector _fallDetector;
  final Uuid _uuid;
  final DateTime Function() _now;

  /// Cancellation period for a possible fall (constraint C2, FR1.6).
  static const int fallConfirmationSeconds = 15;

  /// Location must never hold up the emergency response (C5).
  static const Duration locationTimeLimit = Duration(seconds: 10);

  /// During an emergency the position is shared this often, so a caregiver
  /// can find the user even if they move (or are moved).
  @visibleForTesting
  static Duration liveInterval = const Duration(seconds: 30);
  Timer? _liveTimer;

  /// No caregiver has acknowledged the emergency this long after it began:
  /// the next step is suggested (see [escalation]).
  static const Duration escalateAfter = Duration(minutes: 3);

  /// Malaysia's emergency number (police and ambulance).
  static const String emergencyNumber = '999';
  Timer? _escalationTimer;

  /// Backup caregivers are to be alerted but are not yet (it failed, or
  /// the event is not saved yet): tried again until it works.
  bool _backupsPending = false;
  Timer? _backupRetry;
  @visibleForTesting
  static Duration backupRetryEvery = const Duration(seconds: 30);

  /// The SOS event could not be saved yet: tried again with the same key.
  Timer? _eventRetry;
  @visibleForTesting
  static Duration eventRetryEvery = const Duration(seconds: 10);
  EmergencyEscalation _escalation = EmergencyEscalation.none;

  StreamSubscription<MotionSample>? _accelerometerSubscription;
  StreamSubscription<MotionSample>? _gyroscopeSubscription;
  StreamSubscription<List<AlertDelivery>>? _deliveriesSubscription;
  List<AlertDelivery> _deliveries = const [];

  /// Whether the cloud has answered yet; until then the status screen says
  /// the alert is being sent rather than that no caregiver received it.
  bool _deliveryStatusKnown = false;
  Timer? _deliveryRetry;
  int _deliveryRetries = 0;

  /// How long to wait before watching the alert status again, e.g. while
  /// the event is still being stored.
  static const deliveryRetryDelay = Duration(seconds: 2);
  final Set<String> _announcedAcknowledgements = {};
  final Set<String> _announcedFailures = {};
  final StreamController<MotionLevels> _motionLevels =
      StreamController<MotionLevels>.broadcast();
  double _lastRotation = 0;
  Timer? _countdown;

  String? _elderlyUserId;
  bool _fallDetectionEnabled = false;
  bool _sensorsUnavailable = false;
  EmergencyPhase _phase = EmergencyPhase.idle;
  SafetyEventType? _type;
  int _secondsRemaining = 0;
  bool _isProcessing = false;
  SafetyEvent? _event;
  List<TrustedContact> _emergencyContacts = const [];
  EmergencyLocationProblem? _locationProblem;

  EmergencyPhase get phase => _phase;

  /// Manual or possible-fall emergency, while not [EmergencyPhase.idle].
  SafetyEventType? get type => _type;
  int get secondsRemaining => _secondsRemaining;

  /// `true` while contacts and location are being gathered.
  bool get isProcessing => _isProcessing;

  /// The stored emergency event once recorded.
  SafetyEvent? get event => _event;

  /// Whether alerts can reach linked caregiver accounts (Firebase set up).
  bool get cloudAlertsAvailable => _safetyEventRepository.hasCloudAlerts;

  /// Caregiver alert states for the current emergency (FR1.12, FR1.15).
  List<AlertDelivery> get deliveries => _deliveries;
  bool get deliveryStatusKnown => _deliveryStatusKnown;

  /// Active emergency contacts, primary contact first (FR1.9, FR1.17).
  List<TrustedContact> get emergencyContacts => _emergencyContacts;
  TrustedContact? get primaryContact =>
      _emergencyContacts.isEmpty ? null : _emergencyContacts.first;
  EmergencyLocationProblem? get locationProblem => _locationProblem;
  bool get isAlarmPlaying => _alarmService.isPlaying;

  /// What to do next when nobody has acknowledged the emergency yet.
  EmergencyEscalation get escalation => _escalation;

  /// Whether a caregiver has acknowledged the emergency.
  bool get isAcknowledged => _deliveries.any((d) => d.isAcknowledged);

  /// The contact to call when nobody has answered: the next emergency
  /// contact after the primary one, or the primary one if there is no
  /// other.
  TrustedContact? get nextContact =>
      _emergencyContacts.length > 1 ? _emergencyContacts[1] : primaryContact;

  /// The SOS text message: who needs help and, when known, a map link.
  String smsText() {
    final l10n = _strings();
    final event = _event;
    final name = _safetyEventRepository.elderlyName();
    final link = event != null && event.hasLocation
        ? 'https://maps.google.com/?q=${event.latitude},${event.longitude}'
        : null;
    return [
      l10n.sosSmsText(name.isEmpty ? l10n.sosSmsSomeone : name),
      if (link != null) l10n.sosSmsLocation(link),
    ].join(' ');
  }

  /// Opens the SMS app with [smsText] to every emergency contact; the user
  /// presses Send (no internet needed, only phone signal).
  Future<bool> sendSmsToContacts() async {
    final numbers = [
      for (final c in _emergencyContacts)
        if (c.phoneNumber.trim().isNotEmpty) c.phoneNumber.trim(),
    ];
    final open = _openUri;
    if (numbers.isEmpty || open == null) return false;
    return open(
      Uri.parse(
        'sms:${numbers.join(';')}?body=${Uri.encodeComponent(smsText())}',
      ),
    );
  }

  /// Opens the dialler at [emergencyNumber] (the user still presses Call).
  Future<bool> callEmergencyServices() async =>
      await _dial?.call(emergencyNumber) ?? false;

  bool get fallDetectionEnabled => _fallDetectionEnabled;
  bool get isMonitoringFalls => _accelerometerSubscription != null;

  /// `true` when the phone gave no motion-sensor access.
  bool get sensorsUnavailable => _sensorsUnavailable;

  /// Roughly five updates a second while fall detection is monitoring.
  Stream<MotionLevels> get motionLevels => _motionLevels.stream;

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _elderlyUserId) return;
    _stopLiveSharing();
    _stopMonitoring();
    _countdown?.cancel();
    unawaited(_alarmService.stop());
    _elderlyUserId = elderlyUserId;
    _resetEmergency();
    _fallDetectionEnabled =
        elderlyUserId != null &&
        _settingsRepository.isFallDetectionEnabled(elderlyUserId);
    if (_fallDetectionEnabled) _startMonitoring();
    notifyListeners();
  }

  Future<void> setFallDetectionEnabled(bool enabled) async {
    final userId = _elderlyUserId;
    if (userId == null) return;
    _fallDetectionEnabled = enabled;
    enabled ? _startMonitoring() : _stopMonitoring();
    notifyListeners();
    await _settingsRepository.setFallDetectionEnabled(userId, enabled);
  }

  /// The SOS button was held for two seconds (FR1.1, FR1.2).
  Future<void> triggerManualSos() async {
    if (_phase != EmergencyPhase.idle) return;
    await _activate(SafetyEventType.manualEmergency, 'manual_sos');
  }

  /// A confirmed TRIGGER_EMERGENCY voice action (UC-01 A3). Returns `false`
  /// when an emergency was already in progress.
  Future<bool> triggerVoiceEmergency() async {
    if (_phase != EmergencyPhase.idle) return false;
    await _activate(SafetyEventType.manualEmergency, 'voice_command');
    return true;
  }

  /// "I am OK" during the countdown (A2-1, FR1.7): no alert is sent.
  void confirmSafe() {
    if (_phase != EmergencyPhase.confirmingFall) return;
    _countdown?.cancel();
    _clearFallPrompt();
    _resetEmergency();
    notifyListeners();
    _voiceAssistanceService.speak(
      _strings().emergencyCancelledMessage,
      priority: SpeechPriority.emergency,
    );
  }

  /// "Send Help Now" during the countdown.
  Future<void> sendHelpNow() async {
    if (_phase != EmergencyPhase.confirmingFall) return;
    _countdown?.cancel();
    await _activate(SafetyEventType.fallEmergency, 'fall_detection');
  }

  Future<void> stopAlarm() async {
    await _alarmService.stop();
    notifyListeners();
  }

  /// The elderly user is safe again: stops the alarm and marks the event as
  /// resolved.
  Future<void> resolve() async {
    if (_phase != EmergencyPhase.active || _isProcessing) return;
    final event = _event;
    await _alarmService.stop();
    _stopLiveSharing();
    _resetEmergency();
    notifyListeners();
    if (event != null) {
      await _safetyEventRepository.resolveEvent(event.eventId, _now());
    }
  }

  void _onPossibleFall() {
    if (_phase != EmergencyPhase.idle) return;
    _phase = EmergencyPhase.confirmingFall;
    _type = SafetyEventType.fallEmergency;
    _secondsRemaining = fallConfirmationSeconds;
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
    final l10n = _strings();
    _voiceAssistanceService.speak(
      l10n.possibleFallPrompt(fallConfirmationSeconds),
      priority: SpeechPriority.emergency,
    );
    final inForeground = _isAppInForeground?.call() ?? true;
    if (!inForeground) {
      // The countdown screen opens when the notification is tapped.
      unawaited(
        _notificationService
            ?.showSafetyAlert(
              id: NotificationService.possibleFallAlertId,
              title: l10n.possibleFallTitle,
              body: l10n.possibleFallPrompt(fallConfirmationSeconds),
            )
            .catchError((Object e) => debugPrint('Fall prompt failed: $e')),
      );
    }
  }

  void _clearFallPrompt() => unawaited(
    _notificationService
        ?.cancel(NotificationService.possibleFallAlertId)
        .catchError((Object e) => debugPrint('Fall prompt not cleared: $e')),
  );

  void _tick() {
    if (_phase != EmergencyPhase.confirmingFall) return;
    _secondsRemaining--;
    if (_secondsRemaining > 0) {
      notifyListeners();
      return;
    }
    // No response: audible alarm, then the emergency response (FR1.8,
    // FR1.16).
    _countdown?.cancel();
    final l10n = _strings();
    unawaited(
      _alarmService.start(
        title: l10n.possibleFallTitle,
        body: l10n.fallEmergencyActivatedMessage,
      ),
    );
    unawaited(_activate(SafetyEventType.fallEmergency, 'fall_detection'));
  }

  Future<void> _activate(SafetyEventType type, String triggerSource) async {
    final userId = _elderlyUserId;
    if (userId == null) return;
    final triggeredAt = _now();
    _clearFallPrompt();
    _phase = EmergencyPhase.active;
    _type = type;
    _isProcessing = true;
    notifyListeners();

    try {
      // The contacts first: calling and SMS never wait for anything else.
      try {
        final emergencyContacts = (await _contactRepository.getActiveContacts(
          userId,
        )).where((c) => c.isEmergencyContact);
        if (_elderlyUserId != userId || _phase != EmergencyPhase.active) {
          return;
        }
        _emergencyContacts = [
          ...emergencyContacts.where((c) => c.isPrimary),
          ...emergencyContacts.where((c) => !c.isPrimary),
        ];
        notifyListeners();
      } catch (e) {
        debugPrint('Emergency contacts not loaded: $e');
      }
      final reading = await _readLocation();
      if (_elderlyUserId != userId || _phase != EmergencyPhase.active) return;
      _startLiveSharing(userId, reading);
      _startEscalation();
      _showMedicalCard();
      // The caregivers' alert. If it cannot be saved now, the SOS screen
      // still works (call, SMS, 999) and the save is tried again.
      final event = SafetyEvent(
        eventId: _uuid.v4(),
        elderlyUserId: userId,
        eventType: type,
        triggerSource: triggerSource,
        triggeredAt: triggeredAt,
        latitude: reading?.latitude,
        longitude: reading?.longitude,
        locationAccuracy: reading?.accuracyMetres,
        idempotencyKey:
            '$userId-${type.name}-${triggeredAt.millisecondsSinceEpoch}',
      );
      await _saveEvent(userId, event);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
    _voiceAssistanceService.speak(
      _spokenStatus(),
      priority: SpeechPriority.emergency,
    );
  }

  /// Saves the SOS event (same key on every try, so never twice); on
  /// failure tries again every [eventRetryEvery] while the SOS is on.
  Future<void> _saveEvent(String userId, SafetyEvent event) async {
    try {
      final saved = await _safetyEventRepository.recordEvent(event);
      if (_elderlyUserId != userId || _phase != EmergencyPhase.active) return;
      _eventRetry?.cancel();
      _eventRetry = null;
      _event = saved;
      _watchDeliveries(saved.eventId);
      notifyListeners();
      if (_backupsPending) unawaited(_alertBackups());
    } catch (e) {
      debugPrint('SOS event not saved yet: $e');
      if (_elderlyUserId != userId || _phase != EmergencyPhase.active) return;
      _eventRetry ??= Timer.periodic(eventRetryEvery, (_) {
        if (_phase != EmergencyPhase.active || _elderlyUserId != userId) {
          _eventRetry?.cancel();
          _eventRetry = null;
          return;
        }
        unawaited(_saveEvent(userId, event));
      });
    }
  }

  /// Brings in the backup caregivers; retried until their alerts exist.
  Future<void> _alertBackups() async {
    final event = _event;
    if (!_backupsPending || event == null) return;
    final done = await _safetyEventRepository.alertBackups(event);
    if (done) {
      _backupsPending = false;
      _backupRetry?.cancel();
      _backupRetry = null;
      return;
    }
    if (_phase != EmergencyPhase.active) return;
    _backupRetry ??= Timer.periodic(backupRetryEvery, (_) {
      if (_phase != EmergencyPhase.active || isAcknowledged) {
        _backupRetry?.cancel();
        _backupRetry = null;
        return;
      }
      unawaited(_alertBackups());
    });
  }

  /// Location is attempted only when permission and location services are
  /// already available; an emergency never waits on a permission prompt.
  Future<LocationReading?> _readLocation() async {
    try {
      switch (await _locationService.checkAccess()) {
        case LocationAccess.granted:
          break;
        case LocationAccess.serviceDisabled:
          _locationProblem = EmergencyLocationProblem.serviceDisabled;
          return null;
        case LocationAccess.denied || LocationAccess.deniedForever:
          _locationProblem = EmergencyLocationProblem.permissionMissing;
          return null;
      }
      final reading = await _locationService.currentReading().timeout(
        locationTimeLimit,
      );
      _locationProblem = null;
      return reading;
    } on Object {
      _locationProblem = EmergencyLocationProblem.unavailable;
      return null;
    }
  }

  /// The medical card and the primary contact on the lock screen until
  /// the emergency is resolved.
  void _showMedicalCard() {
    final l10n = _strings();
    final primary = primaryContact;
    final body = [
      _medicalSummary?.call() ?? '',
      if (primary != null)
        l10n.medicalContactLine(primary.name, primary.phoneNumber),
    ].where((line) => line.trim().isNotEmpty).join('\n');
    if (body.isEmpty) return;
    unawaited(
      _notificationService
          ?.showMedicalCard(title: l10n.medicalLockScreenTitle, body: body)
          .catchError((Object e) => debugPrint('Medical card: $e')),
    );
  }

  /// Every [escalateAfter] without an acknowledgement, the next step:
  /// first calling the next contact, then the emergency number. Each step
  /// is shown and spoken; calling is always the user's choice.
  void _startEscalation() {
    _escalationTimer?.cancel();
    _escalationTimer = Timer.periodic(escalateAfter, (_) => _escalate());
  }

  void _escalate() {
    if (_phase != EmergencyPhase.active || isAcknowledged) {
      _escalationTimer?.cancel();
      return;
    }
    final l10n = _strings();
    final next = nextContact;
    // First step: backup caregivers are brought in as well (retried until
    // it works; if the event is not saved yet, once it is).
    if (_escalation == EmergencyEscalation.none) {
      _backupsPending = true;
      unawaited(_alertBackups());
    }
    if (_escalation == EmergencyEscalation.none && next != null) {
      _escalation = EmergencyEscalation.callNextContact;
      notifyListeners();
      _voiceAssistanceService.speak(
        l10n.escalationCallContactSpoken(next.name),
        priority: SpeechPriority.emergency,
      );
      return;
    }
    if (_escalation != EmergencyEscalation.callEmergencyServices) {
      _escalation = EmergencyEscalation.callEmergencyServices;
      _escalationTimer?.cancel();
      notifyListeners();
      _voiceAssistanceService.speak(
        l10n.escalationCall999Spoken,
        priority: SpeechPriority.emergency,
      );
    }
  }

  /// Runs the next escalation check now (tests).
  @visibleForTesting
  void escalateNow() => _escalate();

  /// Shares [first] now and a new position every [liveInterval] until the
  /// emergency is resolved (only with location access).
  /// Without a first fix (GPS slow to start), the timer still runs, so the
  /// position is shared as soon as one arrives.
  void _startLiveSharing(String userId, LocationReading? first) {
    final repository = _liveLocations;
    if (repository == null) return;
    if (first != null) _shareLive(repository, userId, first);
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(liveInterval, (_) async {
      if (_phase != EmergencyPhase.active || _elderlyUserId != userId) return;
      try {
        final reading = await _locationService.currentReading().timeout(
          locationTimeLimit,
        );
        if (_phase == EmergencyPhase.active && _elderlyUserId == userId) {
          _shareLive(repository, userId, reading);
        }
      } on Object catch (e) {
        // The last shared position stays; the next attempt may work.
        debugPrint('Live location during emergency: $e');
      }
    });
  }

  void _shareLive(
    LiveLocationRepository repository,
    String userId,
    LocationReading reading,
  ) => unawaited(
    repository
        .share(
          LiveLocation(
            elderlyUserId: userId,
            latitude: reading.latitude,
            longitude: reading.longitude,
            accuracyMetres: reading.accuracyMetres,
            updatedAt: reading.timestamp,
          ),
          reason: LiveLocationReason.emergency,
        )
        .catchError((Object e) => debugPrint('Live location not shared: $e')),
  );

  void _stopLiveSharing() {
    _liveTimer?.cancel();
    _liveTimer = null;
    final repository = _liveLocations;
    final userId = _elderlyUserId;
    if (repository == null ||
        userId == null ||
        !repository.isSharingFor(LiveLocationReason.emergency)) {
      return;
    }
    unawaited(
      repository
          .stop(userId, _now(), reason: LiveLocationReason.emergency)
          .catchError((Object e) => debugPrint('Live location: $e')),
    );
  }

  String _spokenStatus() {
    final l10n = _strings();
    final activated = _type == SafetyEventType.fallEmergency
        ? l10n.fallEmergencyActivatedMessage
        : l10n.emergencyActivatedMessage;
    final primary = primaryContact;
    return [
      activated,
      if (_locationProblem != null) l10n.emergencyLocationUnavailable,
      if (primary != null) l10n.emergencyCallPrompt(primary.name),
    ].join(' ');
  }

  void _watchDeliveries(String eventId) {
    _deliveryRetry?.cancel();
    _deliveriesSubscription?.cancel();
    _deliveriesSubscription = _safetyEventRepository
        .watchDeliveries(eventId)
        .listen(
          (deliveries) {
            if (_event?.eventId != eventId) return;
            _deliveries = deliveries;
            _deliveryStatusKnown = true;
            if (isAcknowledged) {
              // Someone is on it: no more escalation.
              _escalationTimer?.cancel();
              _escalation = EmergencyEscalation.none;
            }
            notifyListeners();
            for (final delivery in deliveries) {
              if (delivery.isAcknowledged &&
                  _announcedAcknowledgements.add(delivery.deliveryId)) {
                // M1: never claimed before a caregiver really acknowledges.
                _voiceAssistanceService.speak(
                  _strings().alertAcknowledgedBy(delivery.caregiverName),
                  priority: SpeechPriority.emergency,
                );
              } else if (delivery.deliveryStatus == DeliveryStatus.failed &&
                  _announcedFailures.add(delivery.deliveryId)) {
                // M4 (UC-01 E1.2): displayed and spoken, with the phone call
                // as the way to reach that caregiver now.
                _voiceAssistanceService.speak(
                  _strings().alertStatusFailed(delivery.caregiverName),
                  priority: SpeechPriority.emergency,
                );
              }
            }
          },
          onError: (Object e) {
            // Usually the event is not stored in the cloud yet (the security
            // rules read it), so watching is retried for a while.
            debugPrint('Alert status unavailable: $e');
            if (_event?.eventId != eventId || _deliveryRetries >= 15) return;
            _deliveryRetries++;
            _deliveryRetry = Timer(deliveryRetryDelay, () {
              if (_event?.eventId == eventId) _watchDeliveries(eventId);
            });
          },
        );
  }

  void _resetEmergency() {
    if (_phase != EmergencyPhase.idle) {
      unawaited(
        _notificationService
            ?.cancel(NotificationService.medicalCardId)
            .catchError((Object e) => debugPrint('Medical card: $e')),
      );
    }
    _escalationTimer?.cancel();
    _escalationTimer = null;
    _escalation = EmergencyEscalation.none;
    _backupsPending = false;
    _backupRetry?.cancel();
    _backupRetry = null;
    _eventRetry?.cancel();
    _eventRetry = null;
    _deliveriesSubscription?.cancel();
    _deliveriesSubscription = null;
    _deliveryRetry?.cancel();
    _deliveryRetry = null;
    _deliveryRetries = 0;
    _deliveryStatusKnown = false;
    _deliveries = const [];
    _announcedAcknowledgements.clear();
    _announcedFailures.clear();
    _phase = EmergencyPhase.idle;
    _type = null;
    _secondsRemaining = 0;
    _isProcessing = false;
    _event = null;
    _emergencyContacts = const [];
    _locationProblem = null;
    _fallDetector.reset();
  }

  TrialCapture? _capture;

  /// `true` while a calibration trial is being recorded.
  bool get isCapturing => _capture != null;

  /// Starts recording a calibration trial (Chapter 3 §3.1.1). While
  /// recording, a detected possible fall is only noted: the countdown and
  /// emergency response do not start. Needs fall detection to be on.
  bool startCapture() {
    if (!isMonitoringFalls || _phase != EmergencyPhase.idle) return false;
    _fallDetector.reset();
    _capture = TrialCapture();
    notifyListeners();
    return true;
  }

  /// Ends the trial and returns what was measured.
  TrialCapture? stopCapture() {
    final capture = _capture;
    _capture = null;
    _fallDetector.reset();
    notifyListeners();
    return capture;
  }

  void _startMonitoring() {
    if (_accelerometerSubscription != null) return;
    _sensorsUnavailable = false;
    _fallDetector.reset();
    var lastLevelsAt = DateTime.fromMillisecondsSinceEpoch(0);
    void onSensorError(Object error) {
      debugPrint('Motion sensors unavailable: $error');
      _sensorsUnavailable = true;
      _stopMonitoring();
      notifyListeners();
    }

    _gyroscopeSubscription = _motionSensorService.gyroscope().listen((sample) {
      _lastRotation = magnitudeOf(sample);
      final capture = _capture;
      if (capture != null && _lastRotation > capture.peakRotation) {
        capture.peakRotation = _lastRotation;
      }
      if (_phase == EmergencyPhase.idle) _fallDetector.addGyroscope(sample);
    }, onError: onSensorError);
    _accelerometerSubscription = _motionSensorService.accelerometer().listen((
      sample,
    ) {
      if (_motionLevels.hasListener &&
          sample.timestamp.difference(lastLevelsAt) >=
              const Duration(milliseconds: 200)) {
        lastLevelsAt = sample.timestamp;
        _motionLevels.add((
          acceleration: magnitudeOf(sample),
          rotation: _lastRotation,
        ));
      }
      final capture = _capture;
      if (capture != null) {
        final magnitude = magnitudeOf(sample);
        if (magnitude > capture.peakAcceleration) {
          capture.peakAcceleration = magnitude;
        }
      }
      if (_phase == EmergencyPhase.idle &&
          _fallDetector.addAccelerometer(sample)) {
        if (capture != null) {
          capture.detected = true;
        } else {
          _onPossibleFall();
        }
      }
    }, onError: onSensorError);
  }

  void _stopMonitoring() {
    _capture = null;
    _accelerometerSubscription?.cancel();
    _gyroscopeSubscription?.cancel();
    _accelerometerSubscription = null;
    _gyroscopeSubscription = null;
    _lastRotation = 0;
  }

  @override
  void dispose() {
    _deliveriesSubscription?.cancel();
    _liveTimer?.cancel();
    _escalationTimer?.cancel();
    _deliveryRetry?.cancel();
    _stopMonitoring();
    _countdown?.cancel();
    unawaited(_alarmService.stop());
    _motionLevels.close();
    super.dispose();
  }
}
