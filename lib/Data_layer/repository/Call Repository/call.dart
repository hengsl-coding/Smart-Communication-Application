import 'package:uuid/uuid.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../Caregiver Link Repository/caregiver_link_model.dart';
import 'call_model.dart';

export 'call_model.dart';

/// Voice and video calls between the two people of an accepted caregiver
/// link. Firestore carries the call's set-up (offer, answer and network
/// routes) and keeps each call as history; the sound and picture go
/// directly between the two phones.
class CallRepository {
  CallRepository(
    this.cloudDatabaseService, {
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  });

  final CloudDatabaseService cloudDatabaseService;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static String _path(String linkId) => 'caregiver_links/$linkId/calls';
  static String _doc(String linkId, String callId) =>
      '${_path(linkId)}/$callId';

  /// A fresh id, known before the call is placed so the network routes
  /// found while preparing it have somewhere to go.
  String newCallId() => _uuid.v4();

  /// Rings the other person of [link].
  Future<CallRecord> start(
    CaregiverLink link, {
    required String callId,
    required String callerUserId,
    required String callerName,
    required bool video,
    required Map<String, dynamic> offer,
  }) async {
    final call = CallRecord(
      callId: callId,
      linkId: link.linkId,
      callerUserId: callerUserId,
      callerName: callerName,
      calleeUserId: callerUserId == link.elderlyUserId
          ? link.caregiverUserId
          : link.elderlyUserId,
      video: video,
      status: CallStatus.ringing,
      createdAt: _clock(),
      offer: offer,
    );
    await cloudDatabaseService.setDocument(
      _doc(link.linkId, callId),
      call.toMap(),
    );
    return call;
  }

  Stream<CallRecord?> watch(String linkId, String callId) =>
      cloudDatabaseService
          .watchDocument(_doc(linkId, callId))
          .map((data) => data == null ? null : CallRecord.fromMap(data));

  /// Calls to [userId] on [linkId] (the app shows those still ringing).
  Stream<List<CallRecord>> watchIncoming(String linkId, String userId) =>
      cloudDatabaseService
          .watchWhere(_path(linkId), 'calleeUserId', userId)
          .map((list) => [for (final data in list) CallRecord.fromMap(data)]);

  /// All calls of [linkId], oldest first (the call history in the chat).
  Stream<List<CallRecord>> watchHistory(String linkId) => cloudDatabaseService
      .watchCollection(_path(linkId))
      .map(
        (list) =>
            [for (final data in list) CallRecord.fromMap(data)]
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      );

  /// The callee answers with their WebRTC [answer].
  Future<void> accept(CallRecord call, Map<String, dynamic> answer) =>
      cloudDatabaseService.updateDocument(_doc(call.linkId, call.callId), {
        'status': CallStatus.accepted.name,
        'answer': answer,
        'answeredAt': _clock().toIso8601String(),
      });

  /// Either person switches the call to video or back to voice; the
  /// other phone follows.
  Future<void> setVideo(CallRecord call, bool video) => cloudDatabaseService
      .updateDocument(_doc(call.linkId, call.callId), {'video': video});

  /// The callee refuses (or is already on another call).
  Future<void> decline(CallRecord call) => _finish(call, CallStatus.declined);

  /// The callee answered, but the call could not be set up.
  Future<void> fail(CallRecord call) => _finish(call, CallStatus.failed);

  /// The caller gives up before it is answered.
  Future<void> cancel(CallRecord call) => _finish(call, CallStatus.missed);

  /// Either person hangs up an answered call after [talkTime].
  Future<void> end(CallRecord call, Duration talkTime) =>
      _finish(call, CallStatus.ended, talkTime: talkTime);

  Future<void> _finish(
    CallRecord call,
    CallStatus status, {
    Duration? talkTime,
  }) => cloudDatabaseService.updateDocument(_doc(call.linkId, call.callId), {
    'status': status.name,
    'endedAt': _clock().toIso8601String(),
    'talkSeconds': ?talkTime?.inSeconds,
  });

  /// Passes one network route found by [fromUserId] to the other phone.
  Future<void> addCandidate(
    String linkId,
    String callId, {
    required String fromUserId,
    required Map<String, dynamic> candidate,
  }) {
    final id = _uuid.v4();
    return cloudDatabaseService.setDocument(
      '${_doc(linkId, callId)}/candidates/$id',
      {...candidate, 'candidateId': id, 'fromUserId': fromUserId},
    );
  }

  /// Network routes of a call, from both phones.
  Stream<List<Map<String, dynamic>>> watchCandidates(
    String linkId,
    String callId,
  ) => cloudDatabaseService.watchCollection(
    '${_doc(linkId, callId)}/candidates',
  );
}
