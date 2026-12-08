import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
import '../../viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import '../../../Data_layer/repository/Intent Repository/intent_rules.dart';
import '../../viewmodel/Chatbot ViewModel/chatbot_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../../viewmodel/Wake Word ViewModel/wake_word_viewmodel.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/chat_widgets.dart';
import '../Speech Input View/speech_input_panel.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/haptics.dart';
import 'command_destination.dart';

/// Opens the AI Assistant; [opening] is sent straight away, as if the user
/// had typed it (e.g. a "Try saying" tip).
Future<void> openChatbotView(
  NavigatorState navigator, {
  String? opening,
  bool listenNow = false,
}) => navigator.push(
  MaterialPageRoute<void>(
    builder: (_) => ChatbotView(opening: opening, listenNow: listenNow),
  ),
);

/// The AI Assistant: the well-being chat (Heng Siang Lun, UC-03, Figure
/// 4.5.7) that also takes tasks. It looks like the family chat: bubbles
/// with their time, grouped under the day, a rounded message bar whose
/// round button speaks until something is typed, then Send. Quick replies,
/// the chatbot's safeguards (call a trusted contact, support lines, SOS),
/// and for a task a card asking to confirm it before it runs.
class ChatbotView extends StatefulWidget {
  const ChatbotView({super.key, this.opening, this.listenNow = false});

  final String? opening;

  /// Start listening straight away ("Hi Po").
  final bool listenNow;

  /// Whether the assistant is showing ("Hi Po" then listens here).
  static bool get isOpen => _openCount > 0;
  static int _openCount = 0;

  /// Bumped to make an open assistant start listening.
  static final ValueNotifier<int> listenRequests = ValueNotifier(0);

  @override
  State<ChatbotView> createState() => _ChatbotViewState();
}

