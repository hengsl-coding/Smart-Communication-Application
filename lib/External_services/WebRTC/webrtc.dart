import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

export 'package:flutter_webrtc/flutter_webrtc.dart'
    show RTCVideoRenderer, RTCVideoView, RTCVideoViewObjectFit;

/// How the connection between the two phones is doing.
enum CallLinkState { connecting, connected, interrupted, failed }

/// Gateway to the camera, the microphone and a WebRTC connection between
/// two phones (flutter_webrtc), one call at a time. The phones find each
/// other through Google's public STUN servers; the offer, answer and
/// network routes ("candidates") travel through Firestore.
class CallMediaExternal {
  static const Map<String, dynamic> _configuration = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ],
      },
    ],
    'sdpSemantics': 'unified-plan',
  };

  RTCPeerConnection? _peer;
  MediaStream? _local;

  /// The other person's picture when their video arrives without a stream
  /// (they turned their camera on during a voice call).
  MediaStream? _remoteFallback;

  static const Map<String, dynamic> _camera = {
    'facingMode': 'user',
    'width': {'ideal': 640},
    'height': {'ideal': 480},
    'frameRate': {'ideal': 24},
  };
  bool _remoteSet = false;
  final List<RTCIceCandidate> _early = [];

  // Kept for the life of the app; only their picture changes per call.
  RTCVideoRenderer? _localView;
  RTCVideoRenderer? _remoteView;

  /// Calls work on Android and iOS phones.
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// This phone's camera picture (video calls).
  RTCVideoRenderer? get localView => _localView;

  /// The other person's picture (video calls).
  RTCVideoRenderer? get remoteView => _remoteView;

  /// Starts the microphone (and the front camera for [video]) and prepares
  /// the connection. [onCandidate] receives each network route found, to
  /// pass to the other phone; [onState] the connection's progress.
  Future<void> open({
    required bool video,
    required void Function(Map<String, dynamic> candidate) onCandidate,
    required void Function(CallLinkState state) onState,
  }) async {
    await close();
    final localView = _localView ??= RTCVideoRenderer();
    final remoteView = _remoteView ??= RTCVideoRenderer();
    if (localView.textureId == null) await localView.initialize();
    if (remoteView.textureId == null) await remoteView.initialize();

    final local = await navigator.mediaDevices.getUserMedia({
      'audio': {'echoCancellation': true, 'noiseSuppression': true},
      'video': video ? _camera : false,
    });
    _local = local;
    if (video) localView.srcObject = local;

    final peer = await createPeerConnection(_configuration);
    _peer = peer;
    for (final track in local.getTracks()) {
      await peer.addTrack(track, local);
    }
    peer.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      onCandidate({
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    };
    peer.onTrack = (event) async {
      if (event.streams.isNotEmpty) {
        // Their video's stream wins over an audio-only one.
        if (event.track.kind == 'video' || remoteView.srcObject == null) {
          remoteView.srcObject = event.streams.first;
        }
        return;
      }
      if (event.track.kind != 'video') return;
      final fallback = _remoteFallback ??= await createLocalMediaStream(
        'remote',
      );
      await fallback.addTrack(event.track, addToNative: true);
      remoteView.srcObject = fallback;
    };
    peer.onIceConnectionState = (state) {
      switch (state) {
        case RTCIceConnectionState.RTCIceConnectionStateChecking:
          onState(CallLinkState.connecting);
        case RTCIceConnectionState.RTCIceConnectionStateConnected:
        case RTCIceConnectionState.RTCIceConnectionStateCompleted:
          onState(CallLinkState.connected);
        case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
          onState(CallLinkState.interrupted);
        case RTCIceConnectionState.RTCIceConnectionStateFailed:
          onState(CallLinkState.failed);
        default:
          break;
      }
    };
    await setSpeakerOn(video);
  }

  /// The caller's offer: what this phone can send and receive.
  ///
  /// A voice call still makes room for video, so either phone can turn its
  /// camera on later without setting the call up again.
  Future<Map<String, dynamic>> createOffer() async {
    final peer = _peer!;
    if (await _videoTransceiver() == null) {
      await peer.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(
          direction: TransceiverDirection.SendRecv,
          streams: [?_local],
        ),
      );
    }
    final offer = await peer.createOffer();
    await _peer!.setLocalDescription(offer);
    return {'sdp': offer.sdp, 'type': offer.type};
  }

  /// The answer to the caller's [offer].
  Future<Map<String, dynamic>> answer(Map<String, dynamic> offer) async {
    await _setRemote(offer);
    // A voice call: this phone may also send video later.
    final video = await _videoTransceiver();
    if (video != null && video.sender.track == null) {
      await video.setDirection(TransceiverDirection.SendRecv);
    }
    final answer = await _peer!.createAnswer();
    await _peer!.setLocalDescription(answer);
    return {'sdp': answer.sdp, 'type': answer.type};
  }

  /// The other phone's [answer] to this phone's offer.
  Future<void> setAnswer(Map<String, dynamic> answer) => _setRemote(answer);

  Future<void> _setRemote(Map<String, dynamic> description) async {
    await _peer!.setRemoteDescription(
      RTCSessionDescription(
        description['sdp'] as String?,
        description['type'] as String?,
      ),
    );
    _remoteSet = true;
    for (final candidate in _early) {
      await _peer?.addCandidate(candidate);
    }
    _early.clear();
  }

  /// A network route found by the other phone.
  Future<void> addCandidate(Map<String, dynamic> candidate) async {
    final route = RTCIceCandidate(
      candidate['candidate'] as String?,
      candidate['sdpMid'] as String?,
      (candidate['sdpMLineIndex'] as num?)?.toInt(),
    );
    // Routes can arrive before the offer or answer; keep them until then.
    if (!_remoteSet) {
      _early.add(route);
      return;
    }
    await _peer?.addCandidate(route);
  }

  void setMicrophoneOn(bool on) {
    for (final track
        in _local?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      track.enabled = on;
    }
  }

  void setCameraOn(bool on) {
    for (final track
        in _local?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      track.enabled = on;
    }
  }

  /// Turns this phone's camera on or off during the call (voice ↔ video),
  /// through the room for video made when the call was set up.
  Future<void> setVideo(bool on) async {
    final local = _local;
    final video = await _videoTransceiver();
    if (local == null || video == null) return;
    if (on) {
      if (local.getVideoTracks().isEmpty) {
        final camera = await navigator.mediaDevices.getUserMedia({
          'audio': false,
          'video': _camera,
        });
        final track = camera.getVideoTracks().first;
        await local.addTrack(track);
        await video.sender.replaceTrack(track);
      }
      setCameraOn(true);
      _localView?.srcObject = local;
    } else {
      await video.sender.replaceTrack(null);
      for (final track in local.getVideoTracks()) {
        await local.removeTrack(track);
        await track.stop();
      }
      _localView?.srcObject = null;
    }
  }

  /// The call's video channel, if there is one.
  Future<RTCRtpTransceiver?> _videoTransceiver() async {
    final peer = _peer;
    if (peer == null) return null;
    for (final transceiver in await peer.getTransceivers()) {
      if (transceiver.receiver.track?.kind == 'video' ||
          transceiver.sender.track?.kind == 'video') {
        return transceiver;
      }
    }
    return null;
  }

  Future<void> switchCamera() async {
    final tracks = _local?.getVideoTracks() ?? const <MediaStreamTrack>[];
    if (tracks.isNotEmpty) await Helper.switchCamera(tracks.first);
  }

  Future<void> setSpeakerOn(bool on) => Helper.setSpeakerphoneOn(on);

  /// Ends the call on this phone: camera, microphone and connection.
  Future<void> close() async {
    final peer = _peer;
    final local = _local;
    final fallback = _remoteFallback;
    _peer = null;
    _local = null;
    _remoteFallback = null;
    _remoteSet = false;
    _early.clear();
    _localView?.srcObject = null;
    _remoteView?.srcObject = null;
    for (final track in local?.getTracks() ?? const <MediaStreamTrack>[]) {
      await track.stop();
    }
    await local?.dispose();
    await fallback?.dispose();
    await peer?.close();
  }
}
