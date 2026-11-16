import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_dependencies.dart';
import '../../../app_theme.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detector.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../../viewmodel/Call ViewModel/call_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/conversation_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/chat_widgets.dart';
import '../Speech Input View/speech_input_panel.dart';

Future<void> openConversationView(
  NavigatorState navigator,
  Conversation conversation,
) => navigator.push(
  MaterialPageRoute<void>(
    builder: (context) => ChangeNotifierProvider(
      create: (_) => context
          .read<AppDependencies>()
          .createConversationViewModel(conversation),
      child: const ConversationView(),
    ),
  ),
);

/// A chat-style conversation (Heng Siang Lun, Figure 4.5.9), laid out like
/// familiar chat apps: video and voice call buttons at the top, messages
/// and calls grouped under the day they happened, a message bar with
/// attach (photo or file), camera and a small microphone that turns speech
/// into text for review, and one round button that records a voice message
/// until something is typed, then Send. Voice messages play in the
/// conversation; received messages can be read aloud and checked for
/// scams.
class ConversationView extends StatefulWidget {
  const ConversationView({super.key});

  /// Whether a conversation is the top screen: the app-wide voice command
  /// bar is hidden there, as the message bar has its own microphone.
  static final ValueNotifier<bool> isOnTop = ValueNotifier(false);

  @override
  State<ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<ConversationView> {
  final _controller = TextEditingController();

  /// The text in the field came from speech and has not been edited.
  bool _dictated = false;

  /// The attach sheet is open over this screen.
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
  }