class _ChatbotViewState extends State<ChatbotView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
    ChatbotView._openCount++;
    ChatbotView.listenRequests.addListener(_listen);
    if (widget.listenNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
    }
    final opening = widget.opening;
    if (opening != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send(opening);
      });
    }
  }

  @override
  void dispose() {
    ChatbotView._openCount--;
    ChatbotView.listenRequests.removeListener(_listen);
    _controller.dispose();
    super.dispose();
  }

  /// Listens for the request after "Hi Po".
  void _listen() {
    if (!mounted) return;
    final speech = context.read<SpeechInputViewModel>();
    if (!speech.isListening) speech.start(_send);
  }

  void _send(String text) {
    if (text.trim().isEmpty) {
      // M2: nothing is processed (FR03_11).
      showAppSnackBar(context, context.l10n.chatbotMessageRequired);
      return;
    }
    _controller.clear();
    context.read<AssistantViewModel>().send(text);
  }

  Future<void> _confirm(AssistantViewModel assistant, CommandTurn turn) async {
    final destination = await assistant.confirm(turn);
    if (destination != null && mounted) {
      openCommandDestination(context, destination);
    }
  }

  Future<void> _choose(
    AssistantViewModel assistant,
    CommandTurn turn,
    int index,
  ) async {
    final destination = await assistant.choose(turn, index);
    if (destination != null && mounted) {
      openCommandDestination(context, destination);
    }
  }

  Future<void> _confirmClear() async {
    final l10n = context.l10n;
    final chatbot = context.read<ChatbotViewModel>();
    final assistant = context.read<AssistantViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatbotClearTitle),
        content: Text(l10n.chatbotClearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      assistant.clearTurns();
      await chatbot.clearHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chatbot = context.watch<ChatbotViewModel>();
    final assistant = context.watch<AssistantViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final messages = chatbot.messages;
    final name =
        context.watch<UserProfileViewModel>().preferredName ??
        context.watch<AuthenticationViewModel>().currentUser?.name;
    final greeting = name == null || name.isEmpty
        ? l10n.chatbotGreeting
        : l10n.chatbotGreetingNamed(name);
    final wakeWord = context.watch<WakeWordViewModel?>();
    // A set, so a favourite that is also an example shows once.
    final quickReplies = <String>{
      l10n.chatbotQuickLonely,
      l10n.chatbotQuickWorried,
      l10n.chatbotQuickHappy,
      l10n.chatbotQuickDay,
      // Tasks work here too: the user's favourite commands first.
      ...context.watch<UserProfileViewModel>().commonCommands,
      l10n.exampleCallDaughter,
      l10n.exampleNextReminder,
      // "Hi Po" can be switched from here too.
      if (wakeWord != null && wakeWord.isAvailable)
        wakeWord.isEnabled
            ? l10n.chatbotQuickWakeWordOff
            : l10n.chatbotQuickWakeWordOn,
    }.toList();
    // Only retry messages: "recognised" is clear from the new bubble.
    final speechMessage = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);

    // Chat replies and tasks, oldest first, each with when it happened.
    final latest = messages.isEmpty ? null : messages.last;
    // Only what just arrived animates, not older messages scrolled back.
    final shownAt = DateTime.now();
    bool isNew(DateTime at) =>
        shownAt.difference(at) < const Duration(seconds: 3);
    final timeline = <(DateTime, Widget)>[
      for (final record in messages)
        (
          record.createdAt,
          Appear(
            key: ValueKey('record-${record.recordId}'),
            animate: isNew(record.createdAt),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Bubble(
                  text: record.userMessage,
                  fromUser: true,
                  at: record.createdAt,
                ),
                _Bubble(
                  text: record.reply.text,
                  fromUser: false,
                  at: record.createdAt,
                ),
                // Safeguards stay under the latest reply only.
                if (record == latest) _Safeguards(record.reply),
              ],
            ),
          ),
        ),
      for (final (i, turn) in assistant.turns.indexed)
        (
          turn.at,
          Appear(
            key: ValueKey('turn-${turn.command.request.requestId}'),
            animate: isNew(turn.at),
            child: _CommandCard(
              turn: turn,
              // Several tasks from one message: the message is shown once.
              showMessage: !_sameMessage(
                i == 0 ? null : assistant.turns[i - 1],
                turn,
              ),
              busy: assistant.isBusy,
              onConfirm: () {
                Haptics.confirm();
                _confirm(assistant, turn);
              },
              onCancel: () {
                Haptics.select();
                assistant.cancel(turn);
              },
              onChoice: (index) => _choose(assistant, turn, index),
            ),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    // The day above its first message, as in the family chat.
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final dated = <Widget>[];
    DateTime? previous;
    for (final (at, item) in timeline) {
      if (previous == null ||
          previous.year != at.year ||
          previous.month != at.month ||
          previous.day != at.day) {
        dated.add(ChatDayChip(label: chatDayLabel(l10n, locale, at, now)));
      }
      dated.add(item);
      previous = at;
    }

    // Newest at the bottom: the list is reversed so it starts there.
    final items = <Widget>[
      // Design: "This chat is for emotional support only."
      Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3C4),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 2),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF7A3E00),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.chatbotDisclaimer,
                  style: const TextStyle(
                    color: Color(0xFF7A3E00),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      _Bubble(text: greeting, fromUser: false),
      if (messages.isEmpty && assistant.turns.isEmpty) ...[
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final reply in quickReplies)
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
                onPressed: assistant.isBusy ? null : () => _send(reply),
                child: Text(reply),
              ),
          ],
        ),
      ],
      ...dated,
      if (assistant.isBusy)
        const Padding(
          padding: EdgeInsets.all(8),
          child: LinearProgressIndicator(),
        ),
    ].reversed.toList();

    return Scaffold(
      backgroundColor: ChatStyle.background,
      appBar: AppBar(
        title: Row(
          children: [
            const _AssistantAvatar(radius: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.chatbotTitle, overflow: TextOverflow.ellipsis),
                  // Which assistant answers: Gemini, or the prepared
                  // replies (no key in this build, switched off, offline).
                  Row(
                    children: [
                      Icon(
                        assistant.usesAi
                            ? Icons.auto_awesome_rounded
                            : Icons.offline_bolt_outlined,
                        size: 16,
                        color: assistant.usesAi
                            ? const Color(0xFF7FE0D3)
                            : AppTheme.headerMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          assistant.usesAi
                              ? l10n.assistantModeAi
                              : l10n.assistantModeBasic,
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
              tooltip: l10n.chatbotClearTitle,
              onPressed: _confirmClear,
              icon: const Icon(Icons.delete_sweep_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                children: items,
              ),
            ),
            if (speech.isListening || speechMessage != null)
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
                        : speechMessage!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            // The message bar, as in the family chat: one round button that
            // listens until something is typed, then sends.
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
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 19),
                        decoration: InputDecoration(
                          hintText: l10n.chatbotHint,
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
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final hasText = value.text.isNotEmpty;
                      final (icon, tooltip, action, colour) = hasText
                          ? (
                              Icons.send_rounded,
                              l10n.sendCommandButton,
                              chatbot.isBusy
                                  ? null
                                  : () => _send(_controller.text),
                              AppTheme.tealDark,
                            )
                          : speech.isListening
                          ? (
                              Icons.stop_rounded,
                              l10n.listeningTapToStop,
                              speech.stop,
                              AppTheme.sosRed,
                            )
                          : (
                              Icons.mic_rounded,
                              l10n.chatbotSpeakTooltip,
                              () => speech.start(_send),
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
            ),
          ],
        ),
      ),
    );
  }
}

