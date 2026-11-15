import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
import '../../viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import '../../viewmodel/Chatbot ViewModel/chatbot_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Speech Input View/speech_input_panel.dart';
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
/// 4.5.7) that also takes tasks. Large bubbles, typed or spoken messages,
/// quick replies, the chatbot's safeguards (call a trusted contact, support
/// lines, SOS), and for a task a card asking to confirm it before it runs.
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
    }.toList();
    // Only retry messages: "recognised" is clear from the new bubble.
    final speechMessage = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);

    // Chat replies and tasks, oldest first.
    final latest = messages.isEmpty ? null : messages.last;
    final timeline = <(DateTime, Widget)>[
      for (final record in messages)
        (
          record.createdAt,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Bubble(text: record.userMessage, fromUser: true),
              _Bubble(text: record.reply.text, fromUser: false),
              // Safeguards stay under the latest reply only.
              if (record == latest) _Safeguards(record.reply),
            ],
          ),
        ),
      for (final turn in assistant.turns)
        (
          turn.at,
          _CommandCard(
            turn: turn,
            busy: assistant.isBusy,
            onConfirm: () => _confirm(assistant, turn),
            onCancel: () => assistant.cancel(turn),
            onChoice: (index) => _choose(assistant, turn, index),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    // Newest at the bottom: the list is reversed so it starts there.
    final items = <Widget>[
      // Design: "This chat is for emotional support only."
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.orangeSurface,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: AppTheme.orangeDark),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.chatbotDisclaimer,
                style: const TextStyle(color: Color(0xFF7A3E00), fontSize: 17),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _Bubble(text: greeting, fromUser: false),
      if (messages.isEmpty && assistant.turns.isEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final reply in quickReplies)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  backgroundColor: AppTheme.orangeSurface,
                  foregroundColor: const Color(0xFF7A3E00),
                  side: const BorderSide(color: AppTheme.orange, width: 2),
                ),
                onPressed: assistant.isBusy ? null : () => _send(reply),
                child: Text(reply),
              ),
          ],
        ),
      ],
      for (final (_, item) in timeline) item,
      if (assistant.isBusy)
        const Padding(
          padding: EdgeInsets.all(8),
          child: LinearProgressIndicator(),
        ),
    ].reversed.toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.orangeDark,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.chatbotTitle),
            Text(
              l10n.chatbotSubtitle,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              iconSize: 32,
              tooltip: l10n.chatbotClearTitle,
              onPressed: _confirmClear,
              icon: const Icon(Icons.delete_sweep),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                reverse: true,
                padding: const EdgeInsets.all(16),
                children: items,
              ),
            ),
            if (speech.isListening || speechMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton.filled(
                    iconSize: 32,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(56, 56),
                      // Orange like the chat, so it is not taken for the
                      // navy "Tap to speak" command button.
                      backgroundColor: speech.isListening
                          ? Theme.of(context).colorScheme.error
                          : AppTheme.orangeDark,
                    ),
                    tooltip: speech.isListening
                        ? l10n.listeningTapToStop
                        : l10n.chatbotSpeakTooltip,
                    onPressed: speech.isListening
                        ? speech.stop
                        : () => speech.start(_send),
                    icon: Icon(speech.isListening ? Icons.stop : Icons.mic),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: l10n.chatbotHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    iconSize: 32,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(56, 56),
                      backgroundColor: AppTheme.orangeDark,
                    ),
                    tooltip: l10n.sendCommandButton,
                    onPressed: chatbot.isBusy
                        ? null
                        : () => _send(_controller.text),
                    icon: const Icon(Icons.send),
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;

  @override
  Widget build(BuildContext context) {
    // Design: navy bubbles for the user; white ones with the companion's
    // orange heart for replies.
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.75,
      ),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fromUser ? AppTheme.navy : Colors.white,
        border: fromUser ? null : Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(fromUser ? 18 : 4),
          bottomRight: Radius.circular(fromUser ? 4 : 18),
        ),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: fromUser ? Colors.white : AppTheme.navy),
      ),
    );
    if (fromUser) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.only(right: 8, bottom: 8),
            decoration: const BoxDecoration(
              color: AppTheme.orangeDark,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
        Flexible(child: bubble),
      ],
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
                  showAppSnackBar(context, l10n.dialFailed, isError: true);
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
  const _CommandCard({
    required this.turn,
    required this.busy,
    required this.onConfirm,
    required this.onCancel,
    required this.onChoice,
  });

  final CommandTurn turn;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final void Function(int index) onChoice;

  @override
  Widget build(BuildContext context) {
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
        _Bubble(text: turn.command.utterance, fromUser: true),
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
