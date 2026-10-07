import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import 'conversation_view.dart';

Future<void> openMessagesView(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const MessagesView()),
);

/// Conversations with linked family members and caregivers (Elderly
/// Homepage "conversations with trusted contacts", Figure 4.5.5 / 4.5.9).
class MessagesView extends StatelessWidget {
  const MessagesView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final messaging = context.watch<MessagingViewModel>();
    final isElderly =
        context.watch<AuthenticationViewModel>().currentUser?.isElderly ??
        false;
    final conversations = messaging.conversations;
    final textTheme = Theme.of(context).textTheme;

    Widget notice(IconData icon, String text) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icon, size: 64),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center, style: textTheme.titleMedium),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.messagesTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!messaging.isAvailable)
              notice(Icons.cloud_off, l10n.messagesNeedCloud)
            else if (conversations.isEmpty)
              notice(
                Icons.forum_outlined,
                isElderly
                    ? l10n.messagesNoneElderly
                    : l10n.messagesNoneCaregiver,
              )
            else
              for (final conversation in conversations)
                _ConversationTile(conversation),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile(this.conversation);

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final last = conversation.lastIncoming;
    final unread = conversation.unread;
    final relationship = conversation.link.relationshipType;
    final subtitle = last == null
        ? relationship
        : '${DateFormat.MMMd(Localizations.localeOf(context).languageCode).add_jm().format(last.sentAt)} · ${last.messageText}';
    return Card(
      child: ListTile(
        minVerticalPadding: 16,
        leading: CircleAvatar(
          radius: 28,
          child: Text(
            conversation.otherName.isEmpty
                ? '?'
                : conversation.otherName.characters.first.toUpperCase(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        title: Text(
          conversation.otherName,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: unread == 0
            ? const Icon(Icons.chevron_right, size: 32)
            : Semantics(
                label: l10n.unreadMessages(unread),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.error,
                  child: Text(
                    '$unread',
                    style: TextStyle(
                      color: scheme.onError,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
        onTap: () => openConversationView(Navigator.of(context), conversation),
      ),
    );
  }
}
