import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Chat ViewModel/caregiver_chat_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../Check In View/check_request_card.dart' show AskAreYouOkButton;
import '../Home View/caregiver_home_view.dart'
    show CallElderlyButton, callElderlyFromApp, openPersonDetails;
import '../Shared Widgets/app_snack_bar.dart';
import '../../viewmodel/Check Request ViewModel/check_request_viewmodel.dart';
import '../Wellbeing View/wellbeing_summary_view.dart'
    show openWellbeingSummaryView;
import '../Messaging View/conversation_view.dart';

import 'package:intl/intl.dart';

import '../Shared Widgets/chat_widgets.dart';
import '../Shared Widgets/haptics.dart';
import '../Speech Input View/speech_input_panel.dart';

/// Opens the caregiver's AI Assistant; [listenNow] (after "Hi Po") starts
/// listening for the question straight away.
Future<void> openCaregiverChatView(
  NavigatorState navigator, {
  bool listenNow = false,
}) => navigator.push(
  MaterialPageRoute<void>(
    builder: (_) => CaregiverChatView(listenNow: listenNow),
  ),
);

/// The caregiver's AI Assistant: ask about looking after an older family
/// member or using PulseChat. A plain chat: no SOS, well-being tracking or
/// tasks, unlike the elderly user's assistant.
class CaregiverChatView extends StatefulWidget {
  const CaregiverChatView({super.key, this.listenNow = false});

  /// Listen for the question as soon as it opens ("Hi Po").
  final bool listenNow;

  static int _openCount = 0;

  /// Whether the page is open (so "Hi Po" listens there instead).
  static bool get isOpen => _openCount > 0;

  /// "Hi Po" said while the page is open: listen again.
  static final ValueNotifier<int> listenRequests = ValueNotifier(0);

  @override
  State<CaregiverChatView> createState() => _CaregiverChatViewState();
}

