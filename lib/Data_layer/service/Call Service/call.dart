import 'package:flutter/foundation.dart';

import '../../../External_services/Ringtone/rt.dart';
import '../../../External_services/WebRTC/webrtc.dart';

export '../../../External_services/WebRTC/webrtc.dart'
    show CallLinkState, RTCVideoRenderer, RTCVideoView, RTCVideoViewObjectFit;

/// Voice and video calls between linked people: the phone's camera,
/// microphone and connection, and the ringtone for an incoming call.
class CallService {
  CallService({required this.media, required this.ringtone});

  final CallMediaExternal media;
  final RingtoneExternal ringtone;

  bool get isSupported => media.isSupported;
  RTCVideoRenderer? get localView => media.localView;
  RTCVideoRenderer? get remoteView => media.remoteView;

  Future<void> open({
    required bool video,
    required void Function(Map<String, dynamic> candidate) onCandidate,
    required void Function(CallLinkState state) onState,
  }) => media.open(video: video, onCandidate: onCandidate, onState: onState);

  Future<Map<String, dynamic>> createOffer() => media.createOffer();

  Future<Map<String, dynamic>> answer(Map<String, dynamic> offer) =>
      media.answer(offer);

  Future<void> setAnswer(Map<String, dynamic> answer) =>
      media.setAnswer(answer);

  Future<void> addCandidate(Map<String, dynamic> candidate) =>
      media.addCandidate(candidate);

  void setMicrophoneOn(bool on) => media.setMicrophoneOn(on);
  void setCameraOn(bool on) => media.setCameraOn(on);
  Future<void> setVideo(bool on) => media.setVideo(on);
  Future<void> switchCamera() => media.switchCamera();
  Future<void> setSpeakerOn(bool on) => media.setSpeakerOn(on);

  Future<void> close() async {
    try {
      await media.close();
    } catch (e) {
      debugPrint('Call not closed cleanly: $e');
    }
  }

  /// A missing ringtone must never stop the call screen from showing.
  Future<void> startRinging() async {
    try {
      await ringtone.ring();
    } catch (e) {
      debugPrint('Ringtone unavailable: $e');
    }
  }

  Future<void> stopRinging() async {
    try {
      await ringtone.stop();
    } catch (e) {
      debugPrint('Ringtone not stopped: $e');
    }
  }
}
