import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Call Repository/call.dart';
import '../../../Data_layer/service/Call Service/call.dart';
import '../../../Data_layer/service/Permission Service/permission.dart';
import '../Messaging ViewModel/messaging_viewmodel.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

export '../../../Data_layer/repository/Call Repository/call.dart';
export '../../../Data_layer/service/Call Service/call.dart'
    show RTCVideoRenderer, RTCVideoView, RTCVideoViewObjectFit;

/// Where the call screen is.
enum CallPhase {
  /// No call.
  idle,

  /// This phone is calling and waiting for an answer.
  outgoing,

  /// A call is coming in and the phone rings.
  incoming,

  /// Answered; the two phones are connecting.
  connecting,

  /// Talking.
  connected,

  /// Just finished: the screen says why for a moment, then closes.
  ended,
}

/// Result of placing or answering a call.
enum CallStartResult { started, busy, permissionDenied, unavailable, failed }

/// Why a call finished, as shown on the call screen.
enum CallEndReason { ended, declined, noAnswer, missed, failed }

/// Voice and video calls with the people the user is linked to, like
/// familiar chat apps. One call at a time, app-wide: it rings when a call
/// comes in while the app is open (in front or recently in the
/// background), and keeps the call going on any screen.
class CallViewModel extends ChangeNotifier {
  CallViewModel({
    required this._messaging,
    required this._calls,
    required this._service,
    required this._permissions,
    required this._voice,
    this._phoneCall,
    this._now = DateTime.now,
    this._endedDelay = const Duration(seconds: 2),
    this._interruptedLimit = const Duration(seconds: 15),
  }) {
    _messaging.addListener(_syncLinks);
    _syncLinks();
  }

  final MessagingViewModel _messaging;

  /// Opens the phone dialler with a number ("Call by phone instead").
  final Future<bool> Function(String phoneNumber)? _phoneCall;

  /// The number to offer by phone if this call is not answered.
  String? _fallbackPhone;
  bool _offerPhone = false;

  /// How long an unanswered call stays on screen with "Call by phone".
  static const Duration phoneOfferFor = Duration(seconds: 12);

  /// An emergency call (from the SOS screen) rings this long, not
  /// [CallRecord.ringTimeout]: help should not wait.
  static const Duration emergencyRingTimeout = Duration(seconds: 25);

  /// After an unanswered emergency call, the phone line is dialled by
  /// itself this soon (the screen says so meanwhile).
  static const Duration emergencyPhoneAfter = Duration(seconds: 3);

  /// This call was placed from the SOS screen.
  bool _emergency = false;

  /// An emergency call was not answered: the phone line opens by itself.
  bool get switchingToPhone => offersPhoneCall && _emergency && !_phoneFailed;

  /// The call was not answered or failed: "Call by phone instead".
  bool get offersPhoneCall => _phase == CallPhase.ended && _offerPhone;

  /// The phone app did not open: the screen keeps the number and "Try
  /// again" (an elderly user must not lose the way to call for help).
  bool _phoneFailed = false;
  bool get phoneCallFailed => offersPhoneCall && _phoneFailed;

  /// The number "Call by phone" dials, shown if the phone app fails.
  String? get fallbackPhone => _fallbackPhone;

  /// Calls the same person by phone. The call screen closes once the
  /// phone app opened; if it did not, it stays with the number and a
  /// "Try again" button.
  Future<void> callByPhone() async {
    final phone = _fallbackPhone;
    final dial = _phoneCall;
    if (phone == null || dial == null) {
      _clear();
      if (!_disposed) notifyListeners();
      return;
    }
    // Not closed by its timer while the phone app is opening.
    _endedTimer?.cancel();
    _endedTimer = null;
    var opened = false;
    try {
      opened = await dial(phone);
    } catch (e) {
      debugPrint('Phone app not opened: $e');
    }
    // Another call meanwhile: leave it alone.
    if (_phase != CallPhase.ended || _fallbackPhone != phone) return;
    if (opened) {
      _clear();
    } else {
      _phoneFailed = true;
    }
    if (!_disposed) notifyListeners();
  }

  /// Closes the ended call screen now.
  void closeEnded() {
    if (_phase != CallPhase.ended) return;
    _clear();
    if (!_disposed) notifyListeners();
  }

  /// `null` without Firebase (on-device mode): no calls.
  final CallRepository? _calls;
  final CallService _service;
  final PermissionService _permissions;
  final VoiceAssistanceViewModel _voice;
  final DateTime Function() _now;
  final Duration _endedDelay;
  final Duration _interruptedLimit;