class _CaregiverChatViewState extends State<CaregiverChatView> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
    CaregiverChatView._openCount++;
    CaregiverChatView.listenRequests.addListener(_listen);
    // The microphone shows while nothing is typed, Send once there is.
    _text.addListener(_typedChanged);
    if (widget.listenNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
    }
  }

  void _typedChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CaregiverChatView._openCount--;
    CaregiverChatView.listenRequests.removeListener(_listen);
    _text.removeListener(_typedChanged);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Listens for the question (the microphone, or after "Hi Po"); what
  /// was said is sent.
  void _listen() {
    if (!mounted || !context.read<CaregiverChatViewModel>().isAvailable) {
      return;
    }
    final speech = context.read<SpeechInputViewModel>();
    if (!speech.isListening) speech.start(_send);
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    Haptics.select();
    _text.clear();
    final chat = context.read<CaregiverChatViewModel>();
    final sending = chat.send(text);
    _toEnd();
    await sending;
    _toEnd();
    // "Call Soon", "open Soon's report": done now.
    final command = chat.takeCommand();
    if (command != null && mounted) {
      await runCaregiverAction(context, command);
    }
  }

  /// Shows the newest message (at the bottom: the list starts there).
  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chat = context.watch<CaregiverChatViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final listening = speech.isListening;
    final speechMessage = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);
    final typed = _text.text.trim().isNotEmpty;
    final messages = chat.messages;
    final suggestions = [
      l10n.careChatSuggestFalls,
      l10n.careChatSuggestSafeZone,
      l10n.careChatSuggestScams,
    ];
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final maxWidth = MediaQuery.sizeOf(context).width * 0.82;

    // Buttons sit under their reply, as wide as a bubble.
    Widget underReply(Widget child) => Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: child,
        ),
      ),
    );

    // Oldest first, each day under its label, as in the family chat.
    final dated = <Widget>[];
    DateTime? previous;
    for (final m in messages) {
      if (previous == null ||
          previous.year != m.at.year ||
          previous.month != m.at.month ||
          previous.day != m.at.day) {
        dated.add(ChatDayChip(label: chatDayLabel(l10n, locale, m.at, now)));
      }
      previous = m.at;
      if (m.failed) {
        dated.add(
          _Bubble(
            text: l10n.careChatFailed,
            fromUser: false,
            at: m.at,
            failed: true,
            onRetry: chat.retry,
          ),
        );
        continue;
      }
      dated.add(_Bubble(text: m.text, fromUser: m.fromUser, at: m.at));
      if (m.actions.isNotEmpty) {
        dated.add(underReply(_ActionButtons(actions: m.actions)));
      }
      // Turning off someone's alerts: only when confirmed.
      if (m.confirm case final change?) {
        dated.add(
          underReply(
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.sosRed,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: chat.isBusy ? null : () => chat.applySetting(change),
              icon: const Icon(Icons.notifications_off_rounded),
              label: Text(l10n.careSettingTurnOff),
            ),
          ),
        );
      }
      // A setting just changed: put it back.
      if (m.undo case final change?) {
        dated.add(
          underReply(
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: chat.isBusy
                    ? null
                    : () => chat.applySetting(change, quiet: true),
                icon: const Icon(Icons.undo_rounded),
                label: Text(l10n.careSettingUndo),
              ),
            ),
          ),
        );
      }
    }

    // Newest at the bottom: the list is reversed so it starts there.
    final items = <Widget>[
      // Who this is, what it can do, and what it cannot.
      _Bubble(text: l10n.careChatWelcome, fromUser: false),
      if (!chat.isAvailable)
        _Bubble(text: l10n.careChatUnavailable, fromUser: false, failed: true),
      if (messages.isEmpty && chat.isAvailable) ...[
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in suggestions)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.navy,
                  side: const BorderSide(color: AppTheme.tealDark, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: chat.isBusy ? null : () => _send(s),
                child: Text(s),
              ),
          ],
        ),
      ],
      ...dated,
      // Answering: a "Thinking..." bubble, as a person typing.
      if (chat.isBusy)
        _Bubble(text: l10n.careChatThinking, fromUser: false, typing: true),
    ].reversed.toList();

    // The round button: Send once something is typed, otherwise speak.
    final (
      IconData icon,
      String tooltip,
      VoidCallback? action,
      Color colour,
    ) = typed
        ? (
            Icons.send_rounded,
            l10n.careChatSend,
            chat.isAvailable && !chat.isBusy ? () => _send(_text.text) : null,
            AppTheme.tealDark,
          )
        : listening
        ? (
            Icons.stop_rounded,
            l10n.listeningTapToStop,
            speech.stop,
            AppTheme.sosRed,
          )
        : (
            Icons.mic_rounded,
            l10n.chatbotSpeakTooltip,
            chat.isAvailable && !chat.isBusy ? _listen : null,
            AppTheme.tealDark,
          );

    return Scaffold(
      backgroundColor: ChatStyle.background,
      appBar: AppBar(
        title: Row(
          children: [
            const ExcludeSemantics(
              child: CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.teal,
                child: Icon(
                  Icons.assistant_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.wellbeingChatLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: Color(0xFF7FE0D3),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n.assistantModeAi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              iconSize: 30,
              tooltip: l10n.careChatClear,
              onPressed: chat.isBusy ? null : chat.clear,
              icon: const Icon(Icons.delete_sweep_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                children: items,
              ),
            ),
            // What is being heard, or why it could not be.
            if (listening || speechMessage != null)
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    listening
                        ? (speech.words.isEmpty
                              ? l10n.careChatListening
                              : '"${speech.words}"')
                        : speechMessage!,
                    style: TextStyle(
                      color: listening ? AppTheme.tealDark : AppTheme.sosRed,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            // The message bar, as in the family chat.
            Padding(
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
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: TextField(
                        controller: _text,
                        enabled: chat.isAvailable,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 19),
                        decoration: InputDecoration(
                          hintText: l10n.careChatHint,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: tooltip,
                    iconSize: 30,
                    style: IconButton.styleFrom(
                      backgroundColor: colour,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(60, 60),
                    ),
                    onPressed: action,
                    icon: Icon(icon),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Does [action] for the person: call or video call, open the chat, the
/// report or the Details page, or ask "Are you OK?" (said when sent).
Future<void> runCaregiverAction(
  BuildContext context,
  CaregiverAction action,
) async {
  final l10n = context.l10n;
  final link = context
      .read<CaregiverHomeViewModel>()
      .linkedElderly
      .where((l) => l.linkId == action.linkId)
      .firstOrNull;
  if (link == null) return;
  final navigator = Navigator.of(context);
  switch (action.kind) {
    case CaregiverActionKind.call:
      await callElderlyFromApp(context, link);
    case CaregiverActionKind.videoCall:
      await callElderlyFromApp(context, link, video: true);
    case CaregiverActionKind.chat:
      final conversation = context
          .read<MessagingViewModel>()
          .conversations
          .where((c) => c.link.linkId == link.linkId)
          .firstOrNull;
      if (conversation != null) {
        await openConversationView(navigator, conversation);
      }
    case CaregiverActionKind.report:
      await openWellbeingSummaryView(navigator, link);
    case CaregiverActionKind.details:
      await openPersonDetails(context, link);
    case CaregiverActionKind.askOk:
      final sent = await context.read<CheckRequestViewModel>().ask(link);
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        sent ? l10n.checkAskSent(link.elderlyName) : l10n.errorGeneric,
        isError: !sent,
      );
  }
}

/// The buttons Gemini (or the phone) suggested under an answer: open the
/// report, call, chat, ask "Are you OK?" or open the Details page, each
/// for one person the caregiver looks after. Only the caregiver's tap does
/// anything.
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.actions});

  final List<CaregiverAction> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final chats = context.watch<MessagingViewModel>().conversations;
    final buttons = <Widget>[];
    for (final action in actions) {
      final link = home.linkedElderly
          .where((l) => l.linkId == action.linkId)
          .firstOrNull;
      if (link == null) continue;
      final name = link.elderlyName;
      final Widget? button = switch (action.kind) {
        CaregiverActionKind.call => CallElderlyButton(link: link),
        CaregiverActionKind.videoCall => FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.safeGreen,
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: () => runCaregiverAction(context, action),
          icon: const Icon(Icons.videocam_rounded),
          label: Text(l10n.careChatVideoCall(name)),
        ),
        CaregiverActionKind.askOk => AskAreYouOkButton(link: link),
        CaregiverActionKind.chat => switch (chats
            .where((c) => c.link.linkId == link.linkId)
            .firstOrNull) {
          final conversation? => FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: () =>
                openConversationView(Navigator.of(context), conversation),
            icon: const Icon(Icons.chat_rounded),
            label: Text(l10n.careChatOpenChat(name)),
          ),
          null => null,
        },
        CaregiverActionKind.report => OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: () =>
              openWellbeingSummaryView(Navigator.of(context), link),
          icon: const Icon(Icons.insights_rounded),
          label: Text(l10n.careChatOpenReport(name)),
        ),
        CaregiverActionKind.details => OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: () => openPersonDetails(context, link),
          icon: const Icon(Icons.person_search_rounded),
          label: Text(l10n.careChatOpenDetails(name)),
        ),
      };
      if (button != null) buttons.add(button);
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, button) in buttons.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            button,
          ],
        ],
      ),
    );
  }
}

