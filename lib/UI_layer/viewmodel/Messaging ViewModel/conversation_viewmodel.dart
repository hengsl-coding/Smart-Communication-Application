import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Call Repository/call.dart';
import '../../../External_services/Share/share.dart';
import '../../../Data_layer/service/Picker Service/picker.dart';
import '../../../Data_layer/service/Voice Message Service/voice_message.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detector.dart';
import 'messaging_viewmodel.dart';

/// Result of sending a photo, file or voice message.
enum AttachResult { sent, cancelled, tooLarge, failed }

/// Result of starting a voice message.
enum RecordStartResult { started, permissionDenied, failed }

/// One open conversation (Heng Siang Lun, Figure 4.5.9): the messages and
/// call history, sending typed or dictated text, photos, files and voice
/// messages, playing voice messages, reading a message aloud, and marking
/// received messages as read while the screen is open.
class ConversationViewModel extends ChangeNotifier {
  ConversationViewModel({
    required this.conversation,
    required this._messaging,
    required this._voice,
    this._riskOf = _noRisk,
    this._pickers,
    this._voiceMessages,
    this._calls,
    this._now = DateTime.now,
    ShareExternal? share,
  }) : _share = share ?? ShareExternal() {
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
    _callSubscription = _calls
        ?.watchHistory(conversation.link.linkId)
        .listen(
          (calls) {
            _callHistory = calls;
            notifyListeners();
          },
          onError: (Object e) => debugPrint('Call history unavailable: $e'),
        );
  }

  final Conversation conversation;
  final MessagingViewModel _messaging;
  final VoiceAssistanceViewModel _voice;

  /// Photo and file choosers; `null` where attachments are unavailable.
  final PickerService? _pickers;

  /// Recording and playing voice messages; `null` where unavailable.
  final VoiceMessageService? _voiceMessages;

  /// Voice and video calls of this link; `null` where unavailable.
  final CallRepository? _calls;

  /// The phone's share sheet.
  final ShareExternal _share;

  ChatMessage? _replyingTo;
  String _replyPreview = '';

  /// The message being answered (shown above the message bar).
  ChatMessage? get replyingTo => _replyingTo;
  String get replyPreview => _replyPreview;
  final DateTime Function() _now;
  StreamSubscription<List<CallRecord>>? _callSubscription;
  List<CallRecord> _callHistory = const [];

  /// Calls between the two, oldest first, shown among the messages. A
  /// call still ringing is left out until it is answered or missed.
  List<CallRecord> get callHistory => [
    for (final call in _callHistory)
      if (!call.isRingingAt(_now())) call,
  ];

  // Recording a voice message.
  bool _isRecording = false;
  DateTime? _recordingStartedAt;
  Duration _recorded = Duration.zero;
  Timer? _recordingTimer;

  // Playing a voice message (one at a time).
  String? _playingId;
  bool _isPlaying = false;
  Duration _playPosition = Duration.zero;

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

  /// Whether the voice message button is available.
  bool get canRecordVoice => canSend && (_voiceMessages?.canRecord ?? false);
  bool get isRecording => _isRecording;

  /// How long the current recording is.
  Duration get recordedDuration => _recorded;

  /// Whether [message] is the voice message now playing (not paused).
  bool isPlaying(ChatMessage message) =>
      _isPlaying && _playingId == message.messageId;