  @override
  void dispose() {
    _controller.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ConversationView.isOnTop.value = false,
    );
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final sent = await context.read<ConversationViewModel>().send(
      text,
      viaVoice: _dictated,
    );
    if (!mounted) return;
    if (sent) {
      _controller.clear();
      _dictated = false;
    } else {
      showAppSnackBar(context, l10n.messageSendFailed, isError: true);
    }
  }

  void _dictate(String text) {
    // Shown for review; the user taps Send (Figure 4.5.9).
    _controller.text = _controller.text.trim().isEmpty
        ? text
        : '${_controller.text.trim()} $text';
    _dictated = true;
  }

  void _report(AttachResult result) {
    if (!mounted) return;
    final l10n = context.l10n;
    switch (result) {
      case AttachResult.tooLarge:
        showAppSnackBar(context, l10n.attachmentTooLarge, isError: true);
      case AttachResult.failed:
        showAppSnackBar(context, l10n.messageSendFailed, isError: true);
      case AttachResult.sent:
      case AttachResult.cancelled:
        break;
    }
  }

  Future<void> _attach() async {
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    // The sheet belongs to this screen: keep the voice bar hidden.
    _sheetOpen = true;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.attachSheetTitle,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (key, icon, label, colour) in [
                    (
                      'gallery',
                      Icons.photo_library_rounded,
                      l10n.attachPhoto,
                      const Color(0xFF7B4FD6),
                    ),
                    (
                      'camera',
                      Icons.photo_camera_rounded,
                      l10n.attachCamera,
                      const Color(0xFFD6336C),
                    ),
                    (
                      'file',
                      Icons.description_rounded,
                      l10n.attachFile,
                      const Color(0xFF3F6FD8),
                    ),
                  ])
                    Expanded(
                      child: _AttachChoice(
                        icon: icon,
                        label: label,
                        colour: colour,
                        onTap: () => Navigator.pop(sheet, key),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    _sheetOpen = false;
    if (choice == null) return;
    final result = choice == 'file'
        ? await conversation.sendFile()
        : await conversation.sendPhoto(fromCamera: choice == 'camera');
    _report(result);
  }

  Future<void> _camera() async => _report(
    await context.read<ConversationViewModel>().sendPhoto(fromCamera: true),
  );

  /// The green button: starts a voice message (tap, not hold, so it is
  /// easy for older hands).
  Future<void> _startRecording() async {
    final l10n = context.l10n;
    final speech = context.read<SpeechInputViewModel>();
    final conversation = context.read<ConversationViewModel>();
    if (speech.isListening) await speech.stop();
    final result = await conversation.startRecording();
    if (!mounted) return;
    switch (result) {
      case RecordStartResult.permissionDenied:
        showAppSnackBar(context, l10n.micPermissionNeeded, isError: true);
      case RecordStartResult.failed:
        showAppSnackBar(context, l10n.recordingFailed, isError: true);
      case RecordStartResult.started:
        break;
    }
  }

  Future<void> _sendRecording() async =>
      _report(await context.read<ConversationViewModel>().sendRecording());

  /// Rings the other person (video or voice), as in other chat apps.
  Future<void> _call({required bool video}) async {
    final l10n = context.l10n;
    final calls = context.read<CallViewModel?>();
    final speech = context.read<SpeechInputViewModel>();
    final conversation = context.read<ConversationViewModel>();
    if (calls == null) return;
    if (speech.isListening) await speech.stop();
    await conversation.cancelRecording();
    final result = await calls.startCall(
      conversation.conversation,
      video: video,
    );
    if (!mounted) return;
    switch (result) {
      case CallStartResult.permissionDenied:
        showAppSnackBar(context, l10n.callPermissionNeeded, isError: true);
      case CallStartResult.busy:
        showAppSnackBar(context, l10n.callBusy, isError: true);
      case CallStartResult.unavailable:
      case CallStartResult.failed:
        showAppSnackBar(context, l10n.callConnectFailed, isError: true);
      case CallStartResult.started:
        break;
    }
  }

  /// Messages and calls, newest first (the list grows upwards).
  static List<_Item> _timeline(ConversationViewModel conversation) =>
      <_Item>[
        for (final m in conversation.messages)
          (at: m.sentAt, message: m, call: null),
        for (final c in conversation.callHistory)
          (at: c.createdAt, message: null, call: c),
      ]..sort((a, b) => b.at.compareTo(a.at));

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversation = context.watch<ConversationViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final speechProblem = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);
    final timeline = _timeline(conversation);
    final locale = Localizations.localeOf(context).languageCode;
    final calls = context.watch<CallViewModel?>();
    final canCall =
        calls != null &&
        calls.isAvailable &&
        conversation.canSend &&
        !calls.isActive;

    final onTop = (ModalRoute.of(context)?.isCurrent ?? false) || _sheetOpen;
    if (ConversationView.isOnTop.value != onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ConversationView.isOnTop.value = onTop;
      });
    }

    return Scaffold(
      backgroundColor: ChatStyle.background,
      appBar: AppBar(
        title: Row(
          children: [
            InitialAvatar(
              name: conversation.conversation.otherName,
              userId: conversation.conversation.otherUserId,
              color: AppTheme.tealDark,
              radius: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                conversation.conversation.otherName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (calls != null && calls.isAvailable && conversation.canSend) ...[
            IconButton(
              tooltip: l10n.videoCallButton,
              iconSize: 30,
              onPressed: canCall ? () => _call(video: true) : null,
              icon: const Icon(Icons.videocam_rounded),
            ),
            IconButton(
              tooltip: l10n.voiceCallButton,
              iconSize: 28,
              onPressed: canCall ? () => _call(video: false) : null,
              icon: const Icon(Icons.call_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: conversation.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : timeline.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          conversation.failed
                              ? l10n.messagesUnavailable
                              : l10n.conversationEmpty(
                                  conversation.conversation.otherName,
                                ),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      itemCount: timeline.length,
                      itemBuilder: (context, index) {
                        final item = timeline[index];
                        final message = item.message;
                        final call = item.call;
                        final Widget entry = message != null
                            ? _MessageBubble(
                                message: message,
                                mine: conversation.isMine(message),
                              )
                            : _CallEntry(
                                call: call!,
                                mine: call.callerUserId == conversation.myUserId,
                                onCallBack: canCall
                                    ? () => _call(video: call.video)
                                    : null,
                              );
                        // The day above its first message, as in other
                        // chat apps (the list is upside down: the next
                        // item is the older one).
                        final older = index + 1 < timeline.length
                            ? timeline[index + 1]
                            : null;
                        if (older != null && _sameDay(older.at, item.at)) {
                          return entry;
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ChatDayChip(
                              label: chatDayLabel(
                                l10n,
                                locale,
                                item.at,
                                DateTime.now(),
                              ),
                            ),
                            entry,
                          ],
                        );
                      },
                    ),
            ),
            if (conversation.isSending)
              const LinearProgressIndicator(minHeight: 3),
            if (speech.isListening || speechProblem != null)
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    speech.isListening
                        ? (speech.words.isEmpty
                              ? l10n.listeningHint
                              : '"${speech.words}"')
                        : speechProblem!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            if (!conversation.canSend)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.messagesLinkEnded),
              )
            else if (conversation.isRecording)
              _RecordingBar(
                length: conversation.recordedDuration,
                onDelete: conversation.cancelRecording,
                onSend: _sendRecording,
              )
            else
              _Composer(
                controller: _controller,
                listening: speech.isListening,
                busy: conversation.isSending,
                onChanged: () => _dictated = false,
                onAttach: _attach,
                onCamera: _camera,
                onDictate: speech.isListening
                    ? speech.stop
                    : () => speech.start(_dictate),
                // Without a recorder the round button dictates, as before.
                onVoice: conversation.canRecordVoice
                    ? _startRecording
                    : speech.isListening
                    ? speech.stop
                    : () => speech.start(_dictate),
                voiceRecords: conversation.canRecordVoice,
                onSend: _send,
              ),
          ],
        ),
      ),
    );
  }
}

