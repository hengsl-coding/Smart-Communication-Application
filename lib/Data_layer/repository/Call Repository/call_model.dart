/// Where a call is: ringing → accepted (answered) → ended, or ringing →
/// declined (refused) / missed (no answer, or the caller gave up).
/// [failed]: the callee tried to answer but the call could not be set up
/// (the caller is told at once, not after the ring time).
enum CallStatus { ringing, accepted, declined, ended, missed, failed }

/// One voice or video call between the two people of a caregiver link.
/// Stored at `caregiver_links/{linkId}/calls/{callId}`, next to the
/// conversation, so only those two can see it; it also lets the phones
/// exchange the WebRTC offer and answer, and stays as the call history.
class CallRecord {
  const CallRecord({
    required this.callId,
    required this.linkId,
    required this.callerUserId,
    required this.callerName,
    required this.calleeUserId,
    required this.video,
    required this.status,
    required this.createdAt,
    this.answeredAt,
    this.endedAt,
    this.talkSeconds,
    this.offer,
    this.answer,
  });

  factory CallRecord.fromMap(Map<String, dynamic> map) => CallRecord(
    callId: map['callId'] as String,
    linkId: map['linkId'] as String,
    callerUserId: map['callerUserId'] as String,
    callerName: map['callerName'] as String? ?? '',
    calleeUserId: map['calleeUserId'] as String,
    video: map['video'] as bool? ?? false,
    status: CallStatus.values.asNameMap()[map['status']] ?? CallStatus.missed,
    createdAt:
        DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime(2000),
    answeredAt: DateTime.tryParse(map['answeredAt'] as String? ?? ''),
    endedAt: DateTime.tryParse(map['endedAt'] as String? ?? ''),
    talkSeconds: (map['talkSeconds'] as num?)?.toInt(),
    offer: _description(map['offer']),
    answer: _description(map['answer']),
  );

  static Map<String, dynamic>? _description(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  /// How long a call rings before it counts as not answered.
  static const Duration ringTimeout = Duration(seconds: 45);

  final String callId;
  final String linkId;
  final String callerUserId;
  final String callerName;
  final String calleeUserId;

  /// `true` for a video call, `false` for a voice call (either person
  /// can switch during the call).
  final bool video;
  final CallStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;

  /// How long the two people talked, measured by the phone that hung up.
  final int? talkSeconds;

  /// The caller's and the callee's WebRTC descriptions.
  final Map<String, dynamic>? offer;
  final Map<String, dynamic>? answer;

  bool get wasAnswered => answeredAt != null;

  Duration? get talkTime =>
      talkSeconds == null ? null : Duration(seconds: talkSeconds!);

  /// Still ringing at [now]. A record left "ringing" (for example the
  /// caller's phone lost its connection) stops counting after the ring
  /// time; a little leeway allows for the two phones' clocks differing.
  bool isRingingAt(DateTime now) =>
      status == CallStatus.ringing &&
      now.difference(createdAt) < ringTimeout + const Duration(seconds: 15);

  Map<String, dynamic> toMap() => {
    'callId': callId,
    'linkId': linkId,
    'callerUserId': callerUserId,
    'callerName': callerName,
    'calleeUserId': calleeUserId,
    'video': video,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'answeredAt': answeredAt?.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'talkSeconds': talkSeconds,
    'offer': offer,
    'answer': answer,
  };
}
