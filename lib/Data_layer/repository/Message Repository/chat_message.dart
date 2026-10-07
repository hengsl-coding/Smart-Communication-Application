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
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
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

  /// Dictated with Speech-to-Text (Figure 4.5.9).
  final bool viaVoice;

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
  };
}
