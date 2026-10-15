import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_dependencies.dart';
import '../../../app_theme.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detector.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../../viewmodel/Messaging ViewModel/conversation_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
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

/// A chat-style conversation (Heng Siang Lun, Figure 4.5.9): earlier
/// messages, a microphone that turns speech into text for review before
/// sending, and, on received messages, "Read aloud" and "Check for scam".
class ConversationView extends StatefulWidget {
  const ConversationView({super.key});

  @override
  State<ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<ConversationView> {
  final _controller = TextEditingController();

  /// The text in the field came from speech and has not been edited.
  bool _dictated = false;

  @override
  void initState() {
    super.initState();
    context.read<SpeechInputViewModel>().clearResult();
  }

  @override
  void dispose() {
    _controller.dispose();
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversation = context.watch<ConversationViewModel>();
    final speech = context.watch<SpeechInputViewModel>();
    final speechProblem = speech.failure == null
        ? null
        : SpeechInputPanel.messageFor(l10n, speech);
    final messages = conversation.messages.reversed.toList();

    return Scaffold(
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
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: conversation.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : messages.isEmpty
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
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) => _MessageBubble(
                        message: messages[index],
                        mine: conversation.isMine(messages[index]),
                      ),
                    ),
            ),
            if (speech.isListening || speechProblem != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
            else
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
                          : () => speech.start(_dictate),
                      icon: Icon(speech.isListening ? Icons.stop : Icons.mic),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        onChanged: (_) => _dictated = false,
                        decoration: InputDecoration(
                          hintText: l10n.messageHint,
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
                      onPressed: conversation.isSending ? null : _send,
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final foreground = mine ? scheme.onPrimary : scheme.onSurface;
    // Real-time scam check of received messages.
    final risk = mine
        ? null
        : context.read<ConversationViewModel>().riskOf(message);
    final time = DateFormat.MMMd(Localizations.localeOf(context).languageCode)
        .add_jm()
        .format(message.sentAt);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.messageText,
              style: textTheme.titleMedium?.copyWith(color: foreground),
            ),
            const SizedBox(height: 4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                if (message.viaVoice)
                  Icon(
                    Icons.mic,
                    size: 16,
                    color: foreground,
                    semanticLabel: l10n.messageViaVoice,
                  ),
                Text(
                  time,
                  style: textTheme.bodySmall?.copyWith(color: foreground),
                ),
                if (mine)
                  Text(
                    message.isRead ? l10n.messageRead : l10n.messageSent,
                    style: textTheme.bodySmall?.copyWith(color: foreground),
                  ),
              ],
            ),
            if (risk != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: risk == ScamRiskLevel.high
                          ? AppTheme.sosRed
                          : Colors.deepOrange.shade900,
                      borderRadius: BorderRadius.circular(8),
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
            if (!mine)
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: () => context
                        .read<ConversationViewModel>()
                        .readAloud(message),
                    icon: const Icon(Icons.volume_up),
                    label: Text(l10n.readAloudButton),
                  ),
                  TextButton.icon(
                    onPressed: () => openScamCheckView(
                      Navigator.of(context),
                      message: message.messageText,
                      sender: message.senderName,
                    ),
                    icon: const Icon(Icons.gpp_maybe),
                    label: Text(l10n.checkForScamButton),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
