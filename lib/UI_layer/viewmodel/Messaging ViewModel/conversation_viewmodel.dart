import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/service/Picker Service/picker.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detector.dart';
import 'messaging_viewmodel.dart';

/// Result of sending a photo or file.
enum AttachResult { sent, cancelled, tooLarge, failed }

/// One open conversation (Heng Siang Lun, Figure 4.5.9): the messages,
/// sending typed or dictated text, reading a message aloud, and marking
/// received messages as read while the screen is open.
class ConversationViewModel extends ChangeNotifier {
  ConversationViewModel({
    required this.conversation,
    required this._messaging,
    required this._voice,
    this._riskOf = _noRisk,
    this._pickers,
  }) {
    final repository = _messaging.repository!;
    _messaging.setOpenConversation(conversation.link.linkId);
    _subscription = repository
        .watchConversation(conversation.link.linkId)
        .listen(
          _onMessages,
          onError: (Object e) {
            debugPrint('Conversation unavailable: $e');
            _failed = true;
            notifyListeners();
          },
        );
  }

  final Conversation conversation;
  final MessagingViewModel _messaging;
  final VoiceAssistanceViewModel _voice;

  /// Photo and file choosers; `null` where attachments are unavailable.
  final PickerService? _pickers;

  /// Scam risk of a received message (real-time protection).
  final ScamRiskLevel? Function(ChatMessage message) _riskOf;
  final Map<String, ScamRiskLevel?> _risks = {};

  static ScamRiskLevel? _noRisk(ChatMessage message) => null;

  /// Medium or High risk of a received message, worked out once.
  ScamRiskLevel? riskOf(ChatMessage message) {
    if (isMine(message)) return null;
    final level = _risks.putIfAbsent(message.messageId, () => _riskOf(message));
    return level == ScamRiskLevel.low ? null : level;
  }

  late final StreamSubscription<List<ChatMessage>> _subscription;

  List<ChatMessage> _messagesList = const [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _failed = false;
  bool _sendFailed = false;
  bool _disposed = false;

  List<ChatMessage> get messages => _messagesList;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get failed => _failed;
  bool get sendFailed => _sendFailed;
  String get myUserId => _messaging.userId ?? '';
  bool isMine(ChatMessage message) => message.senderUserId == myUserId;

  /// Messages can only be sent while the link is accepted.
  bool get canSend => conversation.link.isAccepted;

  void _onMessages(List<ChatMessage> messages) {
    _messagesList = messages;
    _isLoading = false;
    _failed = false;
    notifyListeners();
    final unread = messages.where(
      (m) => m.receiverUserId == myUserId && !m.isRead,
    );
    if (unread.isNotEmpty) {
      unawaited(_messaging.repository!.markRead(unread.toList()));
    }
  }

  /// Sends [text]; [viaVoice] when it was dictated. Returns `false` when it
  /// could not be sent.
  Future<bool> send(String text, {bool viaVoice = false}) async {
    if (text.trim().isEmpty || _isSending || !canSend) return false;
    _isSending = true;
    _sendFailed = false;
    notifyListeners();
    try {
      await _messaging.repository!.send(
        conversation.link,
        senderUserId: myUserId,
        senderName: _messaging.userName,
        text: text,
        viaVoice: viaVoice,
      );
      return true;
    } on MessageException catch (e) {
      debugPrint('Send failed: $e');
      _sendFailed = true;
      return false;
    } finally {
      _isSending = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Sends a photo from the gallery or the camera.
  Future<AttachResult> sendPhoto({required bool fromCamera}) async {
    final pickers = _pickers;
    if (pickers == null || !pickers.canPickPhotos || !canSend) {
      return AttachResult.failed;
    }
    try {
      final bytes = await pickers.pickChatPhoto(fromCamera: fromCamera);
      if (bytes == null) return AttachResult.cancelled;
      return await _sendAttachment(AttachmentType.image, 'photo.jpg', bytes);
    } catch (e) {
      debugPrint('Photo not picked: $e');
      return AttachResult.failed;
    }
  }

  /// Sends a file (for example a clinic letter as PDF), up to 500 KB.
  Future<AttachResult> sendFile() async {
    final pickers = _pickers;
    if (pickers == null || !pickers.canPickFiles || !canSend) {
      return AttachResult.failed;
    }
    try {
      final file = await pickers.pickFile();
      if (file == null) return AttachResult.cancelled;
      return await _sendAttachment(AttachmentType.file, file.name, file.bytes);
    } catch (e) {
      debugPrint('File not picked: $e');
      return AttachResult.failed;
    }
  }

  Future<AttachResult> _sendAttachment(
    AttachmentType type,
    String name,
    Uint8List bytes,
  ) async {
    if (bytes.length > MessageRepository.maxAttachmentBytes) {
      return AttachResult.tooLarge;
    }
    _isSending = true;
    _sendFailed = false;
    notifyListeners();
    try {
      await _messaging.repository!.send(
        conversation.link,
        senderUserId: myUserId,
        senderName: _messaging.userName,
        text: '',
        attachmentType: type,
        attachmentName: name,
        attachmentBytes: bytes,
      );
      return AttachResult.sent;
    } on MessageException catch (e) {
      debugPrint('Attachment not sent: $e');
      _sendFailed = true;
      return AttachResult.failed;
    } finally {
      _isSending = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Opens a received or sent file with the phone's viewer.
  Future<bool> openFile(ChatMessage message) async {
    final bytes = message.attachmentBytes;
    final pickers = _pickers;
    if (bytes == null || pickers == null) return false;
    try {
      return await pickers.openFile(message.attachmentName ?? 'file', bytes);
    } catch (e) {
      debugPrint('File not opened: $e');
      return false;
    }
  }

  /// Reads a message aloud; for a photo or file, [describe] says what it is.
  void readAloud(ChatMessage message, {String? describe}) {
    final text = [
      ?describe,
      if (message.messageText.isNotEmpty) message.messageText,
    ].join('. ');
    _voice.speak(text, priority: SpeechPriority.message);
  }

  @override
  void dispose() {
    _disposed = true;
    _messaging.setOpenConversation(null);
    _subscription.cancel();
    super.dispose();
  }
}