/// A message, shaped like the family chat's: the caregiver's on the right
/// in teal, the assistant's on the left in white, each with its time.
/// Press and hold to copy it.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.fromUser,
    this.at,
    this.failed = false,
    this.typing = false,
    this.onRetry,
  });

  final String text;
  final bool fromUser;

  /// When it was said; shown small at the bottom.
  final DateTime? at;
  final bool failed;

  /// "Thinking...": the assistant is answering.
  final bool typing;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final when = at;
    final foreground = fromUser ? Colors.white : AppTheme.navy;
    final background = fromUser
        ? AppTheme.tealDark
        : failed
        ? const Color(0xFFFFF1E6)
        : Colors.white;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: typing
            ? null
            : () {
                Clipboard.setData(ClipboardData(text: text));
                Haptics.select();
                showAppSnackBar(context, l10n.messageCopied);
              },
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(fromUser ? 18 : 4),
              topRight: Radius.circular(fromUser ? 4 : 18),
              bottomLeft: const Radius.circular(18),
              bottomRight: const Radius.circular(18),
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 2),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: typing ? AppTheme.mutedText : foreground,
                    fontWeight: FontWeight.w500,
                    fontStyle: typing ? FontStyle.italic : null,
                  ),
                ),
              ),
              if (onRetry != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.careChatRetry),
                  ),
                ),
              if (when != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    DateFormat.jm(Localizations.localeOf(context).languageCode)
                        .format(when),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: fromUser ? Colors.white : AppTheme.mutedText,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
