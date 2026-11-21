import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../Shared Widgets/haptics.dart';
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
  final _focus = FocusNode();

  /// The text in the field came from speech and has not been edited.
  bool _dictated = false;

  /// The attach sheet is open over this screen.
  bool _sheetOpen = false;

  /// The message bar shows "Hold to talk" instead of the text field, as
  /// in WeChat (the button on the left switches).
  bool _voiceMode = false;

  /// A finger is on "Hold to talk", and where it is now.
  bool _holding = false;
  _HoldZone _zone = _HoldZone.send;
  Future<bool>? _holdStarting;
  final _cancelKey = GlobalKey();
  final _convertKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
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

  /// The microphone was tapped: speak and see the words to check before
  /// sending, or send a voice message.
  Future<void> _chooseMic() async {
    final l10n = context.l10n;
    final speech = context.read<SpeechInputViewModel>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MicChoice(
                icon: Icons.keyboard_voice_rounded,
                title: l10n.dictateButton,
                subtitle: l10n.micDictateHint,
                onTap: () => Navigator.pop(sheet, 'type'),
              ),
              _MicChoice(
                icon: Icons.graphic_eq_rounded,
                title: l10n.voiceMessageButton,
                subtitle: l10n.micVoiceHint,
                onTap: () => Navigator.pop(sheet, 'voice'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'type':
        await speech.start(_dictate);
      case 'voice':
        await _startRecording();
    }
  }

  Future<void> _sendRecording() async =>
      _report(await context.read<ConversationViewModel>().sendRecording());

  /// The button on the left of the message bar: "Hold to talk" or the
  /// keyboard.
  void _toggleVoiceMode() {
    Haptics.select();
    setState(() => _voiceMode = !_voiceMode);
    if (_voiceMode) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
    }
  }

  /// A finger went down on "Hold to talk": recording starts at once.
  void _holdDown(PointerDownEvent event) {
    final conversation = context.read<ConversationViewModel>();
    if (_holding || conversation.isSending || conversation.isConverting) {
      return;
    }
    Haptics.select();
    setState(() {
      _holding = true;
      _zone = _HoldZone.send;
    });
    _holdStarting = _beginHold();
  }

  Future<bool> _beginHold() async {
    final l10n = context.l10n;
    final speech = context.read<SpeechInputViewModel>();
    final conversation = context.read<ConversationViewModel>();
    if (speech.isListening) await speech.stop();
    final result = await conversation.startRecording();
    if (!mounted) return false;
    switch (result) {
      case RecordStartResult.started:
        return true;
      case RecordStartResult.permissionDenied:
        showAppSnackBar(context, l10n.micPermissionNeeded, isError: true);
      case RecordStartResult.failed:
        showAppSnackBar(context, l10n.recordingFailed, isError: true);
    }
    setState(() => _holding = false);
    return false;
  }

  /// The finger slides: over Cancel, over Convert to text, or elsewhere
  /// (send).
  void _holdMove(PointerMoveEvent event) {
    if (!_holding) return;
    final zone = _isOver(_cancelKey, event.position)
        ? _HoldZone.cancel
        : _isOver(_convertKey, event.position)
        ? _HoldZone.convert
        : _HoldZone.send;
    if (zone == _zone) return;
    Haptics.tick();
    setState(() => _zone = zone);
  }

  /// Whether [position] is on (or close to) the circle with [key].
  static bool _isOver(GlobalKey key, Offset position) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return rect.inflate(28).contains(position);
  }

  /// The finger was lifted: send, cancel or turn it into text, by where
  /// it was. A lost touch (a dialog opened) cancels.
  Future<void> _holdUp({bool lost = false}) async {
    if (!_holding) return;
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    final zone = lost ? _HoldZone.cancel : _zone;
    final started = await (_holdStarting ?? Future.value(false));
    _holdStarting = null;
    if (!mounted) return;
    setState(() => _holding = false);
    // Not started, or already sent at the two-minute limit.
    if (!started || !conversation.isRecording) return;
    if (zone == _HoldZone.cancel) {
      Haptics.tick();
      await conversation.cancelRecording();
      return;
    }
    if (conversation.recordingTooShort) {
      await conversation.cancelRecording();
      if (mounted) showAppSnackBar(context, l10n.holdLonger);
      return;
    }
    if (zone == _HoldZone.convert) {
      await _convert();
    } else {
      Haptics.confirm();
      await _sendRecording();
    }
  }

  /// "Convert to text": the words go into the message bar to check
  /// before sending. If that fails, the recording can still be sent.
  Future<void> _convert() async {
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await conversation.convertRecordingToText();
    if (!mounted) return;
    switch (outcome.result) {
      case ConvertResult.converted:
        setState(() => _voiceMode = false);
        _dictate(outcome.text);
        _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length,
        );
        _focus.requestFocus();
      case ConvertResult.nothingHeard:
        showAppSnackBar(context, l10n.convertNothingHeard, isError: true);
      case ConvertResult.tooShort:
        showAppSnackBar(context, l10n.holdLonger);
      case ConvertResult.failed:
        if (!conversation.hasPendingVoice) {
          showAppSnackBar(context, l10n.convertFailed, isError: true);
          return;
        }
        messenger.hideCurrentSnackBar();
        final closed = messenger
            .showSnackBar(
              SnackBar(
                content: Text(l10n.convertFailed),
                duration: const Duration(seconds: 8),
                action: SnackBarAction(
                  label: l10n.sendAsVoice,
                  onPressed: () async =>
                      _report(await conversation.sendPendingVoice()),
                ),
              ),
            )
            .closed;
        final reason = await closed;
        if (reason != SnackBarClosedReason.action) {
          conversation.discardPendingVoice();
        }
    }
  }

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

  /// The long-press menu, as in WhatsApp: a row of reactions and a card
  /// of actions next to the message. A received message can be sent to
  /// the scam check from here, so nobody has to find the Scam Check page.
  Future<void> _showOptions(
    ChatMessage message, {
    required bool mine,
    required Rect anchor,
  }) async {
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    if (message.deleted) return;
    final text = message.messageText;
    final hasText = text.isNotEmpty;
    final canShare = hasText || message.attachmentBytes != null;
    final items = <_MenuItem>[
      if (!mine && hasText)
        _MenuItem(
          'scam',
          Icons.gpp_maybe_rounded,
          l10n.checkForScamButton,
          colour: AppTheme.sosRed,
        ),
      if (conversation.canSend)
        _MenuItem('reply', Icons.reply_rounded, l10n.messageReply),
      if (hasText) _MenuItem('copy', Icons.copy_rounded, l10n.messageCopy),
      if (conversation.forwardTargets.isNotEmpty)
        _MenuItem('forward', Icons.shortcut_rounded, l10n.messageForward),
      _MenuItem('read', Icons.volume_up_rounded, l10n.readAloudButton),
      if (hasText)
        _MenuItem(
          'select',
          Icons.text_fields_rounded,
          l10n.messageSelectText,
          dividerBefore: true,
        ),
      if (canShare)
        _MenuItem(
          'share',
          Icons.share_rounded,
          l10n.messageShare,
          dividerBefore: !hasText,
        ),
      _MenuItem('info', Icons.info_outline_rounded, l10n.messageInfo),
      if (mine && !message.isPending)
        _MenuItem(
          'delete',
          Icons.delete_outline_rounded,
          l10n.messageDelete,
          colour: AppTheme.sosRed,
          dividerBefore: true,
        ),
    ];
    _sheetOpen = true;
    final choice = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: l10n.closeButton,
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (dialog, _, _) => _MessageMenu(
        anchor: anchor,
        mine: mine,
        items: items,
        reactions: conversation.canSend,
        myReaction: conversation.myReaction(message),
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(animation),
          child: child,
        ),
      ),
    );
    _sheetOpen = false;
    if (!mounted || choice == null) return;
    if (choice.startsWith('emoji:')) {
      final saved = await conversation.react(message, choice.substring(6));
      if (!saved && mounted) {
        showAppSnackBar(context, l10n.messageActionFailed, isError: true);
      }
      return;
    }
    switch (choice) {
      case 'scam':
        await openScamCheckView(
          Navigator.of(context),
          message: text,
          sender: message.senderName,
        );
      case 'reply':
        conversation.startReply(message, preview: message.preview(l10n));
        _focus.requestFocus();
      case 'copy':
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) showAppSnackBar(context, l10n.messageCopied);
      case 'forward':
        await _forward(message);
      case 'read':
        conversation.readAloud(
          message,
          describe: message.spokenAttachment(l10n),
        );
      case 'select':
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(l10n.messageSelectText),
            content: SingleChildScrollView(
              child: SelectableText(
                text,
                style: const TextStyle(fontSize: 20, height: 1.4),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(l10n.closeButton),
              ),
            ],
          ),
        );
      case 'share':
        final shared = await conversation.share(message);
        if (!shared && mounted) {
          showAppSnackBar(context, l10n.messageActionFailed, isError: true);
        }
      case 'info':
        await _showInfo(message, mine: mine);
      case 'delete':
        await _delete(message);
    }
  }

  Future<void> _forward(ChatMessage message) async {
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    final targets = conversation.forwardTargets;
    final target = await showModalBottomSheet<Conversation>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l10n.messageForwardTo,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
            ),
            for (final c in targets)
              ListTile(
                minTileHeight: 64,
                leading: InitialAvatar(
                  name: c.otherName,
                  userId: c.otherUserId,
                  color: AppTheme.tealDark,
                  radius: 22,
                ),
                title: Text(
                  c.otherName,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => Navigator.pop(sheet, c),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    final sent = await conversation.forward(message, target);
    if (!mounted) return;
    showAppSnackBar(
      context,
      sent ? l10n.messageForwarded(target.otherName) : l10n.messageActionFailed,
      isError: !sent,
    );
  }

  Future<void> _showInfo(ChatMessage message, {required bool mine}) {
    final l10n = context.l10n;
    final format = DateFormat.yMMMd(
      Localizations.localeOf(context).languageCode,
    ).add_jm();
    final readAt = message.readAt;
    Widget line(IconData icon, String label, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppTheme.tealDark),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(value, style: const TextStyle(fontSize: 17)),
    );
    return showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.messageInfo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            line(
              mine ? Icons.done_rounded : Icons.call_received_rounded,
              mine ? l10n.messageInfoSent : l10n.messageInfoReceived,
              format.format(message.sentAt),
            ),
            if (mine)
              line(
                Icons.done_all_rounded,
                l10n.messageRead,
                readAt != null
                    ? format.format(readAt)
                    : message.isRead
                    ? l10n.messageRead
                    : l10n.messageInfoNotRead,
              ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l10n.closeButton),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(ChatMessage message) async {
    final l10n = context.l10n;
    final conversation = context.read<ConversationViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.messageDeleteTitle),
        content: Text(l10n.messageDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.sosRed),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.messageDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await conversation.deleteForEveryone(message);
    if (!deleted && mounted) {
      showAppSnackBar(context, l10n.messageActionFailed, isError: true);
    }
  }

  /// Messages and calls, newest first (the list grows upwards).
  static List<_Item> _timeline(ConversationViewModel conversation) => <_Item>[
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

    final onTop = (ModalRoute.of(context)?.isCurrent ?? false) || _sheetOpen;
    if (ConversationView.isOnTop.value != onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ConversationView.isOnTop.value = onTop;
      });
    }

    return Stack(
      children: [
        _buildScaffold(context, conversation, speech, speechProblem),
        // Holding to talk: the screen dims with the sound bubble, Cancel
        // and Convert to text, as in WeChat.
        if (_holding && conversation.isRecording)
          Positioned.fill(
            child: IgnorePointer(
              child: _HoldOverlay(
                zone: _zone,
                length: conversation.recordedDuration,
                level: conversation.soundLevel,
                canConvert: conversation.canConvertToText,
                cancelKey: _cancelKey,
                convertKey: _convertKey,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    ConversationViewModel conversation,
    SpeechInputViewModel speech,
    String? speechProblem,
  ) {
    final l10n = context.l10n;
    final timeline = _timeline(conversation);
    final locale = Localizations.localeOf(context).languageCode;
    final calls = context.watch<CallViewModel?>();
    final canCall =
        calls != null &&
        calls.isAvailable &&
        conversation.canSend &&
        !calls.isActive;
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
                                myReaction: conversation.myReaction(message),
                                onOptions: (anchor) => _showOptions(
                                  message,
                                  mine: conversation.isMine(message),
                                  anchor: anchor,
                                ),
                                onReactionTap: () => conversation.react(
                                  message,
                                  conversation.myReaction(message) ?? '',
                                ),
                              )
                            : _CallEntry(
                                call: call!,
                                mine:
                                    call.callerUserId == conversation.myUserId,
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
            if (conversation.isConverting)
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.convertingVoice,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
            else if (conversation.isRecording && !_holding)
              _RecordingBar(
                length: conversation.recordedDuration,
                onDelete: conversation.cancelRecording,
                onSend: _sendRecording,
              )
            else ...[
              if (conversation.replyingTo case final reply?)
                _ReplyBar(
                  sender: conversation.isMine(reply)
                      ? l10n.replyYou
                      : reply.senderName,
                  text: conversation.replyPreview,
                  onClose: conversation.cancelReply,
                ),
              _Composer(
                controller: _controller,
                focusNode: _focus,
                listening: speech.isListening,
                busy: conversation.isSending || conversation.isConverting,
                voiceMode: _voiceMode && conversation.canRecordVoice,
                onToggleMode: conversation.canRecordVoice
                    ? _toggleVoiceMode
                    : null,
                holdBar: _HoldToTalkBar(
                  holding: _holding,
                  onDown: _holdDown,
                  onMove: _holdMove,
                  onUp: (_) => _holdUp(),
                  onLost: (_) => _holdUp(lost: true),
                  // TalkBack: a double tap records with the Send button.
                  onTap: _startRecording,
                ),
                onChanged: () => _dictated = false,
                onAttach: _attach,
                onCamera: _camera,
                // One microphone, as in Telegram: tap it to choose speaking
                // to type or a voice message.
                onVoice: speech.isListening
                    ? speech.stop
                    : conversation.canRecordVoice
                    ? _chooseMic
                    : () => speech.start(_dictate),
                onSend: _send,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One message or one call in the conversation.
typedef _Item = ({DateTime at, ChatMessage? message, CallRecord? call});

/// A call in the conversation, as in Telegram: a bubble on the caller's
/// side with "Outgoing voice call" (or incoming, missed) in bold, a small
/// arrow with the time and how long it lasted, and a phone or camera icon
/// on the right. Tapping it calls back the same way.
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
    final arrow = mine
        ? Icons.call_made_rounded
        : answered
        ? Icons.call_received_rounded
        : Icons.call_missed_rounded;
    final title = mine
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
    final time = DateFormat.jm(Localizations.localeOf(context).languageCode)
        .format(call.createdAt);
    // On my teal bubble everything is white; on theirs, green when it went
    // through and red when it was missed or not answered.
    final background = mine ? AppTheme.tealDark : Colors.white;
    final text = mine ? Colors.white : AppTheme.navy;
    final faint = mine ? const Color(0xFFD5F5EF) : AppTheme.mutedText;
    final arrowColour = mine
        ? (answered ? Colors.white : const Color(0xFFFFCDD2))
        : (answered ? AppTheme.safeGreen : AppTheme.sosRed);
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 4),
      bottomRight: Radius.circular(mine ? 4 : 18),
    );

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          child: Semantics(
            button: onCallBack != null,
            label: [title, time, ?detail].join(', '),
            hint: onCallBack == null ? null : l10n.callBackHint,
            excludeSemantics: true,
            child: Material(
              color: background,
              borderRadius: radius,
              elevation: 0.5,
              child: InkWell(
                borderRadius: radius,
                onTap: onCallBack,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: missed ? AppTheme.sosRed : text,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(arrow, size: 18, color: arrowColour),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    [time, ?detail].join(', '),
                                    style: TextStyle(
                                      color: faint,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Icon(
                        call.video
                            ? Icons.videocam_rounded
                            : Icons.call_rounded,
                        size: 30,
                        color: mine ? Colors.white : AppTheme.tealDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The message bar: a rounded field with attach and camera inside, and one
/// round microphone (speak to type, or a voice message) that becomes Send
/// once something is typed.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.listening,
    required this.busy,
    required this.onChanged,
    required this.onAttach,
    required this.onCamera,
    required this.onVoice,
    required this.onSend,
    required this.voiceMode,
    required this.onToggleMode,
    required this.holdBar,
  });

  /// "Hold to talk" is shown instead of the text field.
  final bool voiceMode;

  /// The button on the left that switches; `null` hides it.
  final VoidCallback? onToggleMode;

  final Widget holdBar;

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool listening;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onAttach;
  final VoidCallback onCamera;

  /// The microphone when nothing is typed: a choice of speaking to type or
  /// a voice message (or stops listening).
  final VoidCallback onVoice;

  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final toggle = onToggleMode == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: voiceMode ? l10n.switchToKeyboard : l10n.switchToVoice,
              iconSize: 30,
              color: AppTheme.navy,
              style: IconButton.styleFrom(minimumSize: const Size(48, 60)),
              onPressed: onToggleMode,
              icon: Icon(
                voiceMode
                    ? Icons.keyboard_alt_outlined
                    : Icons.keyboard_voice_outlined,
              ),
            ),
          );
    if (voiceMode) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
        child: Row(
          children: [
            ?toggle,
            Expanded(child: holdBar),
            const SizedBox(width: 4),
            IconButton(
              tooltip: l10n.attachTooltip,
              iconSize: 32,
              color: AppTheme.navy,
              style: IconButton.styleFrom(minimumSize: const Size(52, 60)),
              onPressed: busy ? null : onAttach,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(toggle == null ? 8 : 4, 6, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ?toggle,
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
                      focusNode: focusNode,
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
                  : listening
                  ? (
                      Icons.stop_rounded,
                      l10n.listeningTapToStop,
                      onVoice,
                      AppTheme.sosRed,
                    )
                  : (
                      Icons.mic_rounded,
                      l10n.micButton,
                      busy ? null : onVoice,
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

/// Where the finger is while holding to talk.
enum _HoldZone { send, cancel, convert }

/// The wide "Hold to talk" bar (WeChat style): recording starts the moment
/// a finger touches it and ends when it is lifted. With TalkBack a double
/// tap starts a recording that is sent with the Send button instead.
class _HoldToTalkBar extends StatelessWidget {
  const _HoldToTalkBar({
    required this.holding,
    required this.onDown,
    required this.onMove,
    required this.onUp,
    required this.onLost,
    required this.onTap,
  });

  final bool holding;
  final PointerDownEventListener onDown;
  final PointerMoveEventListener onMove;
  final PointerUpEventListener onUp;
  final PointerCancelEventListener onLost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: l10n.holdToTalk,
      hint: l10n.holdToTalkHint,
      onTap: onTap,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: onDown,
        onPointerMove: onMove,
        onPointerUp: onUp,
        onPointerCancel: onLost,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: holding ? const Color(0xFFDCE3E1) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 4),
            ],
          ),
          child: Text(
            holding ? l10n.releaseToSend : l10n.holdToTalk,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

/// Over the whole screen while holding to talk: the screen dims, a bubble
/// shows sound bars that move with the voice and the length so far, with
/// Cancel on the left and Convert to text on the right. The circle under
/// the finger grows and turns white, and the words at the bottom say what
/// letting go will do.
class _HoldOverlay extends StatelessWidget {
  const _HoldOverlay({
    required this.zone,
    required this.length,
    required this.level,
    required this.canConvert,
    required this.cancelKey,
    required this.convertKey,
  });

  final _HoldZone zone;
  final Duration length;
  final double level;
  final bool canConvert;
  final GlobalKey cancelKey;
  final GlobalKey convertKey;

  /// The shape of the bars, so they look like a voice and not a block.
  static const List<double> _shape = [
    0.35,
    0.6,
    0.9,
    0.55,
    1,
    0.7,
    0.45,
    0.8,
    0.5,
    0.95,
    0.6,
    0.4,
    0.75,
    0.5,
    0.3,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final quick = reduce ? Duration.zero : const Duration(milliseconds: 160);
    final width = MediaQuery.sizeOf(context).width;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final (bubble, label) = switch (zone) {
      _HoldZone.send => (AppTheme.tealDark, l10n.releaseToSend),
      _HoldZone.cancel => (AppTheme.sosRed, l10n.releaseToCancel),
      _HoldZone.convert => (Colors.white, l10n.releaseToConvert),
    };
    final barColour = zone == _HoldZone.convert ? AppTheme.navy : Colors.white;
    // The bars move every 200 ms with how loud the voice is.
    final phase = length.inMilliseconds ~/ 200;

    Widget circle({
      required GlobalKey key,
      required IconData icon,
      required String text,
      required bool active,
    }) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox.square(
          dimension: 92,
          child: Center(
            child: AnimatedContainer(
              key: key,
              duration: quick,
              width: active ? 92 : 72,
              height: active ? 92 : 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? Colors.white : const Color(0x55FFFFFF),
              ),
              child: Icon(
                icon,
                size: active ? 40 : 32,
                color: active ? AppTheme.navy : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Material(
        type: MaterialType.transparency,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: quick,
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: ColoredBox(
            color: const Color(0xB3000000),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // The sound bubble, with its little tail.
                AnimatedContainer(
                  duration: quick,
                  width: zone == _HoldZone.convert ? width * 0.8 : 220,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: bubble,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < _shape.length; i++)
                              AnimatedContainer(
                                duration: reduce
                                    ? Duration.zero
                                    : const Duration(milliseconds: 190),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                width: 5,
                                height:
                                    6 +
                                    38 *
                                        level *
                                        _shape[(i + phase) % _shape.length],
                                decoration: BoxDecoration(
                                  color: barColour,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatVoiceLength(length),
                        style: TextStyle(
                          color: barColour,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                CustomPaint(
                  size: const Size(20, 10),
                  painter: _TailPainter(bubble),
                ),
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      circle(
                        key: cancelKey,
                        icon: Icons.close_rounded,
                        text: l10n.cancelButton,
                        active: zone == _HoldZone.cancel,
                      ),
                      if (canConvert)
                        circle(
                          key: convertKey,
                          icon: Icons.text_fields_rounded,
                          text: l10n.convertToText,
                          active: zone == _HoldZone.convert,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // The dome over the bar: lit while letting go will send.
                AnimatedContainer(
                  duration: quick,
                  width: double.infinity,
                  height: 110 + bottom,
                  padding: EdgeInsets.only(bottom: bottom),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: zone == _HoldZone.send
                        ? const Color(0xFFE8EEEC)
                        : const Color(0x40FFFFFF),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.elliptical(width, 90),
                    ),
                  ),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    size: 40,
                    color: zone == _HoldZone.send
                        ? AppTheme.tealDark
                        : Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The small point under the sound bubble.
class _TailPainter extends CustomPainter {
  const _TailPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.colour != colour;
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
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.myReaction,
    required this.onOptions,
    required this.onReactionTap,
  });

  final ChatMessage message;
  final bool mine;

  /// This user's emoji on the message, if any.
  final String? myReaction;

  /// Long-press: the menu, placed next to the bubble ([anchor]).
  final void Function(Rect anchor) onOptions;

  /// Tapping the reactions under the bubble takes this user's one away.
  final VoidCallback onReactionTap;

  /// Whether the message this one answers was sent by this user.
  bool _quotedIsMine(ConversationViewModel conversation) {
    final quoted = conversation.messages
        .where((m) => m.messageId == message.replyToId)
        .firstOrNull;
    return quoted != null && conversation.isMine(quoted);
  }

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
    final deleted = message.deleted;
    final bytes = deleted ? null : message.attachmentBytes;
    final emojis = {...message.reactions.values};

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      // Long-press for reactions, reply, copy, forward, the scam check and
      // more, as in WhatsApp.
      child: Builder(
        builder: (bubble) => Semantics(
          onLongPressHint: deleted ? null : l10n.messageOptionsHint,
          child: GestureDetector(
            onLongPress: deleted
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    final box = bubble.findRenderObject() as RenderBox?;
                    if (box == null || !box.hasSize) return;
                    onOptions(box.localToGlobal(Offset.zero) & box.size);
                  },
            child: Column(
              crossAxisAlignment: mine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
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
                    boxShadow: const [
                      BoxShadow(color: Color(0x14000000), blurRadius: 2),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (deleted)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.block_rounded, size: 20, color: faint),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  mine
                                      ? l10n.messageDeletedByYou
                                      : l10n.messageDeleted,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: faint,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (message.forwarded && !deleted)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 2, 8, 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shortcut_rounded,
                                size: 16,
                                color: faint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.messageForwardedLabel,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontStyle: FontStyle.italic,
                                  color: faint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (message.isReply && !deleted)
                        _QuoteBox(
                          sender: _quotedIsMine(conversation)
                              ? l10n.replyYou
                              : message.replyToSender ?? '',
                          text: message.replyToText ?? '',
                          mine: mine,
                        ),
                      if (message.isPhoto && bytes != null)
                        _PhotoThumb(bytes: bytes)
                      else if (message.isFile && !deleted)
                        _FileCard(message: message, mine: mine)
                      else if (message.isVoice && !deleted)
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
                      if (risk != null && !deleted)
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
                                  const Icon(
                                    Icons.gpp_maybe,
                                    color: Colors.white,
                                  ),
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
                          if (!mine && !deleted) ...[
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
                // Reactions, as a small pill under the bubble.
                if (emojis.isNotEmpty)
                  Transform.translate(
                    offset: const Offset(0, -6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Material(
                        color: Colors.white,
                        elevation: 1,
                        shape: const StadiumBorder(
                          side: BorderSide(color: Color(0xFFE3E3E3)),
                        ),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: myReaction == null ? null : onReactionTap,
                          child: Semantics(
                            label: l10n.messageReactions(emojis.join(' ')),
                            hint: myReaction == null
                                ? null
                                : l10n.messageRemoveReaction,
                            excludeSemantics: true,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              child: Text(
                                [
                                  emojis.join(),
                                  if (message.reactions.length > 1)
                                    '${message.reactions.length}',
                                ].join(' '),
                                style: const TextStyle(
                                  fontSize: 17,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The quoted message at the top of a reply.
class _QuoteBox extends StatelessWidget {
  const _QuoteBox({
    required this.sender,
    required this.text,
    required this.mine,
  });

  final String sender;
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(2, 2, 2, 4),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: mine ? const Color(0x33000000) : const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: mine ? Colors.white : AppTheme.tealDark,
            width: 4,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sender,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: mine ? Colors.white : AppTheme.tealDark,
            ),
          ),
          Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              color: mine ? const Color(0xFFEFFBF8) : AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Above the message bar while answering a message, with a close button.
class _ReplyBar extends StatelessWidget {
  const _ReplyBar({
    required this.sender,
    required this.text,
    required this.onClose,
  });

  final String sender;
  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: const Border(
          left: BorderSide(color: AppTheme.tealDark, width: 5),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.reply_rounded, color: AppTheme.tealDark),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.replyingTo(sender),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.tealDark,
                  ),
                ),
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, color: AppTheme.navy),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.cancelReply,
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

/// One action in the message menu.
class _MenuItem {
  const _MenuItem(
    this.key,
    this.icon,
    this.label, {
    this.colour,
    this.dividerBefore = false,
  });

  final String key;
  final IconData icon;
  final String label;
  final Color? colour;
  final bool dividerBefore;
}

/// The WhatsApp-style menu next to a long-pressed message: a row of
/// emoji reactions, then a card of actions. It returns the action's key,
/// or `emoji:<emoji>` for a reaction.
class _MessageMenu extends StatelessWidget {
  const _MessageMenu({
    required this.anchor,
    required this.mine,
    required this.items,
    required this.reactions,
    required this.myReaction,
  });

  static const emojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
  static const _rowHeight = 52.0;

  final Rect anchor;
  final bool mine;
  final List<_MenuItem> items;
  final bool reactions;
  final String? myReaction;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final width = math.min(300.0, size.width - 24);
    final dividers = items.where((i) => i.dividerBefore).length;
    final menuHeight = items.length * _rowHeight + dividers * 9 + 16;
    final height = menuHeight + (reactions ? 66 : 0);
    final topLimit = padding.top + 8;
    final bottomLimit = size.height - padding.bottom - 8;
    // Below the message if it fits, otherwise above it.
    var top = anchor.bottom + 6;
    if (top + height > bottomLimit) top = anchor.top - 6 - height;
    top = top.clamp(topLimit, math.max(topLimit, bottomLimit - height));
    final left = mine ? size.width - width - 12 : 12.0;

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: width,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: bottomLimit - top),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: mine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (reactions) ...[
                    Material(
                      color: Colors.white,
                      elevation: 6,
                      shape: const StadiumBorder(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final emoji in emojis)
                              InkResponse(
                                radius: 26,
                                onTap: () =>
                                    Navigator.pop(context, 'emoji:$emoji'),
                                child: Container(
                                  width: 46,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: emoji == myReaction
                                      ? const BoxDecoration(
                                          color: Color(0xFFE0F2EF),
                                          shape: BoxShape.circle,
                                        )
                                      : null,
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Material(
                    color: Colors.white,
                    elevation: 8,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final item in items) ...[
                            if (item.dividerBefore)
                              const Divider(
                                height: 9,
                                indent: 16,
                                endIndent: 16,
                              ),
                            InkWell(
                              onTap: () => Navigator.pop(context, item.key),
                              child: SizedBox(
                                height: _rowHeight,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        item.icon,
                                        size: 26,
                                        color: item.colour ?? AppTheme.navy,
                                      ),
                                      const SizedBox(width: 18),
                                      Expanded(
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: item.colour == null
                                                ? FontWeight.w500
                                                : FontWeight.w700,
                                            color: item.colour ?? AppTheme.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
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

/// One choice under the microphone: a big icon, what it does and how.
class _MicChoice extends StatelessWidget {
  const _MicChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minVerticalPadding: 14,
    leading: Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(
        color: AppTheme.tealSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppTheme.tealDark, size: 30),
    ),
    title: Text(
      title,
      style: const TextStyle(
        color: AppTheme.navy,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    ),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 16)),
  );
}