/// The AI Assistant's round picture, in the app's teal.
class _AssistantAvatar extends StatelessWidget {
  const _AssistantAvatar({this.radius = 20});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppTheme.teal,
        child: Icon(
          Icons.assistant_rounded,
          color: Colors.white,
          size: radius * 1.1,
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.fromUser, this.at});

  final String text;
  final bool fromUser;

  /// When it was said; shown small at the bottom, as in the family chat.
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final when = at;
    final foreground = fromUser ? Colors.white : AppTheme.navy;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 6),
        decoration: BoxDecoration(
          color: fromUser ? AppTheme.tealDark : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(fromUser ? 18 : 4),
            topRight: Radius.circular(fromUser ? 4 : 18),
            bottomLeft: const Radius.circular(18),
            bottomRight: const Radius.circular(18),
          ),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2)],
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
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w500),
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
    );
  }
}

/// M3 / M4: a call to the primary trusted contact, the support lines and
/// the SOS button, as the reply asks.
class _Safeguards extends StatelessWidget {
  const _Safeguards(this.reply);

  final ChatbotReply reply;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chatbot = context.read<ChatbotViewModel>();
    final contact = context.watch<ChatbotViewModel>().suggestedContact;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reply.suggestSos) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.sosRed,
              minimumSize: const Size.fromHeight(64),
            ),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.sos, size: 32),
            label: Text(l10n.chatbotGoToSos),
          ),
        ],
        if (reply.suggestContact) ...[
          const SizedBox(height: 8),
          if (contact != null)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.safeGreen,
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: () async {
                final opened = await chatbot.callSuggestedContact();
                if (!opened && context.mounted) {
                  showAppSnackBar(
                    context,
                    l10n.callNotInApp(contact.name),
                    isError: true,
                  );
                }
              },
              icon: const Icon(Icons.call),
              label: Text(l10n.callPrimaryButton(contact.name)),
            )
          else
            Text(l10n.chatbotNoContact, style: textTheme.bodyLarge),
        ],
        if (reply.showSupportLines) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.chatbotSupportLinesTitle,
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    '${l10n.chatbotSupportBefrienders}\n'
                    '${l10n.chatbotSupportTalianKasih}\n'
                    '${l10n.chatbotSupportEmergency}',
                    style: textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A task in the chat: what was asked, "Call Mei Ling?" with Yes / Cancel,