  CallPhase _phase = CallPhase.idle;
  Conversation? _conversation;
  ({String linkId, String callId})? _ids;
  CallRecord? _call;
  bool _isCaller = false;
  bool _video = false;
  bool _micOn = true;
  bool _speakerOn = false;
  bool _cameraOn = true;
  bool _frontCamera = true;
  bool _answerApplied = false;

  /// This phone answered and its answer is stored (the call is accepted).
  bool _answerSent = false;

  /// This phone's camera has been started for the call.
  bool _cameraStarted = false;

  /// Turning the camera on or off is in progress.
  bool _switching = false;

  /// The other person switched voice ↔ video (shown on the call screen).
  bool _switchedByOther = false;
  DateTime? _connectedAt;
  Duration _talkTime = Duration.zero;
  CallEndReason? _endReason;

  Timer? _ringTimer;
  Timer? _clockTimer;
  Timer? _interruptedTimer;
  Timer? _endedTimer;
  StreamSubscription<CallRecord?>? _callSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _candidateSubscription;
  final Set<String> _appliedCandidates = {};

  /// Incoming calls already shown (or refused while busy).
  final Set<String> _handled = {};
  String? _userId;
  final Map<String, StreamSubscription<List<CallRecord>>> _incoming = {};
  bool _disposed = false;

  bool get isAvailable => _calls != null && _service.isSupported;
  CallPhase get phase => _phase;

  /// A call screen is showing.
  bool get isActive => _phase != CallPhase.idle;

  /// The microphone is in use for a call (voice commands pause).
  bool get usesMicrophone =>
      _phase == CallPhase.outgoing ||
      _phase == CallPhase.connecting ||
      _phase == CallPhase.connected;
  bool get isVideo => _video;
  bool get isCaller => _isCaller;

  /// The call has been placed (the other phone is ringing).
  bool get isRinging => _isCaller && _call != null;
  String get otherName => _conversation?.otherName ?? '';
  String get otherUserId => _conversation?.otherUserId ?? '';
  bool get isMicrophoneOn => _micOn;
  bool get isSpeakerOn => _speakerOn;
  bool get isCameraOn => _cameraOn;
  bool get isFrontCamera => _frontCamera;

  /// Voice ↔ video can be switched now: while talking, or by the caller
  /// while it rings (the other phone then rings as a video call).
  bool get canSwitchMode =>
      _call != null &&
      !_switching &&
      (_phase == CallPhase.connected ||
          _phase == CallPhase.connecting ||
          (_phase == CallPhase.outgoing && _isCaller));

  /// The other person made the last switch between voice and video.
  bool get switchedByOther => _switchedByOther;
  CallEndReason? get endReason => _endReason;
  RTCVideoRenderer? get localView => _service.localView;
  RTCVideoRenderer? get remoteView => _service.remoteView;

  /// How long the two people have talked.
  Duration get talkTime {
    final since = _connectedAt;
    return since == null ? _talkTime : _now().difference(since);
  }

  // ---------------------------------------------------------------------
  // Listening for calls on every accepted link.

  void _syncLinks() {
    final userId = _messaging.userId;
    if (userId != _userId) {
      _userId = userId;
      _stopListening();
      // Signed out (or another account): no call carries on.
      if (_phase != CallPhase.idle) _finish(CallEndReason.ended, quiet: true);
    }
    final calls = _calls;
    if (calls == null || userId == null) return;
    final links = {for (final c in _messaging.conversations) c.link.linkId: c};
    for (final id in _incoming.keys.toList()) {
      if (!links.containsKey(id)) _incoming.remove(id)?.cancel();
    }
    for (final id in links.keys) {
      _incoming[id] ??= calls
          .watchIncoming(id, userId)
          .listen(
            (records) => _onIncoming(id, records),
            onError: (Object e) => debugPrint('Calls on $id unavailable: $e'),
          );
    }
  }

  void _stopListening() {
    for (final subscription in _incoming.values) {
      subscription.cancel();
    }
    _incoming.clear();
  }

  void _onIncoming(String linkId, List<CallRecord> records) {
    final now = _now();
    for (final record in records) {
      if (!record.isRingingAt(now) || _handled.contains(record.callId)) {
        continue;
      }
      _handled.add(record.callId);
      if (_phase == CallPhase.ended) _clear();
      if (_phase != CallPhase.idle) {
        // Already on a call: the caller hears that it was refused.
        unawaited(_safely(() => _calls!.decline(record)));
        continue;
      }
      final conversation = _messaging.conversations
          .where((c) => c.link.linkId == linkId)
          .firstOrNull;
      if (conversation == null) continue;
      _ring(conversation, record);
    }
  }

