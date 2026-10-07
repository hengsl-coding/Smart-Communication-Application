import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Chatbot ViewModel/chatbot_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Speech Input View/speech_input_panel.dart';

/// Opens the well-being chat; [opening] is what the user told the voice
/// assistant (answered straight away when it expresses a feeling).
Future<void> openChatbotView(NavigatorState navigator, {String? opening}) =>
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => ChatbotView(opening: opening)),
    );

/// Well-being chat (Heng Siang Lun, UC-03, Figure 4.5.7): large message
/// bubbles, typed or spoken messages, quick replies, and the safeguards
/// (call a trusted contact, support lines, SOS) under replies that need
/// them.
class ChatbotView extends StatefulWidget {
  const ChatbotView({super.key, this.opening});

  final String? opening;

  @override
  State<ChatbotView> createState() => _ChatbotViewState();
}

class _ChatbotViewState extends State<ChatbotView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
    final opening = widget.opening;
    if (opening != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ChatbotViewModel>().open(opening: opening);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    _controller.clear();
    context.read<ChatbotViewModel>().send(text);
  }

  Future<void> _confirmClear() async {
    final l10n = context.l10n;
    final chatbot = context.read<ChatbotViewModel>();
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
    if (confirmed == true) await chatbot.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chatbot = context.watch<ChatbotViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final messages = chatbot.messages;
    final name =
        context.watch<UserProfileViewModel>().preferredName ??
        context.watch<AuthenticationViewModel>().currentUser?.name;
    final greeting = name == null || name.isEmpty
        ? l10n.chatbotGreeting
        : l10n.chatbotGreetingNamed(name);
    final quickReplies = [
      l10n.chatbotQuickLonely,
      l10n.chatbotQuickWorried,
      l10n.chatbotQuickHappy,
      l10n.chatbotQuickDay,
    ];
    // Only retry messages: "recognised" is clear from the new bubble.
    final speechMessage = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);

    // Newest at the bottom: the list is reversed so it starts there.
    final items = <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.chatbotDisclaimer,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _Bubble(text: greeting, fromUser: false),
      if (messages.isEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final reply in quickReplies)
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                onPressed: chatbot.isBusy ? null : () => _send(reply),
                child: Text(reply),
              ),
          ],
        ),
      ],
      for (final (index, record) in messages.indexed) ...[
        _Bubble(text: record.userMessage, fromUser: true),
        _Bubble(text: record.reply.text, fromUser: false),
        // Safeguards stay under the latest reply only.
        if (index == messages.length - 1) _Safeguards(record.reply),
      ],
      if (chatbot.isBusy)
        const Padding(
          padding: EdgeInsets.all(8),
          child: LinearProgressIndicator(),
        ),
    ].reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatbotTitle),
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
                      backgroundColor: speech.isListening
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                    tooltip: speech.isListening
                        ? l10n.listeningTapToStop
                        : l10n.tapToSpeak,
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
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fromUser ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(fromUser ? 16 : 4),
            bottomRight: Radius.circular(fromUser ? 4 : 16),
          ),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: fromUser ? scheme.onPrimary : scheme.onSurface),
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
