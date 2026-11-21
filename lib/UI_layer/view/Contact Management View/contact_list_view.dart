import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Caregiver Link View/link_request_card.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/empty_state.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/skeleton.dart';
import '../Shared Widgets/voice_tip_card.dart';
import 'contact_detail_view.dart';
import 'contact_form_view.dart';

/// Contacts, laid out like familiar chat apps (Telegram): search and add at
/// the top, "Invite friends" first, filter chips (caregivers, elderly
/// users, A–Z), then one row per person: trusted contacts (emergency
/// contacts and linked caregivers) before the others. Tapping a row opens
/// the person's page: message, voice or video call, phone, and what they
/// may see.
class ContactListView extends StatefulWidget {
  const ContactListView({super.key});

  @override
  State<ContactListView> createState() => _ContactListViewState();
}

class _ContactListViewState extends State<ContactListView> {
  final _search = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch(ContactListViewModel viewModel) {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _search.clear();
      viewModel.setQuery('');
    }
  }

  Future<void> _invite(ContactListViewModel viewModel) async {
    final l10n = context.l10n;
    final shared = await viewModel.invite(l10n.contactsInviteMessage);
    if (!shared && mounted) {
      showAppSnackBar(context, l10n.errorGeneric, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ContactListViewModel>();
    final userId = viewModel.elderlyUserId;
    void add() {
      if (userId != null) openContactForm(context, elderlyUserId: userId);
    }

    final all = viewModel.entries;
    final visible = viewModel.visibleEntries;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                onChanged: viewModel.setQuery,
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: Colors.white, fontSize: 19),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: l10n.contactsSearchHint,
                  hintStyle: const TextStyle(color: AppTheme.headerMuted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              )
            : Text(l10n.contactsTitle),
        actions: [
          IconButton(
            tooltip: _searching
                ? l10n.contactsSearchClose
                : l10n.contactsSearch,
            iconSize: 28,
            onPressed: () => _toggleSearch(viewModel),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
          ),
          if (userId != null && !_searching)
            IconButton(
              tooltip: l10n.addContact,
              iconSize: 28,
              onPressed: add,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: viewModel.isLoading
          ? SkeletonList(label: l10n.loadingLabel)
          : ListView(
              // Room below for the AI Assistant button.
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
              children: [
                const LinkRequestsSection(),
                if (!_searching) ...[
                  _TopActions(
                    onInvite: () => _invite(viewModel),
                    onAdd: userId == null ? null : add,
                  ),
                  const SizedBox(height: 14),
                ],
                _FilterBar(viewModel: viewModel),
                const SizedBox(height: 10),
                if (all.isEmpty)
                  EmptyState(
                    icon: Icons.contacts_rounded,
                    colour: AppTheme.navy,
                    title: l10n.noContacts,
                    message: l10n.contactsEmptyHint,
                    actionLabel: userId == null ? null : l10n.addContact,
                    actionIcon: Icons.person_add_alt_1_rounded,
                    onAction: userId == null ? null : add,
                  )
                else if (visible.isEmpty)
                  EmptyState(
                    icon: Icons.search_off_rounded,
                    colour: AppTheme.mutedText,
                    title: l10n.contactsNoResults,
                    message: l10n.contactsNoResultsHint,
                  )
                else if (viewModel.alphabetical)
                  ..._alphabeticalGroups(l10n, visible)
                else ...[
                  if (visible.any((e) => e.isTrusted))
                    _Group(
                      title: l10n.contactsTrustedSection,
                      icon: Icons.verified_user_rounded,
                      entries: [
                        for (final e in visible)
                          if (e.isTrusted) e,
                      ],
                    ),
                  if (visible.any((e) => !e.isTrusted))
                    _Group(
                      title: l10n.contactsOtherSection,
                      icon: Icons.people_alt_rounded,
                      entries: [
                        for (final e in visible)
                          if (!e.isTrusted) e,
                      ],
                    ),
                ],
                const SizedBox(height: 4),
                VoiceTipCard(phrase: l10n.exampleCallDaughter),
              ],
            ),
    );
  }

  /// One card per first letter, as in a phone book.
  List<Widget> _alphabeticalGroups(
    AppLocalizations l10n,
    List<ContactEntry> entries,
  ) {
    final groups = <String, List<ContactEntry>>{};
    for (final e in entries) {
      final name = e.name.trim();
      final letter = name.isEmpty ? '#' : name.characters.first.toUpperCase();
      groups.putIfAbsent(letter, () => []).add(e);
    }
    return [
      for (final MapEntry(key: letter, value: list) in groups.entries)
        _Group(title: letter, entries: list),
    ];
  }
}

/// "Invite friends" and "Add contact", at the top as in Telegram.
class _TopActions extends StatelessWidget {
  const _TopActions({required this.onInvite, required this.onAdd});

  final VoidCallback onInvite;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _ActionRow(
            icon: Icons.person_add_rounded,
            colour: const Color(0xFF1E88E5),
            title: l10n.contactsInviteFriends,
            subtitle: l10n.contactsInviteFriendsHint,
            onTap: onInvite,
          ),
          if (onAdd != null) ...[
            const Divider(height: 1, indent: 76),
            _ActionRow(
              icon: Icons.contact_phone_rounded,
              colour: AppTheme.safeGreen,
              title: l10n.addContact,
              subtitle: l10n.contactsAddHint,
              onTap: onAdd!,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.colour,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color colour;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minVerticalPadding: 12,
    leading: IconBadge(icon: icon, color: colour, size: 46),
    title: Text(
      title,
      style: const TextStyle(
        color: AppTheme.navy,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
    ),
  );
}

/// The filter chips: everyone, caregivers or elderly users, and A–Z.
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.viewModel});

  final ContactListViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(ContactFilter filter, String label, IconData icon) =>
        ChoiceChip(
          // Dark when chosen too, never white on the light chip.
          avatar: Icon(
            icon,
            size: 18,
            color: viewModel.filter == filter
                ? AppTheme.tealDark
                : AppTheme.navy,
          ),
          label: Text(label, style: const TextStyle(fontSize: 15)),
          labelPadding: const EdgeInsets.only(left: 2, right: 4),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          visualDensity: VisualDensity.compact,
          selected: viewModel.filter == filter,
          showCheckmark: false,
          onSelected: (_) => viewModel.setFilter(filter),
        );
    // One row, scrolling sideways when the text is large.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          chip(ContactFilter.all, l10n.contactsFilterAll, Icons.groups_rounded),
          chip(
            ContactFilter.caregivers,
            l10n.contactsFilterCaregivers,
            Icons.health_and_safety_rounded,
          ),
          chip(
            ContactFilter.elderly,
            l10n.contactsFilterElderly,
            Icons.elderly_rounded,
          ),
          FilterChip(
            avatar: Icon(
              Icons.sort_by_alpha_rounded,
              size: 18,
              color: viewModel.alphabetical ? AppTheme.tealDark : AppTheme.navy,
            ),
            label: Text(
              l10n.contactsSortAZ,
              style: const TextStyle(fontSize: 15),
            ),
            labelPadding: const EdgeInsets.only(left: 2, right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            visualDensity: VisualDensity.compact,
            selected: viewModel.alphabetical,
            showCheckmark: false,
            onSelected: viewModel.setAlphabetical,
          ),
        ],
      ),
    );
  }
}

