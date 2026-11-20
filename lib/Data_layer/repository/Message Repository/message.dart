import 'dart:async';

import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../Caregiver Link Repository/caregiver_link_model.dart';
import 'chat_message.dart';

export 'chat_message.dart';

class MessageException implements Exception {
  const MessageException(this.cause);

  final Object cause;

  @override
  String toString() => 'MessageException: $cause';
}

/// In-app messages between an elderly user and their linked caregivers or
/// family members (the shared `ChatMessage` entity, `chat_messages`).
///
/// Messages need the cloud: both people must have accounts and an accepted
/// caregiver link. Firestore queues sends made while offline.
class MessageRepository {
  MessageRepository(
    this.cloudDatabaseService, {
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  });

  final CloudDatabaseService cloudDatabaseService;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static const String collection = 'chat_messages';

  /// Longest message accepted (also enforced by the security rules).
  static const int maxLength = 2000;

  /// Largest photo or file that can be sent (also enforced by the security
  /// rules). It is stored inside the message, which Firestore limits to
  /// 1 MiB; larger files would need Firebase Storage (Blaze plan).
  static const int maxAttachmentBytes = 500 * 1024;

  static String _path(String linkId) => 'caregiver_links/$linkId/$collection';

  /// Sends [text] from [senderUserId] to the other person of [link].
  Future<ChatMessage> send(
    CaregiverLink link, {
    required String senderUserId,
    required String senderName,
    required String text,
    bool viaVoice = false,
    AttachmentType? attachmentType,
    String? attachmentName,
    Uint8List? attachmentBytes,
    Duration? audioDuration,
    ChatMessage? replyTo,
    String? replyPreview,
    bool forwarded = false,
  }) async {
    if (attachmentBytes != null &&
        attachmentBytes.length > maxAttachmentBytes) {
      throw const MessageException('attachment too large');
    }
    final trimmed = text.trim();
    final message = ChatMessage(
      messageId: _uuid.v4(),
      linkId: link.linkId,
      senderUserId: senderUserId,
      senderName: senderName,
      receiverUserId: senderUserId == link.elderlyUserId
          ? link.caregiverUserId
          : link.elderlyUserId,
      messageText: trimmed.length > maxLength
          ? trimmed.substring(0, maxLength)
          : trimmed,
      sentAt: _clock(),
      viaVoice: viaVoice,
      attachmentType: attachmentBytes == null ? null : attachmentType,
      attachmentName: attachmentBytes == null ? null : attachmentName,
      attachmentData: attachmentBytes == null
          ? null
          : base64Encode(attachmentBytes),
      attachmentSize: attachmentBytes?.length,
      audioDurationMs: attachmentBytes == null || audioDuration == null
          ? null
          : audioDuration.inMilliseconds,
      replyToId: replyTo?.messageId,
      replyToSender: replyTo?.senderName,
      replyToText: replyTo == null
          ? null
          : _short(replyPreview ?? replyTo.messageText),
      forwarded: forwarded,
    );
    try {
      // Offline, the write is queued and completes later; the message
      // already shows in the conversation from the local cache.
      await cloudDatabaseService
          .setDocument(
            '${_path(link.linkId)}/${message.messageId}',
            message.toMap(),
          )
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Queued by Firestore.
    } catch (e) {
      throw MessageException(e);
    }
    return message;
  }

  /// The conversation of [linkId], oldest first. Messages still waiting
  /// to upload are marked [ChatMessage.isPending].
  Stream<List<ChatMessage>> watchConversation(String linkId) =>
      cloudDatabaseService
          .watchCollectionWithStatus(_path(linkId))
          .map(
            (records) => [
              for (final r in records)
                ChatMessage.fromMap(r.data, isPending: r.pending),
            ]..sort((a, b) => a.sentAt.compareTo(b.sentAt)),
          );

  static String _short(String text) =>
      text.length > 200 ? '${text.substring(0, 200)}…' : text;

  Future<void> _update(ChatMessage message, Map<String, dynamic> data) async {
    try {
      // Offline, Firestore queues the change and shows it straight away.
      await cloudDatabaseService
          .updateDocument('${_path(message.linkId)}/${message.messageId}', data)
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Queued by Firestore.
    } catch (e) {
      throw MessageException(e);
    }
  }

  /// [userId] reacts to [message] with [emoji]; an empty [emoji] takes the
  /// reaction away.
  Future<void> react(ChatMessage message, String userId, String emoji) =>
      _update(message, {'reactions.$userId': emoji});

  /// The sender deletes [message] for both people: its text and
  /// attachment are removed and "This message was deleted" is shown.
  Future<void> deleteForEveryone(ChatMessage message) => _update(message, {
    'deleted': true,
    'messageText': '',
    'attachmentData': null,
  });

  /// Marks [messages] received by the signed-in user as read.
  Future<void> markRead(Iterable<ChatMessage> messages) async {
    final now = _clock().toIso8601String();
    for (final message in messages.where((m) => !m.isRead)) {
      try {
        await cloudDatabaseService.updateDocument(
          '${_path(message.linkId)}/${message.messageId}',
          {'isRead': true, 'readAt': now, 'deliveryStatus': 'read'},
        );
      } catch (_) {
        // Retried the next time the conversation is opened.
      }
    }
  }
}