  void _ring(Conversation conversation, CallRecord record) {
    _clear();
    _conversation = conversation;
    _ids = (linkId: record.linkId, callId: record.callId);
    _call = record;
    _isCaller = false;
    _video = record.video;
    _speakerOn = record.video;
    _cameraOn = record.video;
    _phase = CallPhase.incoming;
    unawaited(_voice.stop());
    unawaited(_service.startRinging());
    _watchCall();
    // Stops ringing if the caller's phone never says it gave up.
    final rang = _now().difference(record.createdAt);
    final left = CallRecord.ringTimeout + const Duration(seconds: 5) - rang;
    _ringTimer = Timer(left.isNegative ? Duration.zero : left, () {
      if (_phase == CallPhase.incoming) _finish(CallEndReason.missed);
    });
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Placing, answering and ending a call.

  /// Calls the other person of [conversation].
  ///
  /// [fallbackPhone]: offered as "Call by phone instead" if nobody
  /// answers or the call fails.
  ///
  /// [emergency]: placed from the SOS screen. It rings for
  /// [emergencyRingTimeout], and when nobody answers, the call is declined
  /// or it cannot connect, the phone line to [fallbackPhone] opens by
  /// itself.
  Future<CallStartResult> startCall(
    Conversation conversation, {
    required bool video,
    String? fallbackPhone,
    bool emergency = false,
  }) async {
    final calls = _calls;
    final userId = _messaging.userId;
    if (calls == null || userId == null || !_service.isSupported) {
      return CallStartResult.unavailable;
    }
    if (!conversation.link.isAccepted) return CallStartResult.unavailable;
    if (_phase == CallPhase.ended) _clear();
    if (_phase != CallPhase.idle) return CallStartResult.busy;
    if (!await _permit(video: video)) return CallStartResult.permissionDenied;
    if (_phase == CallPhase.ended) _clear();
    if (_phase != CallPhase.idle) return CallStartResult.busy;

    _clear();
    final callId = calls.newCallId();
    _conversation = conversation;
    _ids = (linkId: conversation.link.linkId, callId: callId);
    _isCaller = true;
    _emergency = emergency;
    _fallbackPhone = fallbackPhone;
    _video = video;
    _speakerOn = video;
    _cameraOn = video;
    _cameraStarted = video;
    _phase = CallPhase.outgoing;
    notifyListeners();
    await _voice.stop();
    try {
      await _service.open(
        video: video,
        onCandidate: _sendCandidate,
        onState: _onLinkState,
      );
      final offer = await _service.createOffer();
      if (!_stillCalling(callId)) {
        await _service.close();
        return CallStartResult.started;
      }
      _watchCandidates();
      final record = await calls.start(
        conversation.link,
        callId: callId,
        callerUserId: userId,
        callerName: _messaging.userName,
        video: video,
        offer: offer,
      );
      if (!_stillCalling(callId)) {
        // Hung up while it was being placed.
        await _safely(() => calls.cancel(record));
        return CallStartResult.started;
      }
      _call = record;
      _watchCall();
      _ringTimer = Timer(
        emergency ? emergencyRingTimeout : CallRecord.ringTimeout,
        () {
          if (_phase == CallPhase.outgoing) {
            unawaited(_safely(() => calls.cancel(record)));
            _finish(CallEndReason.noAnswer);
          }
        },
      );
      notifyListeners();
      return CallStartResult.started;
    } catch (e) {
      debugPrint('Call not placed: $e');
      if (_stillCalling(callId)) _finish(CallEndReason.failed);
      return CallStartResult.failed;
    }
  }

  bool _stillCalling(String callId) =>
      _phase == CallPhase.outgoing && _ids?.callId == callId;

  /// Answers the ringing call.
  Future<CallStartResult> accept() async {
    final call = _call;
    final calls = _calls;
    if (_phase != CallPhase.incoming || call == null || calls == null) {
      return CallStartResult.failed;
    }
    final offer = call.offer;
    if (offer == null) return CallStartResult.failed;
    await _service.stopRinging();
    if (!await _permit(video: call.video)) {
      return CallStartResult.permissionDenied;
    }
    if (_phase != CallPhase.incoming || _call?.callId != call.callId) {
      return CallStartResult.failed;
    }
    _ringTimer?.cancel();
    _phase = CallPhase.connecting;
    _cameraStarted = call.video;
    notifyListeners();
    try {
      await _service.open(
        video: call.video,
        onCandidate: _sendCandidate,
        onState: _onLinkState,
      );
      if (!_isCurrent(call)) {
        await _service.close();
        return CallStartResult.failed;
      }
      _watchCandidates();
      final answer = await _service.answer(offer);
      // Hung up while the answer was being made: it is not sent.
      if (!_isCurrent(call)) return CallStartResult.failed;
      await calls.accept(call, answer);
      _answerSent = true;
      // Hung up while it was being sent: the call, now accepted, is ended.
      if (!_isCurrent(call)) {
        await _safely(() => calls.end(call, Duration.zero));
        return CallStartResult.failed;
      }
      return CallStartResult.started;
    } catch (e) {
      debugPrint('Call not answered: $e');
      // Ends it on both phones: the caller stops ringing at once.
      if (_isCurrent(call)) _fail();
      return CallStartResult.failed;
    }
  }

  bool _isCurrent(CallRecord call) =>
      _call?.callId == call.callId &&
      (_phase == CallPhase.connecting || _phase == CallPhase.connected);

  /// Refuses the ringing call.
  Future<void> decline() async {
    final call = _call;
    if (_phase != CallPhase.incoming || call == null) return;
    _finish(CallEndReason.declined, quiet: true);
    await _safely(() => _calls!.decline(call));
  }

  /// The red button: cancels, refuses or ends the call.
  Future<void> hangUp() async {
    final call = _call;
    final calls = _calls;
    switch (_phase) {
      case CallPhase.idle:
      case CallPhase.ended:
        return;
      case CallPhase.incoming:
        return decline();
      case CallPhase.outgoing:
        _finish(CallEndReason.ended);
        if (call != null && calls != null) {
          await _safely(() => calls.cancel(call));
        }
      case CallPhase.connecting:
      case CallPhase.connected:
        final talked = talkTime;
        // This phone tapped Accept but its answer is not stored yet: the
        // call is still ringing for the caller, so it is declined (an
        // answer still on its way is then refused, or ended by accept()).
        final declining = !_isCaller && !_answerSent;
        _finish(CallEndReason.ended);
        if (call != null && calls != null) {
          await _safely(
            () => declining ? calls.decline(call) : calls.end(call, talked),
          );
        }
    }
  }

  // ---------------------------------------------------------------------
  // During the call.

  void toggleMicrophone() {
    if (!usesMicrophone) return;
    _micOn = !_micOn;
    _service.setMicrophoneOn(_micOn);
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    if (!usesMicrophone) return;
    _speakerOn = !_speakerOn;
    notifyListeners();
    await _safely(() => _service.setSpeakerOn(_speakerOn));
  }

  void toggleCamera() {
    if (!_video || !usesMicrophone || _switching) return;
    if (!_cameraStarted) {
      // Video was switched on by the other person without the camera
      // being allowed: ask again, then start it.
      unawaited(_startCamera());
      return;
    }
    _cameraOn = !_cameraOn;
    _service.setCameraOn(_cameraOn);
    notifyListeners();
  }

  Future<void> _startCamera() async {
    if (!await _permissions.request(AppPermission.camera)) return;
    if (!_video || _phase != CallPhase.connected) return;
    await _applyMode(true);
  }

  /// The last voice ↔ video switch could not be saved (not the camera
  /// permission): the screen says to check the internet.
  bool _switchFailed = false;
  bool get switchFailed => _switchFailed;

  /// Switches the call to video ([video]) or back to voice, on both
  /// phones. `false` if it cannot now, the camera is not allowed, or the
  /// change could not be saved for the other phone (then nothing changes
  /// here either, so both phones stay in the same mode).
  Future<bool> setVideo(bool video) async {
    final call = _call;
    final calls = _calls;
    _switchFailed = false;
    if (!canSwitchMode || call == null || calls == null) return false;
    if (video == _video) return true;
    if (video && !await _permissions.request(AppPermission.camera)) {
      return false;
    }
    if (!canSwitchMode || _call?.callId != call.callId) return false;
    _switching = true;
    try {
      await calls.setVideo(call, video);
    } catch (e) {
      debugPrint('Call mode not switched: $e');
      _switching = false;
      _switchFailed = true;
      if (!_disposed) notifyListeners();
      return false;
    }
    if (_call?.callId != call.callId) return false;
    _switchedByOther = false;
    await _applyMode(video);
    return true;
  }

  /// Turns this phone's camera (and speaker) on for video, off for voice.
  Future<void> _applyMode(bool video, {bool camera = true}) async {
    _switching = true;
    _video = video;
    _cameraOn = video && camera;
    _speakerOn = video;
    notifyListeners();
    if (video && camera) {
      await _safely(() => _service.setVideo(true));
      _cameraStarted = true;
    } else if (!video && _cameraStarted) {
      await _safely(() => _service.setVideo(false));
      _cameraStarted = false;
    }
    await _safely(() => _service.setSpeakerOn(video));
    _switching = false;
    if (!_disposed) notifyListeners();
  }

  /// The other phone switched voice ↔ video: this one follows. Its camera
  /// starts only if the camera is allowed (the phone may ask).
  Future<void> _followMode(bool video) async {
    _switchedByOther = true;
    if (!video) return _applyMode(false);
    _switching = true;
    final allowed = await _permissions.request(AppPermission.camera);
    _switching = false;
    if (_phase != CallPhase.connected) return;
    await _applyMode(true, camera: allowed);
  }

  Future<void> switchCamera() async {
    if (!_video || !usesMicrophone || !_cameraOn) return;
    await _safely(_service.switchCamera);
    _frontCamera = !_frontCamera;
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // The call's record, network routes and connection.

  void _watchCall() {
    final ids = _ids;
    final calls = _calls;
    if (ids == null || calls == null) return;
    _callSubscription?.cancel();
    _callSubscription = calls
        .watch(ids.linkId, ids.callId)
        .listen(
          _onCallChanged,
          onError: (Object e) => debugPrint('Call record unavailable: $e'),
        );
  }

  void _onCallChanged(CallRecord? record) {
    if (record == null || record.callId != _ids?.callId) return;
    if (_phase == CallPhase.idle || _phase == CallPhase.ended) return;
    _call = record;
    switch (record.status) {
      case CallStatus.ringing:
        // The caller switched while it rings: "Incoming video call".
        if (!_isCaller &&
            _phase == CallPhase.incoming &&
            record.video != _video) {
          _video = record.video;
          _speakerOn = record.video;
          _cameraOn = record.video;
          notifyListeners();
        }
      case CallStatus.accepted:
        final answer = record.answer;
        if (_isCaller && !_answerApplied && answer != null) {
          _answerApplied = true;
          _ringTimer?.cancel();
          if (_phase == CallPhase.outgoing) _phase = CallPhase.connecting;
          notifyListeners();
          unawaited(_applyAnswer(answer));
        }
        // The other person switched between voice and video.
        if (_phase == CallPhase.connected &&
            !_switching &&
            record.video != _video) {
          unawaited(_followMode(record.video));
        }
      case CallStatus.declined:
        if (_isCaller) _finish(CallEndReason.declined);
      case CallStatus.failed:
        // The other phone could not set up the call it answered.
        if (_isCaller) _finish(CallEndReason.failed);
      case CallStatus.missed:
        // The caller gave up before this phone answered.
        if (!_isCaller) _finish(CallEndReason.missed);
      case CallStatus.ended:
        _finish(CallEndReason.ended);
    }
  }

  Future<void> _applyAnswer(Map<String, dynamic> answer) async {
    try {
      await _service.setAnswer(answer);
    } catch (e) {
      debugPrint('Answer not applied: $e');
      _fail();
    }
  }

  void _sendCandidate(Map<String, dynamic> candidate) {
    final ids = _ids;
    final calls = _calls;
    final userId = _userId;
    if (ids == null || calls == null || userId == null) return;
    unawaited(
      _safely(
        () => calls.addCandidate(
          ids.linkId,
          ids.callId,
          fromUserId: userId,
          candidate: candidate,
        ),
      ),
    );
  }

  void _watchCandidates() {
    final ids = _ids;
    final calls = _calls;
    if (ids == null || calls == null) return;
    _candidateSubscription?.cancel();
    _candidateSubscription = calls
        .watchCandidates(ids.linkId, ids.callId)
        .listen((candidates) {
          for (final candidate in candidates) {
            final id = candidate['candidateId'] as String?;
            if (id == null ||
                candidate['fromUserId'] == _userId ||
                !_appliedCandidates.add(id)) {
              continue;
            }
            unawaited(_safely(() => _service.addCandidate(candidate)));
          }
        }, onError: (Object e) => debugPrint('Routes unavailable: $e'));
  }

  void _onLinkState(CallLinkState state) {
    if (_disposed) return;
    switch (state) {
      case CallLinkState.connecting:
        break;
      case CallLinkState.connected:
        _interruptedTimer?.cancel();
        _interruptedTimer = null;
        if (_phase == CallPhase.outgoing || _phase == CallPhase.connecting) {
          _phase = CallPhase.connected;
          _connectedAt ??= _now();
          _clockTimer ??= Timer.periodic(
            const Duration(seconds: 1),
            (_) => notifyListeners(),
          );
          unawaited(_safely(() => _service.setSpeakerOn(_speakerOn)));
          notifyListeners();
          // Switched while this phone was still connecting: follow now.
          final record = _call;
          if (record != null && !_switching && record.video != _video) {
            unawaited(_followMode(record.video));
          }
        }
      case CallLinkState.interrupted:
        // A weak signal for a moment is normal; give it time to recover.
        _interruptedTimer ??= Timer(_interruptedLimit, _fail);
      case CallLinkState.failed:
        _fail();
    }
  }

  /// The connection could not be made or was lost.
  void _fail() {
    final call = _call;
    final calls = _calls;
    if (_phase == CallPhase.idle || _phase == CallPhase.ended) return;
    final talked = talkTime;
    final answered =
        _connectedAt != null || call?.status == CallStatus.accepted;
    _finish(CallEndReason.failed);
    if (call == null || calls == null) return;
    unawaited(
      _safely(
        () => answered
            ? calls.end(call, talked)
            : _isCaller
            ? calls.cancel(call)
            : calls.fail(call),
      ),
    );
  }

  Future<bool> _permit({required bool video}) async {
    if (!await _permissions.request(AppPermission.microphone)) return false;
    return !video || await _permissions.request(AppPermission.camera);
  }

  /// Stops everything; the screen shows [reason] briefly, unless [quiet].
  void _finish(CallEndReason reason, {bool quiet = false}) {
    if (_phase == CallPhase.idle || _phase == CallPhase.ended) return;
    final since = _connectedAt;
    if (since != null) _talkTime = _now().difference(since);
    _connectedAt = null;
    _cancelTimers();
    _callSubscription?.cancel();
    _callSubscription = null;
    _candidateSubscription?.cancel();
    _candidateSubscription = null;
    unawaited(_service.stopRinging());
    unawaited(_service.close());
    _endReason = reason;
    _phase = CallPhase.ended;
    _offerPhone =
        _isCaller &&
        _fallbackPhone != null &&
        _phoneCall != null &&
        (reason == CallEndReason.noAnswer ||
            reason == CallEndReason.failed ||
            (_emergency && reason == CallEndReason.declined));
    if (_disposed) return;
    notifyListeners();
    if (_offerPhone && _emergency) {
      // Help first: the phone line opens by itself.
      _endedTimer = Timer(emergencyPhoneAfter, () => unawaited(callByPhone()));
      return;
    }
    _endedTimer = Timer(
      quiet
          ? Duration.zero
          : _offerPhone
          ? phoneOfferFor
          : _endedDelay,
      () {
        _clear();
        if (!_disposed) notifyListeners();
      },
    );
  }

  /// Back to no call.
  void _clear() {
    _cancelTimers();
    _endedTimer?.cancel();
    _endedTimer = null;
    _phase = CallPhase.idle;
    _conversation = null;
    _ids = null;
    _offerPhone = false;
    _phoneFailed = false;
    _answerSent = false;
    _emergency = false;
    _fallbackPhone = null;
    _call = null;
    _isCaller = false;
    _video = false;
    _micOn = true;
    _speakerOn = false;
    _cameraOn = true;
    _frontCamera = true;
    _answerApplied = false;
    _cameraStarted = false;
    _switching = false;
    _switchedByOther = false;
    _connectedAt = null;
    _talkTime = Duration.zero;
    _endReason = null;
    _appliedCandidates.clear();
  }

  void _cancelTimers() {
    _ringTimer?.cancel();
    _ringTimer = null;
    _clockTimer?.cancel();
    _clockTimer = null;
    _interruptedTimer?.cancel();
    _interruptedTimer = null;
  }

  Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Call update failed: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _messaging.removeListener(_syncLinks);
    _stopListening();
    _finish(CallEndReason.ended, quiet: true);
    _endedTimer?.cancel();
    super.dispose();
  }
}