  /// How far [message] has played; zero unless it is the current one.
  Duration playPosition(ChatMessage message) =>
      _playingId == message.messageId ? _playPosition : Duration.zero;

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
        replyTo: _replyingTo,
        replyPreview: _replyPreview,
      );
      _replyingTo = null;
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

  /// Starts recording a voice message (the green button). Speech output
  /// and any playing message stop first, so they are not recorded.
  Future<RecordStartResult> startRecording() async {
    final service = _voiceMessages;
    if (service == null || !canRecordVoice || _isRecording || _isSending) {
      return RecordStartResult.failed;
    }
    await _stopPlayback();
    await _voice.stop();
    try {
      if (!await service.startRecording()) {
        return RecordStartResult.permissionDenied;
      }
    } catch (e) {
      debugPrint('Recording not started: $e');
      return RecordStartResult.failed;
    }
    if (_disposed) {
      await service.cancelRecording();
      return RecordStartResult.failed;
    }
    _isRecording = true;
    _recordingStartedAt = _now();
    _recorded = Duration.zero;
    _recordingTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _recorded = _now().difference(_recordingStartedAt!);
      notifyListeners();
      // At the limit the message is sent, as other chat apps do.
      if (_recorded >= VoiceMessageService.maxLength) {
        unawaited(sendRecording());
      }
    });
    notifyListeners();
    return RecordStartResult.started;
  }

  /// Throws the recording away (the bin button).
  Future<void> cancelRecording() async {
    if (!_isRecording) return;
    _endRecording();
    try {
      await _voiceMessages?.cancelRecording();
    } catch (e) {
      debugPrint('Recording not cancelled: $e');
    }
  }

  /// Stops recording and sends it. A recording shorter than a second (a
  /// tap by mistake) is thrown away and reported as cancelled.
  Future<AttachResult> sendRecording() async {
    if (!_isRecording) return AttachResult.cancelled;
    final length = _now().difference(_recordingStartedAt!);
    _endRecording();
    final Uint8List? bytes;
    try {
      bytes = await _voiceMessages?.stopRecording();
    } catch (e) {
      debugPrint('Recording not stopped: $e');
      return AttachResult.failed;
    }
    if (bytes == null || bytes.isEmpty) return AttachResult.failed;
    if (length < VoiceMessageService.minLength) return AttachResult.cancelled;
    return _sendAttachment(
      AttachmentType.audio,
      'voice.m4a',
      bytes,
      audioDuration: length > VoiceMessageService.maxLength
          ? VoiceMessageService.maxLength
          : length,
    );
  }

  void _endRecording() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _isRecording = false;
    if (!_disposed) notifyListeners();
  }

  /// Plays [message] (a voice message), or pauses it if it is playing.
  Future<bool> togglePlay(ChatMessage message) async {
    final service = _voiceMessages;
    final bytes = message.attachmentBytes;
    if (service == null || !service.canPlay || bytes == null) return false;
    try {
      if (_playingId == message.messageId) {
        if (_isPlaying) {
          await service.pause();
        } else {
          await service.resume();
        }
        _isPlaying = !_isPlaying;
      } else {
        await _stopPlayback();
        await _voice.stop();
        _playingId = message.messageId;
        _playPosition = Duration.zero;
        _isPlaying = true;
        await service.play(
          bytes,
          onPosition: (position) {
            if (_disposed || _playingId != message.messageId) return;
            _playPosition = position;
            notifyListeners();
          },
          onComplete: () {
            if (_disposed || _playingId != message.messageId) return;
            _playingId = null;
            _isPlaying = false;
            _playPosition = Duration.zero;
            notifyListeners();
          },
        );
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Voice message not played: $e');
      _playingId = null;
      _isPlaying = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _stopPlayback() async {
    if (_playingId == null) return;
    _playingId = null;
    _isPlaying = false;
    _playPosition = Duration.zero;
    try {
      await _voiceMessages?.stopPlayback();
    } catch (e) {
      debugPrint('Playback not stopped: $e');
    }
  }

  Future<AttachResult> _sendAttachment(
    AttachmentType type,
    String name,
    Uint8List bytes, {
    Duration? audioDuration,
  }) async {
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
        audioDuration: audioDuration,
        replyTo: _replyingTo,
        replyPreview: _replyPreview,
      );
      _replyingTo = null;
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

  // ---------------------------------------------------------------------
  // The long-press menu: reply, react, forward, share and delete, as in
  // familiar chat apps.

  /// Answers [message]; [preview] is how it is quoted ("Photo" for a
  /// photo without text).
  void startReply(ChatMessage message, {required String preview}) {
    _replyingTo = message;
    _replyPreview = preview;
    notifyListeners();
  }

  void cancelReply() {
    if (_replyingTo == null) return;
    _replyingTo = null;
    notifyListeners();
  }

  /// This user's reaction to [message], if any.
  String? myReaction(ChatMessage message) => message.reactions[myUserId];

  /// Reacts with [emoji]; the same emoji again takes it away.
  Future<bool> react(ChatMessage message, String emoji) async {
    final repository = _messaging.repository;
    if (repository == null || !canSend) return false;
    final next = myReaction(message) == emoji ? '' : emoji;
    try {
      await repository.react(message, myUserId, next);
      return true;
    } on MessageException catch (e) {
      debugPrint('Reaction not saved: $e');
      return false;
    }
  }

  /// Deletes the user's own [message] for both people.
  Future<bool> deleteForEveryone(ChatMessage message) async {
    final repository = _messaging.repository;
    if (repository == null || !isMine(message) || message.deleted) {
      return false;
    }
    try {
      await repository.deleteForEveryone(message);
      if (_replyingTo?.messageId == message.messageId) cancelReply();
      return true;
    } on MessageException catch (e) {
      debugPrint('Message not deleted: $e');
      return false;
    }
  }

  /// The other conversations [message] can be forwarded to.
  List<Conversation> get forwardTargets => [
    for (final c in _messaging.conversations)
      if (c.link.linkId != conversation.link.linkId && c.link.isAccepted) c,
  ];

  /// Sends a copy of [message] (text and attachment) to [target], marked
  /// as forwarded.
  Future<bool> forward(ChatMessage message, Conversation target) async {
    final repository = _messaging.repository;
    if (repository == null || message.deleted) return false;
    try {
      await repository.send(
        target.link,
        senderUserId: myUserId,
        senderName: _messaging.userName,
        text: message.messageText,
        attachmentType: message.attachmentType,
        attachmentName: message.attachmentName,
        attachmentBytes: message.attachmentBytes,
        audioDuration: message.isVoice ? message.audioDuration : null,
        forwarded: true,
      );
      return true;
    } on MessageException catch (e) {
      debugPrint('Not forwarded: $e');
      return false;
    }
  }

  /// Opens the phone's share sheet with [message]'s photo or file, or its
  /// text.
  Future<bool> share(ChatMessage message) async {
    final bytes = message.attachmentBytes;
    try {
      if (bytes != null) {
        await _share.shareFile(
          bytes,
          name: message.attachmentName ??
              (message.isVoice ? 'voice.m4a' : 'photo.jpg'),
          mimeType: message.isPhoto
              ? 'image/jpeg'
              : message.isVoice
              ? 'audio/mp4'
              : 'application/octet-stream',
        );
      } else if (message.messageText.isNotEmpty) {
        await _share.shareText(message.messageText);
      } else {
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('Not shared: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    // Leaving the conversation throws away an unsent recording and stops
    // a playing message.
    if (_isRecording) {
      _recordingTimer?.cancel();
      _isRecording = false;
      final service = _voiceMessages;
      if (service != null) unawaited(service.cancelRecording());
    }
    unawaited(_stopPlayback());
    _messaging.setOpenConversation(null);
    _subscription.cancel();
    _callSubscription?.cancel();
    super.dispose();
  }
}