/// A heading and a card of contact rows.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.entries, this.icon});

  final String title;
  final IconData? icon;
  final List<ContactEntry> entries;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: Semantics(
            header: true,
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: AppTheme.tealDark),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    '$title (${entries.length})',
                    style: const TextStyle(
                      color: AppTheme.tealDark,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 80),
                ContactRow(entry: entries[i]),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// One person: photo or initial, name, relationship and whether they are
/// on PulseChat; a message (or phone) button on the right. Tapping opens
/// their page.
class ContactRow extends StatelessWidget {
  const ContactRow({super.key, required this.entry});

  final ContactEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversation = conversationFor(context, entry);
    final status = contactStatusText(l10n, entry);
    return InkWell(
      onTap: () => openContactDetail(context, entry),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                InitialAvatar(
                  name: entry.name,
                  userId: entry.photoUserId,
                  color: contactColour(entry),
                  radius: 28,
                ),
                if (entry.isPrimary)
                  const Positioned(right: -4, bottom: -4, child: _StarBadge()),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (entry.relationship.isNotEmpty)
                    Text(
                      entry.relationship,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Row(
                    children: [
                      Icon(
                        contactStatusIcon(entry),
                        size: 16,
                        color: contactStatusColour(entry),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: contactStatusColour(entry),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (conversation != null)
              IconButton(
                tooltip: l10n.contactMessageTooltip(entry.name),
                iconSize: 28,
                color: AppTheme.tealDark,
                onPressed: () => openChatWith(context, entry),
                icon: const Icon(Icons.chat_rounded),
              )
            else if (entry.phone.isNotEmpty)
              IconButton(
                tooltip: l10n.contactPhoneTooltip(entry.name),
                iconSize: 28,
                color: AppTheme.safeGreen,
                onPressed: () => dialContact(context, entry),
                icon: const Icon(Icons.call_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _StarBadge extends StatelessWidget {
  const _StarBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
    ),
    child: const Icon(Icons.star_rounded, size: 18, color: AppTheme.sosRed),
  );
}