/// One message or one call in the conversation.
typedef _Item = ({DateTime at, ChatMessage? message, CallRecord? call});

/// A call in the conversation: who called, answered or missed, how long,
/// and when. Tapping it calls back the same way.
class _CallEntry extends StatelessWidget {
  const _CallEntry({
    required this.call,
    required this.mine,
    required this.onCallBack,
  });

  final CallRecord call;
  final bool mine;
  final VoidCallback? onCallBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final answered = call.wasAnswered;
    final missed = !mine && !answered;
    final icon = mine
        ? Icons.call_made_rounded
        : answered
        ? Icons.call_received_rounded
        : Icons.call_missed_rounded;
    final kind = mine
        ? (call.video ? l10n.callLogVideoOut : l10n.callLogVoiceOut)
        : answered
        ? (call.video ? l10n.callLogVideoIn : l10n.callLogVoiceIn)
        : (call.video ? l10n.callLogVideoMissed : l10n.callLogVoiceMissed);
    final talk = call.talkTime;
    final detail = answered
        ? (talk == null ? null : formatVoiceLength(talk))
        : mine
        ? l10n.callLogNoAnswer
        : null;
    final time = DateFormat.jm(
      Localizations.localeOf(context).languageCode,
    ).format(call.createdAt);
    final colour = missed ? AppTheme.sosRed : AppTheme.tealDark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Semantics(
          button: onCallBack != null,
          hint: onCallBack == null ? null : l10n.callBackHint,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            elevation: 0.5,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onCallBack,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: colour, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        [kind, ?detail].join(' · '),
                        style: TextStyle(
                          color: missed ? AppTheme.sosRed : AppTheme.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 14,
                      ),
                    ),
                    if (onCallBack != null) ...[
                      const SizedBox(width: 8),
                      Icon(
                        call.video ? Icons.videocam_rounded : Icons.call_rounded,
                        color: AppTheme.tealDark,
                        size: 22,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The message bar: a rounded field with attach, camera and a small
/// speech-to-text microphone inside, and one round button that records a
/// voice message until something is typed, then Send.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.listening,
    required this.busy,
    required this.onChanged,
    required this.onAttach,
    required this.onCamera,
    required this.onDictate,
    required this.onVoice,
    required this.voiceRecords,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool listening;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onAttach;
  final VoidCallback onCamera;

  /// The small microphone: speech becomes text in the field for review.
  final VoidCallback onDictate;

  /// The round button when nothing is typed.
  final VoidCallback onVoice;

  /// `true` when the round button records a voice message; `false` when
  /// it dictates (no recorder on this phone).
  final bool voiceRecords;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(color: Color(0x14000000), blurRadius: 4),
                ],
              ),
              padding: const EdgeInsets.only(left: 18, right: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => onChanged(),
                      style: const TextStyle(fontSize: 19),
                      decoration: InputDecoration(
                        hintText: l10n.chatHint,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.attachTooltip,
                    iconSize: 28,
                    color: AppTheme.mutedText,
                    onPressed: busy ? null : onAttach,
                    icon: Transform.rotate(
                      angle: -0.6,
                      child: const Icon(Icons.attach_file_rounded),
                    ),
                  ),
                  // Hidden while typing, as in other chat apps.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) => value.text.trim().isEmpty
                        ? IconButton(
                            tooltip: l10n.cameraTooltip,
                            iconSize: 28,
                            color: AppTheme.mutedText,
                            onPressed: busy ? null : onCamera,
                            icon: const Icon(Icons.photo_camera_rounded),
                          )
                        : const SizedBox.shrink(),
                  ),
                  // Speech to text: the words go into the field to check
                  // before sending. Red with a stop sign while listening.
                  if (voiceRecords)
                    IconButton(
                      tooltip: listening
                          ? l10n.listeningTapToStop
                          : l10n.dictateButton,
                      iconSize: 28,
                      color: listening ? AppTheme.sosRed : AppTheme.tealDark,
                      onPressed: onDictate,
                      icon: Icon(
                        listening
                            ? Icons.stop_circle_rounded
                            : Icons.keyboard_voice_outlined,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.trim().isNotEmpty;
              final (icon, tooltip, action, colour) = hasText
                  ? (
                      Icons.send_rounded,
                      l10n.sendCommandButton,
                      busy ? null : onSend,
                      AppTheme.tealDark,
                    )
                  : voiceRecords
                  ? (
                      Icons.mic_rounded,
                      l10n.voiceMessageButton,
                      busy ? null : onVoice,
                      AppTheme.tealDark,
                    )
                  : listening
                  ? (
                      Icons.stop_rounded,
                      l10n.listeningTapToStop,
                      onVoice,
                      AppTheme.sosRed,
                    )
                  : (
                      Icons.mic_rounded,
                      l10n.tapToSpeak,
                      onVoice,
                      AppTheme.tealDark,
                    );
              return IconButton.filled(
                tooltip: tooltip,
                iconSize: 30,
                style: IconButton.styleFrom(
                  backgroundColor: colour,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(60, 60),
                ),
                onPressed: action,
                icon: Icon(icon),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// While a voice message is recording: a bin to throw it away, a red dot
/// with the length so far, and the round button that sends it.
class _RecordingBar extends StatelessWidget {
  const _RecordingBar({
    required this.length,
    required this.onDelete,
    required this.onSend,
  });

  final Duration length;
  final VoidCallback onDelete;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The dot blinks once a second while recording.
    final dotOn = length.inMilliseconds % 1000 < 600;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(color: Color(0x14000000), blurRadius: 4),
                ],
              ),
              padding: const EdgeInsets.only(left: 4, right: 16),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.deleteRecordingButton,
                    iconSize: 30,
                    color: AppTheme.sosRed,
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                  const SizedBox(width: 4),
                  AnimatedOpacity(
                    opacity: dotOn ? 1 : 0.2,
                    duration: const Duration(milliseconds: 150),
                    child: const Icon(
                      Icons.fiber_manual_record,
                      color: AppTheme.sosRed,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    formatVoiceLength(length),
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.recordingVoiceHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: l10n.sendVoiceMessageButton,
            iconSize: 30,
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.tealDark,
              foregroundColor: Colors.white,
              minimumSize: const Size(60, 60),
            ),
            onPressed: onSend,
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _AttachChoice extends StatelessWidget {
  const _AttachChoice({
    required this.icon,
    required this.label,
    required this.colour,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final conversation = context.read<ConversationViewModel>();
    final foreground = mine ? Colors.white : AppTheme.navy;
    final faint = mine ? const Color(0xFFD5F5EF) : AppTheme.mutedText;
    // Real-time scam check of received messages.
    final risk = mine ? null : conversation.riskOf(message);
    final time = DateFormat.jm(Localizations.localeOf(context).languageCode)
        .format(message.sentAt);
    final bytes = message.attachmentBytes;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
        decoration: BoxDecoration(
          color: mine ? AppTheme.tealDark : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(mine ? 18 : 4),
            topRight: Radius.circular(mine ? 4 : 18),
            bottomLeft: const Radius.circular(18),
            bottomRight: const Radius.circular(18),
          ),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.isPhoto && bytes != null)
              _PhotoThumb(bytes: bytes)
            else if (message.isFile)
              _FileCard(message: message, mine: mine)
            else if (message.isVoice)
              _VoiceMessageCard(message: message, mine: mine),
            if (message.messageText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Text(
                  message.messageText,
                  style: textTheme.titleMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            if (risk != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Semantics(
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: risk == ScamRiskLevel.high
                          ? AppTheme.sosRed
                          : Colors.deepOrange.shade900,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.gpp_maybe, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            risk == ScamRiskLevel.high
                                ? l10n.messageScamHigh
                                : l10n.messageScamMedium,
                            style: textTheme.bodyLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Bottom line: speaker and scam check (received), then the time
            // and ticks, as in other chat apps.
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!mine) ...[
                  IconButton(
                    tooltip: l10n.readAloudButton,
                    color: AppTheme.tealDark,
                    iconSize: 24,
                    onPressed: () => conversation.readAloud(
                      message,
                      describe: message.spokenAttachment(l10n),
                    ),
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                  if (message.messageText.isNotEmpty)
                    IconButton(
                      tooltip: l10n.checkForScamButton,
                      color: AppTheme.tealDark,
                      iconSize: 24,
                      onPressed: () => openScamCheckView(
                        Navigator.of(context),
                        message: message.messageText,
                        sender: message.senderName,
                      ),
                      icon: const Icon(Icons.gpp_maybe_rounded),
                    ),
                  const SizedBox(width: 8),
                ] else
                  const SizedBox(width: 40),
                if (message.viaVoice)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      Icons.mic_rounded,
                      size: 16,
                      color: faint,
                      semanticLabel: l10n.messageViaVoice,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 8, 4),
                  child: Text(
                    time,
                    style: TextStyle(fontSize: 14, color: faint),
                  ),
                ),
                if (mine)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    // Clock while still on this phone (no internet), then
                    // sent, then read, as in familiar chat apps.
                    child: Icon(
                      message.isPending
                          ? Icons.schedule_rounded
                          : message.isRead
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 20,
                      color: message.isRead && !message.isPending
                          ? const Color(0xFF9EE6FF)
                          : faint,
                      semanticLabel: message.isPending
                          ? l10n.messagePending
                          : message.isRead
                          ? l10n.messageRead
                          : l10n.messageSent,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      image: true,
      label: l10n.photoSpoken,
      hint: l10n.openPhotoHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _PhotoViewer(bytes: bytes)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280, maxWidth: 260),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox(
                width: 200,
                height: 120,
                child: Icon(Icons.broken_image_rounded, size: 48),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen photo; pinch to zoom.
class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          tooltip: context.l10n.closePhoto,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 5,
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// A voice message: play / pause, how far it has played and its length.
class _VoiceMessageCard extends StatelessWidget {
  const _VoiceMessageCard({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversation = context.watch<ConversationViewModel>();
    final playing = conversation.isPlaying(message);
    final position = conversation.playPosition(message);
    final length = message.audioDuration;
    final progress = length.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / length.inMilliseconds).clamp(0.0, 1.0);
    final foreground = mine ? Colors.white : AppTheme.navy;
    final track = mine ? const Color(0x55FFFFFF) : const Color(0xFFD9E2E0);

    return SizedBox(
      width: 240,
      child: Row(
        children: [
          IconButton.filled(
            tooltip: playing ? l10n.pauseVoiceMessage : l10n.playVoiceMessage,
            iconSize: 30,
            style: IconButton.styleFrom(
              backgroundColor: mine ? Colors.white : AppTheme.tealDark,
              foregroundColor: mine ? AppTheme.tealDark : Colors.white,
              minimumSize: const Size(52, 52),
            ),
            onPressed: () async {
              final played = await conversation.togglePlay(message);
              if (!played && context.mounted) {
                showAppSnackBar(context, l10n.voicePlayFailed, isError: true);
              }
            },
            icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: foreground,
                    backgroundColor: track,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.mic_rounded, size: 16, color: foreground),
                    const SizedBox(width: 4),
                    Text(
                      formatVoiceLength(
                        position > Duration.zero ? position : length,
                      ),
                      style: TextStyle(
                        color: foreground,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  static String _size(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).round()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = message.attachmentName ?? '';
    final isPdf = name.toLowerCase().endsWith('.pdf');
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    return Material(
      color: mine ? const Color(0x33000000) : AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final opened = await context.read<ConversationViewModel>().openFile(
            message,
          );
          if (!opened && context.mounted) {
            showAppSnackBar(context, l10n.fileOpenFailed, isError: true);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isPdf ? AppTheme.sosRed : const Color(0xFF3F6FD8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.insert_drive_file_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: mine ? Colors.white : AppTheme.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [
                        ?(ext.isEmpty ? null : ext),
                        _size(message.attachmentSize),
                      ].join(' · '),
                      style: TextStyle(
                        color: mine
                            ? const Color(0xFFD5F5EF)
                            : AppTheme.mutedText,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.open_in_new_rounded,
                color: mine ? Colors.white : AppTheme.tealDark,
                semanticLabel: l10n.islandOpen,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