/// then what happened (or the choices when several matched).
class _CommandCard extends StatelessWidget {
  /// "Sorry it didn't work well": Give feedback or Not now.
  Widget _feedbackCard(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final waiting = turn.state == CommandTurnState.waiting;
    final declined = turn.state == CommandTurnState.cancelled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showMessage)
          _Bubble(text: turn.command.utterance, fromUser: true, at: turn.at),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.orangeSurface,
            border: Border.all(
              color: AppTheme.orange.withValues(alpha: 0.4),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    declined
                        ? Icons.check_circle_rounded
                        : Icons.sentiment_dissatisfied_rounded,
                    color: declined ? AppTheme.mutedText : AppTheme.orangeDark,
                    size: 32,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (declined)
                            Text(
                              l10n.feedbackDeclined,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppTheme.navy,
                              ),
                            )
                          else if (turn.state == CommandTurnState.done)
                            Text(
                              turn.result?.message ?? l10n.openingFeedback,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppTheme.navy,
                              ),
                            )
                          else ...[
                            Text(
                              l10n.feedbackOfferTitle,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppTheme.navy,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.feedbackOfferBody,
                              style: const TextStyle(
                                color: AppTheme.navy,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (waiting) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: busy ? null : onConfirm,
                  icon: const Icon(Icons.rate_review_rounded),
                  label: Text(l10n.feedbackGive),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: onCancel,
                  child: Text(l10n.feedbackNotNow),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  const _CommandCard({
    this.showMessage = true,
    required this.turn,
    required this.busy,
    required this.onConfirm,
    required this.onCancel,
    required this.onChoice,
  });

  final CommandTurn turn;

  /// Show what the user said above the task (not for the second task of
  /// the same message).
  final bool showMessage;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final void Function(int index) onChoice;

  /// A complaint about the app: the offer to give feedback.
  bool get _isFeedback =>
      turn.command.request.actionName == AssistantAction.openFeedback;

  @override
  Widget build(BuildContext context) {
    if (_isFeedback) return _feedbackCard(context);
    final l10n = context.l10n;
    final result = turn.result;
    final (icon, colour, text) = switch (turn.state) {
      CommandTurnState.waiting || CommandTurnState.running => (
        Icons.task_alt_rounded,
        AppTheme.navy,
        context.read<AssistantViewModel>().questionFor(turn),
      ),
      CommandTurnState.cancelled => (
        Icons.cancel_rounded,
        AppTheme.mutedText,
        l10n.commandCancelledInChat,
      ),
      CommandTurnState.done => switch (result?.status) {
        ActionStatus.success => (
          Icons.check_circle_rounded,
          AppTheme.safeGreen,
          result!.message,
        ),
        ActionStatus.clarification => (
          Icons.help_rounded,
          AppTheme.navy,
          result!.message,
        ),
        ActionStatus.cancelled => (
          Icons.cancel_rounded,
          AppTheme.mutedText,
          result!.message,
        ),
        _ => (Icons.error_rounded, AppTheme.sosRed, result?.message ?? ''),
      },
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showMessage)
          _Bubble(text: turn.command.utterance, fromUser: true, at: turn.at),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppTheme.border, width: 1.5),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: colour, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        text,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: AppTheme.navy),
                      ),
                    ),
                  ),
                ],
              ),
              if (turn.state == CommandTurnState.waiting) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: onCancel,
                        child: Text(l10n.cancelButton),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: busy ? null : onConfirm,
                        child: Text(l10n.confirmYesButton),
                      ),
                    ),
                  ],
                ),
              ],
              if (turn.state == CommandTurnState.running)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
              for (final (index, option) in turn.options.indexed) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: busy ? null : () => onChoice(index),
                  child: Text(option),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// [b] came from the same message as [a] (asked together).
bool _sameMessage(CommandTurn? a, CommandTurn b) =>
    a != null &&
    a.command.utterance == b.command.utterance &&
    b.at.difference(a.at).abs() < const Duration(seconds: 2);
