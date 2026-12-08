import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../viewmodel/Call ViewModel/call_viewmodel.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../../viewmodel/Friend ViewModel/friend_viewmodel.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart'
    show CaregiverLinkError;
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Messaging View/conversation_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import 'contact_form_view.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';
import '../Caregiver Link View/link_caregiver_view.dart';
import 'sharing_settings_view.dart';

Future<void> openContactDetail(BuildContext context, ContactEntry entry) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactDetailView(entryKey: entry.key),
      ),
    );

/// The PulseChat conversation with [entry], when they are a linked
/// caregiver or a friend (chats and app calls are between linked accounts).
Conversation? conversationFor(BuildContext context, ContactEntry entry) {
  final link = entry.chatLink;
  if (link == null) return null;
  return context
      .watch<MessagingViewModel>()
      .conversations
      .where((c) => c.link.linkId == link.linkId)
      .firstOrNull;
}

Future<void> openChatWith(BuildContext context, ContactEntry entry) async {
  final link = entry.chatLink;
  if (link == null) return;
  final conversation = context
      .read<MessagingViewModel>()
      .conversations
      .where((c) => c.link.linkId == link.linkId)
      .firstOrNull;
  if (conversation == null) {
    showAppSnackBar(context, context.l10n.messagesUnavailable, isError: true);
    return;
  }
  await openConversationView(Navigator.of(context), conversation);
}

/// A voice or video call in PulseChat, as from the chat.
Future<void> appCall(
  BuildContext context,
  ContactEntry entry, {
  required bool video,
}) async {
  final l10n = context.l10n;
  final link = entry.chatLink;
  final calls = context.read<CallViewModel?>();
  final conversation = link == null
      ? null
      : context
            .read<MessagingViewModel>()
            .conversations
            .where((c) => c.link.linkId == link.linkId)
            .firstOrNull;
  if (calls == null || conversation == null) {
    showAppSnackBar(context, l10n.callConnectFailed, isError: true);
    return;
  }
  final result = await calls.startCall(conversation, video: video);
  if (!context.mounted) return;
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

/// "Caregiver app linked", "On PulseChat · Elderly user", "Deleted their
/// PulseChat account" or "Phone only".
String contactStatusText(AppLocalizations l10n, ContactEntry entry) {
  if (entry.accountMissing) return l10n.contactAccountMissing;
  if (entry.invitation != null) return l10n.inviteSentBadge;
  if (entry.isLinked) return l10n.caregiverLinkedBadge;
  if (entry.accountDeleted) return l10n.contactAccountDeleted;
  if (entry.isFriend) return l10n.friendBadge;
  final account = entry.account;
  final friend = entry.friend;
  if (friend != null && friend.isPending && account != null) {
    // The friend link's "elderly" side is the one who was asked.
    return friend.elderlyUserId == account.userId
        ? l10n.friendRequestSentBadge
        : l10n.friendRequestReceivedBadge;
  }
  if (account != null) {
    return l10n.contactOnApp(
      account.isElderly ? l10n.roleElderly : l10n.roleCaregiver,
    );
  }
  return l10n.phoneOnlyBadge;
}

IconData contactStatusIcon(ContactEntry entry) => entry.accountMissing
    ? Icons.person_search_rounded
    : entry.isLinked
    ? Icons.link_rounded
    : entry.isFriend
    ? Icons.people_alt_rounded
    : entry.accountDeleted
    ? Icons.person_off_rounded
    : entry.account != null
    ? Icons.verified_rounded
    : Icons.phone_rounded;

Color contactStatusColour(ContactEntry entry) =>
    entry.accountDeleted || entry.accountMissing
    ? AppTheme.orangeDark
    : entry.isOnApp
    ? AppTheme.safeGreen
    : AppTheme.mutedText;

/// Sends the invitation, and says how it went.
Future<void> inviteCaregiver(
  BuildContext context,
  TrustedContact contact,
  DirectoryEntry account,
  String name,
) async {
  final l10n = context.l10n;
  final error = await context.read<CaregiverLinkViewModel>().invite(
    contact,
    account,
  );
  if (!context.mounted) return;
  if (error == null) {
    showAppSnackBar(context, l10n.inviteSent(name));
  } else {
    showAppSnackBar(context, linkErrorText(l10n, error), isError: true);
  }
}

/// "Mei Ling uses PulseChat as a caregiver. Invite them to connect" (or
/// "Invitation sent"), with its button.
class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.text,
    required this.action,
    required this.onPressed,
    this.primary = false,
    this.icon,
  });

  final String text;
  final String action;
  final VoidCallback onPressed;
  final bool primary;

  /// Shown beside [text]; a link (to invite) or an hourglass (waiting) when
  /// not given.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.teal.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(AppTheme.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon ??
                  (primary ? Icons.link_rounded : Icons.hourglass_top_rounded),
              color: AppTheme.tealDark,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 16, height: 1.35),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (primary)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: onPressed,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(action),
          )
        else
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: onPressed,
            child: Text(action),
          ),
      ],
    ),
  );
}

