import 'dart:convert';
import 'dart:typed_data';

/// What a message carries besides (or instead of) its text.
enum AttachmentType { image, file, audio }

/// `ChatMessage` entity (shared; Heng Siang Lun Chapter 4, Table 4.2.2.1):
/// one message between an elderly user and a linked caregiver or family
/// member. Stored at `caregiver_links/{linkId}/chat_messages/{messageId}`,
/// so only the two people of a caregiver link can read it, and only an
/// accepted link can send.
class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.linkId,
    required this.senderUserId,
    required this.senderName,
    required this.receiverUserId,
    required this.messageText,
    required this.sentAt,
    this.isRead = false,
    this.readAt,
    this.viaVoice = false,
    this.attachmentType,
    this.attachmentName,
    this.attachmentData,
    this.attachmentSize,
    this.audioDurationMs,
    this.isPending = false,
    this.replyToId,
    this.replyToSender,
    this.replyToText,
    this.forwarded = false,
    this.deleted = false,
    this.reactions = const {},
  });

  factory ChatMessage.fromMap(
    Map<String, dynamic> map, {
    bool isPending = false,
  }) => ChatMessage(
    messageId: map['messageId'] as String,
    linkId: map['linkId'] as String,
    senderUserId: map['senderUserId'] as String,
    senderName: map['senderName'] as String? ?? '',
    receiverUserId: map['receiverUserId'] as String,
    messageText: map['messageText'] as String? ?? '',
    sentAt: DateTime.tryParse(map['sentAt'] as String? ?? '') ?? DateTime(2000),
    isRead: map['isRead'] as bool? ?? false,
    readAt: DateTime.tryParse(map['readAt'] as String? ?? ''),
    viaVoice: map['viaVoice'] as bool? ?? false,
    attachmentType: switch (map['attachmentType']) {
      'image' => AttachmentType.image,
      'file' => AttachmentType.file,
      'audio' => AttachmentType.audio,
      _ => null,
    },
    attachmentName: map['attachmentName'] as String?,
    attachmentData: map['attachmentData'] as String?,
    attachmentSize: (map['attachmentSize'] as num?)?.toInt(),
    audioDurationMs: (map['audioDurationMs'] as num?)?.toInt(),
    isPending: isPending,
    replyToId: map['replyToId'] as String?,
    replyToSender: map['replyToSender'] as String?,
    replyToText: map['replyToText'] as String?,
    forwarded: map['forwarded'] as bool? ?? false,
    deleted: map['deleted'] as bool? ?? false,
    reactions: {
      if (map['reactions'] case final Map<dynamic, dynamic> reactions)
        for (final entry in reactions.entries)
          if (entry.value case final String emoji when emoji.isNotEmpty)
            entry.key.toString(): emoji,
    },
  );

  final String messageId;

  /// The caregiver link (`{elderlyUserId}_{caregiverUserId}`) the
  /// conversation belongs to.
  final String linkId;
  final String senderUserId;
  final String senderName;
  final String receiverUserId;
  final String messageText;
  final DateTime sentAt;
  final bool isRead;
  final DateTime? readAt;

  /// Sent on this phone but not on the server yet (no internet); shown
  /// with a clock until it uploads. Not stored.
  final bool isPending;

  /// Dictated with Speech-to-Text (Figure 4.5.9).
  final bool viaVoice;

  /// A photo, file or voice recording sent with the message (stored as text
  /// in the message, so no file storage service is needed).
  final AttachmentType? attachmentType;
  final String? attachmentName;

  /// The attachment's bytes, Base64-encoded.
  final String? attachmentData;

  /// Size of the attachment in bytes.
  final int? attachmentSize;

  /// Length of a voice message, in milliseconds.
  final int? audioDurationMs;

  /// The message this one answers (a quote shown above it), as in
  /// familiar chat apps.
  final String? replyToId;
  final String? replyToSender;
  final String? replyToText;

  /// Passed on from another conversation.
  final bool forwarded;

  /// Deleted for everyone by its sender: only a note stays.
  final bool deleted;

  /// Emoji reactions, by user id.
  final Map<String, String> reactions;

  bool get isReply => replyToId != null;

  bool get isPhoto => attachmentType == AttachmentType.image;
  bool get isFile => attachmentType == AttachmentType.file;
  bool get isVoice => attachmentType == AttachmentType.audio;

  /// Length of a voice message (zero when unknown).
  Duration get audioDuration => Duration(milliseconds: audioDurationMs ?? 0);

  /// The attachment's bytes (`null` without one, or if it is damaged).
  Uint8List? get attachmentBytes {
    final data = attachmentData;
    if (data == null) return null;
    try {
      return base64Decode(data);
    } catch (_) {
      return null;
    }
  }

  /// `sent` until the receiver opens it, then `read`.
  String get deliveryStatus => isRead ? 'read' : 'sent';

  Map<String, dynamic> toMap() => {
    'messageId': messageId,
    'linkId': linkId,
    'senderUserId': senderUserId,
    'senderName': senderName,
    'receiverUserId': receiverUserId,
    'messageText': messageText,
    'sentAt': sentAt.toIso8601String(),
    'deliveryStatus': deliveryStatus,
    'isRead': isRead,
    'readAt': readAt?.toIso8601String(),
    'viaVoice': viaVoice,
    if (attachmentType != null) ...{
      'attachmentType': attachmentType!.name,
      'attachmentName': attachmentName,
      'attachmentData': attachmentData,
      'attachmentSize': attachmentSize,
      if (audioDurationMs != null) 'audioDurationMs': audioDurationMs,
    },
    if (replyToId != null) ...{
      'replyToId': replyToId,
      'replyToSender': replyToSender,
      'replyToText': replyToText,
    },
    if (forwarded) 'forwarded': true,
  };
}