/// Friends with another elderly user: send a request, wait for it (or
/// take it back), answer theirs, or end the friendship.
class _FriendCard extends StatelessWidget {
  const _FriendCard({required this.entry});

  final ContactEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final friends = context.watch<FriendViewModel>();
    final account = entry.account!;
    final friend = entry.friend;
    final name = entry.name;

    Future<void> run(
      Future<CaregiverLinkError?> Function() action,
      String done,
    ) async {
      final error = await action();
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        error == null ? done : linkErrorText(l10n, error),
        isError: error != null,
      );
    }

    if (friend != null && friend.isAccepted) {
      return _InviteCard(
        icon: Icons.people_alt_rounded,
        text: l10n.friendNote(name),
        action: l10n.friendRemove,
        onPressed: () async {
          final sure = await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: Text(l10n.friendRemoveTitle(name)),
              content: Text(l10n.friendRemoveBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialog).pop(false),
                  child: Text(l10n.cancelButton),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialog).pop(true),
                  child: Text(l10n.friendRemove),
                ),
              ],
            ),
          );
          if (sure == true && context.mounted) {
            await run(() => friends.remove(friend), l10n.friendRemoved(name));
          }
        },
      );
    }
    if (friend != null && friend.isPending) {
      // The friend link's "elderly" side is the one who was asked.
      final sentByMe = friend.elderlyUserId == account.userId;
      return sentByMe
          ? _InviteCard(
              text: l10n.friendSentNote(name),
              action: l10n.friendCancel,
              onPressed: () => run(
                () => friends.remove(friend),
                l10n.friendRequestCancelled,
              ),
            )
          : _InviteCard(
              icon: Icons.people_alt_rounded,
              text: l10n.friendReceivedNote(name),
              action: l10n.friendAccept,
              primary: true,
              onPressed: () =>
                  run(() => friends.accept(friend), l10n.friendAccepted(name)),
            );
    }
    return _InviteCard(
      icon: Icons.people_alt_rounded,
      text: l10n.friendOffer(name),
      action: l10n.friendRequestButton,
      primary: true,
      onPressed: () => run(
        () => friends.request(account, phone: entry.phone, name: name),
        l10n.friendRequestSent(name),
      ),
    );
  }
}

/// Avatar colour by kind: caregivers teal, elderly users orange, others navy.
Color contactColour(ContactEntry entry) => switch (entry.kind) {
  ContactKind.caregiver => AppTheme.tealDark,
  ContactKind.elderly => AppTheme.orangeDark,
  ContactKind.other => AppTheme.navy,
};

/// One person's page, as in chat apps: their photo and name, round buttons
/// to message, voice or video call (PulseChat, with a linked caregiver) or
/// phone them, then what they may see and get, and managing the contact.
class ContactDetailView extends StatelessWidget {
  const ContactDetailView({super.key, required this.entryKey});

  final String entryKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contacts = context.watch<ContactListViewModel>();
    context.watch<CaregiverLinkViewModel>();
    final entry = contacts.entryFor(entryKey);
    if (entry == null) {
      // Removed: nothing left to show.
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final conversation = conversationFor(context, entry);
    final calls = context.watch<CallViewModel?>();
    final canAppCall =
        conversation != null && calls != null && calls.isAvailable;
    final contact = entry.contact;
    final link = entry.link;

    return Scaffold(
      appBar: AppBar(title: Text(entry.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          _Header(entry: entry),
          // A caregiver account not connected yet: invite them, or wait.
          if (contact != null && link == null && !entry.accountDeleted)
            if (entry.invitation case final sent?)
              _InviteCard(
                text: l10n.inviteSentNote(entry.name),
                action: l10n.inviteCancel,
                onPressed: () => context
                    .read<CaregiverLinkViewModel>()
                    .cancelInvitation(sent),
              )
            else if (entry.account case final account?
                when account.role == UserRole.caregiver)
              _InviteCard(
                text: l10n.inviteOffer(entry.name),
                action: l10n.inviteButton,
                primary: true,
                onPressed: () =>
                    inviteCaregiver(context, contact, account, entry.name),
              ),
          // An elderly user on PulseChat: be friends, to chat and call in
          // the app.
          if (contact != null &&
              link == null &&
              entry.account != null &&
              entry.account!.isElderly &&
              context.watch<FriendViewModel?>() != null &&
              context.read<FriendViewModel>().isAvailable)
            _FriendCard(entry: entry),
          // Their account is gone: say so, and what still works.
          if (entry.accountDeleted || entry.accountMissing)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.orangeDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.person_off_rounded,
                    color: AppTheme.orangeDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.accountMissing
                          ? l10n.contactAccountMissingNote(entry.name)
                          : l10n.contactAccountDeletedNote(entry.name),
                      style: const TextStyle(fontSize: 16, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (conversation != null)
                _RoundAction(
                  icon: Icons.chat_rounded,
                  label: l10n.contactActionMessage,
                  colour: AppTheme.tealDark,
                  onTap: () => openChatWith(context, entry),
                ),
              if (canAppCall) ...[
                _RoundAction(
                  icon: Icons.call_rounded,
                  label: l10n.voiceCallButton,
                  colour: AppTheme.tealDark,
                  onTap: () => appCall(context, entry, video: false),
                ),
                _RoundAction(
                  icon: Icons.videocam_rounded,
                  label: l10n.videoCallButton,
                  colour: AppTheme.tealDark,
                  onTap: () => appCall(context, entry, video: true),
                ),
              ],
              if (!entry.isOnApp)
                _RoundAction(
                  icon: Icons.person_add_rounded,
                  label: l10n.contactActionInvite,
                  colour: const Color(0xFF1E88E5),
                  onTap: () => _invite(context),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _Note(text: _howToReach(l10n, entry)),
          if (link != null) ...[
            const SizedBox(height: 16),
            _SharingCard(link: link, name: entry.name),
          ],
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (entry.phone.isNotEmpty)
                  _InfoTile(
                    icon: Icons.phone_rounded,
                    label: l10n.phoneLabel,
                    value: PhoneNumber.display(entry.phone),
                  ),
                if (entry.relationship.isNotEmpty)
                  _InfoTile(
                    icon: Icons.diversity_1_rounded,
                    label: l10n.relationshipLabel,
                    value: entry.relationship,
                  ),
                if (link != null && link.caregiverEmail.isNotEmpty)
                  _InfoTile(
                    icon: Icons.email_rounded,
                    label: l10n.contactEmailLabel,
                    value: link.caregiverEmail,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _MenuTile(
                  icon: Icons.volume_up_rounded,
                  label: l10n.readNameButton,
                  onTap: () => context.read<VoiceAssistanceViewModel>().speak(
                    l10n.contactSpeech(entry.name, entry.relationship),
                  ),
                ),
                if (contact != null) ...[
                  _MenuTile(
                    icon: Icons.edit_rounded,
                    label: l10n.editContact,
                    onTap: () => openContactForm(
                      context,
                      elderlyUserId: contact.elderlyUserId,
                      existing: contact,
                    ),
                  ),
                  if (!contact.isPrimary)
                    _MenuTile(
                      icon: Icons.star_outline_rounded,
                      label: l10n.setPrimaryButton,
                      subtitle: l10n.primaryContactHint,
                      onTap: () => _setPrimary(context, contact),
                    ),
                ],
                if (link != null)
                  _MenuTile(
                    icon: Icons.link_off_rounded,
                    label: l10n.revokeLinkButton,
                    colour: AppTheme.sosRed,
                    onTap: () => revokeCaregiverLink(context, link),
                  ),
                if (contact != null)
                  _MenuTile(
                    icon: Icons.delete_outline_rounded,
                    label: l10n.removeButton,
                    colour: AppTheme.sosRed,
                    onTap: () => _remove(context, contact),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _howToReach(AppLocalizations l10n, ContactEntry entry) {
    if (entry.isLinked) return l10n.contactLinkedNote(entry.name);
    if (entry.isFriend) return l10n.friendNote(entry.name);
    final account = entry.account;
    if (account == null) return l10n.contactNotOnAppNote(entry.name);
    return account.isElderly
        ? l10n.contactElderlyOnAppNote(entry.name)
        : l10n.contactCaregiverOnAppNote(entry.name);
  }

  Future<void> _invite(BuildContext context) async {
    final l10n = context.l10n;
    final shared = await context.read<ContactListViewModel>().invite(
      l10n.contactsInviteMessage,
    );
    if (!shared && context.mounted) {
      showAppSnackBar(context, l10n.errorGeneric, isError: true);
    }
  }

  Future<void> _setPrimary(BuildContext context, TrustedContact contact) async {
    final l10n = context.l10n;
    final error = await context.read<ContactListViewModel>().setPrimary(
      contact,
    );
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      error == null ? l10n.primaryUpdated : error.message(l10n),
      isError: error != null,
    );
  }

  Future<void> _remove(BuildContext context, TrustedContact contact) async {
    final l10n = context.l10n;
    final viewModel = context.read<ContactListViewModel>();
    if (viewModel.isLastEmergencyContact(contact)) {
      showAppSnackBar(context, l10n.errorLastEmergencyContact, isError: true);
      return;
    }
    final TrustedContact? newPrimary;
    if (contact.isPrimary) {
      newPrimary = await showDialog<TrustedContact>(
        context: context,
        builder: (_) => _ChooseNewPrimaryDialog(
          contact: contact,
          candidates: viewModel.primaryReplacementsFor(contact),
        ),
      );
      if (newPrimary == null) return;
    } else {
      newPrimary = null;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.removeContactTitle),
          content: Text(l10n.removeContactBody(contact.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.removeButton),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    final error = await viewModel.remove(contact, newPrimary: newPrimary);
    if (!context.mounted) return;
    if (error == null) {
      showAppSnackBar(context, l10n.contactRemoved);
      Navigator.of(context).pop();
    } else {
      showAppSnackBar(context, error.message(l10n), isError: true);
    }
  }
}

/// Asks, then removes the caregiver's link: they stop getting alerts and
/// seeing anything. They stay in Contacts for calling by phone.
Future<void> revokeCaregiverLink(
  BuildContext context,
  CaregiverLink link,
) async {
  final l10n = context.l10n;
  final links = context.read<CaregiverLinkViewModel>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.revokeLinkButton),
      content: Text(l10n.revokeLinkConfirm(link.caregiverName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.sosRed),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.revokeLinkButton),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final error = await links.revoke(link);
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    error == null ? l10n.linkRevoked : l10n.linkErrorUnavailable,
    isError: error != null,
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.entry});

  final ContactEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contact = entry.contact;
    return Column(
      children: [
        InitialAvatar(
          name: entry.name,
          userId: entry.photoUserId,
          color: contactColour(entry),
          radius: 52,
        ),
        const SizedBox(height: 12),
        Text(
          entry.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            color: AppTheme.navy,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (entry.relationship.isNotEmpty)
          Text(
            entry.relationship,
            style: const TextStyle(
              color: AppTheme.mutedText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            if (entry.isPrimary)
              _Pill(l10n.primaryBadge, Icons.star_rounded, AppTheme.sosRed),
            if (contact?.isEmergencyContact ?? false)
              _Pill(
                l10n.emergencyBadge,
                Icons.emergency_rounded,
                const Color(0xFFB23A00),
              ),
            _Pill(
              contactStatusText(l10n, entry),
              contactStatusIcon(entry),
              entry.isOnApp ? AppTheme.safeGreen : AppTheme.mutedText,
            ),
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.icon, this.colour);

  final String label;
  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: colour.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: colour),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: colour,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A big round button with its label underneath (Message, Voice call, …).
class _RoundAction extends StatelessWidget {
  const _RoundAction({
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
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: colour.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colour, size: 30),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colour,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      border: Border.all(color: AppTheme.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, color: AppTheme.mutedText),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 16,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

/// What this caregiver may see and get, one tap from the full choices.
class _SharingCard extends StatelessWidget {
  const _SharingCard({required this.link, required this.name});

  final CaregiverLink link;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String state(bool on) => on ? l10n.sharingOn : l10n.sharingOff;
    final lines = [
      '${l10n.emergencyAlertsSwitch}: ${state(link.emergencyAlertEnabled)}',
      '${l10n.safeZoneAlertsSwitch}: ${state(link.safeZoneAlertEnabled)}',
      '${l10n.sharingWellbeingTitle}: ${state(link.wellbeingSharingEnabled)}',
      if (link.isBackup) l10n.backupCaregiverSwitch,
    ];
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openSharingSettings(context, link.linkId),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const IconBadge(
                icon: Icons.shield_rounded,
                color: AppTheme.tealDark,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sharingTitle(name),
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final line in lines)
                      Text(
                        line,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.navy),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: AppTheme.navy),
    title: Text(
      value,
      style: const TextStyle(
        color: AppTheme.navy,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    subtitle: Text(
      label,
      style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.colour = AppTheme.navy,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color colour;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minVerticalPadding: 12,
    leading: Icon(icon, color: colour),
    title: Text(
      label,
      style: TextStyle(
        color: colour,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    subtitle: subtitle == null
        ? null
        : Text(
            subtitle!,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
          ),
  );
}

/// Removing the primary contact requires choosing a replacement first.
class _ChooseNewPrimaryDialog extends StatefulWidget {
  const _ChooseNewPrimaryDialog({
    required this.contact,
    required this.candidates,
  });

  final TrustedContact contact;
  final List<TrustedContact> candidates;

  @override
  State<_ChooseNewPrimaryDialog> createState() =>
      _ChooseNewPrimaryDialogState();
}

class _ChooseNewPrimaryDialogState extends State<_ChooseNewPrimaryDialog> {
  late TrustedContact _selected = widget.candidates.first;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.removeContactTitle),
      content: SingleChildScrollView(
        child: RadioGroup<TrustedContact>(
          groupValue: _selected,
          onChanged: (c) => setState(() => _selected = c!),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.removePrimaryBody(widget.contact.name)),
              for (final c in widget.candidates)
                RadioListTile<TrustedContact>(
                  value: c,
                  title: Text(c.name),
                  subtitle: Text(c.relationshipLabel),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _selected),
          child: Text(l10n.removeButton),
        ),
      ],
    );
  }
}
