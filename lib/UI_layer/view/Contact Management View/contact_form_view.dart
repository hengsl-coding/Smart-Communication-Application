import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/view_model_factory.dart';
import '../Shared Widgets/phone_number_field.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/form_reveal.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Friend ViewModel/friend_viewmodel.dart';
import '../Caregiver Link View/link_caregiver_view.dart' show linkErrorText;
import 'contact_detail_view.dart' show ContactDetailView, inviteCaregiver;
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';

/// Opens the add/edit form. Resolves to `true` when a contact was saved.
Future<bool> openContactForm(
  BuildContext context, {
  required String elderlyUserId,
  TrustedContact? existing,
  bool isInitialSetup = false,
}) async {
  final dependencies = context.read<ViewModelFactory>();
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => dependencies.createContactFormViewModel(
          elderlyUserId: elderlyUserId,
          existing: existing,
          isInitialSetup: isInitialSetup,
        ),
        child: const ContactFormView(),
      ),
    ),
  );
  return saved ?? false;
}

class ContactFormView extends StatefulWidget {
  const ContactFormView({super.key});

  @override
  State<ContactFormView> createState() => _ContactFormViewState();
}

class _ContactFormViewState extends State<ContactFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;

  /// "Use a different name" was pressed.
  bool _renaming = false;

  /// The name box shows once it is needed: the number is typed and is not
  /// a PulseChat account (or could not be checked); a PulseChat account's
  /// own name is used otherwise. Always shown without Firebase (numbers
  /// cannot be looked up), when editing, renaming, or once a name is there
  /// (picked from the phone's contacts). The same in the first-time setup.
  bool _showName(ContactFormViewModel viewModel) =>
      !viewModel.canLookUpNumbers ||
      viewModel.existing != null ||
      _renaming ||
      viewModel.name.trim().isNotEmpty ||
      (viewModel.phoneError == null &&
          (viewModel.phoneCheck == PhoneCheck.notOnApp ||
              viewModel.phoneCheck == PhoneCheck.unknown));
  late final TextEditingController _relationship;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<ContactFormViewModel>();
    _name = TextEditingController(text: viewModel.name);
    _relationship = TextEditingController(text: viewModel.relationship);
    _phone = TextEditingController(text: viewModel.phone);
    // An existing contact: whether they are on PulseChat.
    if (viewModel.isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) viewModel.checkPhone();
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _relationship.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(ContactFormViewModel viewModel) async {
    // Anything missing: the page goes to it and asks for it first.
    if (!validateAndReveal(context, _formKey)) return;
    final l10n = context.l10n;
    final ok = await viewModel.save();
    if (!mounted) return;
    // Not a PulseChat account after all: the name box appears and asks.
    if (!ok && viewModel.nameError != null) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) validateAndReveal(context, _formKey);
      });
      return;
    }
    final refused = viewModel.refusedBecause;
    if (refused != null) {
      await _explainRefusal(viewModel, refused);
      return;
    }
    if (ok) {
      showAppSnackBar(context, l10n.contactSaved);
      // A caregiver account, not connected yet: invite them now?
      final saved = viewModel.saved;
      final account = viewModel.account;
      final links = context.read<CaregiverLinkViewModel?>();
      if (saved != null &&
          account != null &&
          account.role == UserRole.caregiver &&
          links != null &&
          links.isAvailable &&
          !links.links.any(
            (l) =>
                l.caregiverUserId == account.userId &&
                (l.isAccepted || l.isInvitation),
          )) {
        final invite = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(l10n.inviteAskTitle(saved.name)),
            content: Text(l10n.inviteAskBody(saved.name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(false),
                child: Text(l10n.inviteNotNow),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialog).pop(true),
                child: Text(l10n.inviteButton),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (invite == true) {
          await inviteCaregiver(context, saved, account, saved.name);
          if (!mounted) return;
        }
      }
      // Another elderly user on PulseChat: they are asked to be friends,
      // so the two can chat and call in the app once they accept.
      final friends = context.read<FriendViewModel?>();
      if (saved != null &&
          account != null &&
          account.role == UserRole.elderly &&
          friends != null &&
          friends.isAvailable &&
          friends.friendWith(account.userId) == null) {
        final error = await friends.request(
          account,
          phone: saved.phoneNumber,
          name: saved.name,
        );
        if (!mounted) return;
        showAppSnackBar(
          context,
          error == null
              ? l10n.friendRequestSent(saved.name)
              : linkErrorText(l10n, error),
          isError: error != null,
        );
      }
      Navigator.of(context).pop(true);
    } else {
      // Already saved: say which contact has the number, and open it.
      if (viewModel.saveError == ContactError.duplicatePhone &&
          await _showExisting(viewModel)) {
        return;
      }
      if (!mounted) return;
      final message =
          viewModel.saveError?.message(l10n) ?? l10n.contactSaveFailed;
      showAppSnackBar(context, message, isError: true);
    }
  }

  /// The number is already one of the user's contacts: says which, and
  /// opens it (where they can invite a caregiver account to connect).
  /// `false` when that contact cannot be found here.
  Future<bool> _showExisting(ContactFormViewModel viewModel) async {
    final l10n = context.l10n;
    final phone = PhoneNumber.normalise(viewModel.phone);
    final entry = context
        .read<ContactListViewModel>()
        .entries
        .where((e) => e.contact != null && e.contact!.phoneNumber == phone)
        .firstOrNull;
    if (entry == null) return false;
    final open = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.contactAlreadySavedTitle),
        content: Text(l10n.contactAlreadySavedBody(entry.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.closeButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.contactOpenExisting),
          ),
        ],
      ),
    );
    if (open == true && mounted) {
      final navigator = Navigator.of(context);
      navigator.pop();
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => ContactDetailView(entryKey: entry.key),
          ),
        ),
      );
    }
    return true;
  }

  /// Only PulseChat users can be added: says so, and offers to invite.
  Future<void> _explainRefusal(
    ContactFormViewModel viewModel,
    PhoneCheck reason,
  ) async {
    final l10n = context.l10n;
    if (reason != PhoneCheck.notOnApp) {
      showAppSnackBar(context, l10n.contactCheckNeeded, isError: true);
      return;
    }
    final invite = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.person_off_rounded, size: 40),
        title: Text(l10n.contactNotOnAppTitle),
        content: Text(l10n.contactMustBeOnApp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.person_add_rounded),
            label: Text(l10n.contactActionInvite),
          ),
        ],
      ),
    );
    if (invite == true && mounted) await _invite(viewModel);
  }

  Future<void> _invite(ContactFormViewModel viewModel) async {
    final l10n = context.l10n;
    final shared = await viewModel.invite(l10n.contactsInviteMessage);
    if (!shared && mounted) {
      showAppSnackBar(context, l10n.errorGeneric, isError: true);
    }
  }

  Future<void> _pickFromPhone(ContactFormViewModel viewModel) async {
    final l10n = context.l10n;
    final result = await viewModel.pickFromPhone();
    if (!mounted) return;
    switch (result) {
      case ContactPickResult.filled:
        _name.text = viewModel.name;
        _phone.text = viewModel.phone;
        showAppSnackBar(context, l10n.pickedFromPhoneContacts);
      case ContactPickResult.failed:
        showAppSnackBar(
          context,
          l10n.pickFromPhoneContactsFailed,
          isError: true,
        );
      case ContactPickResult.cancelled:
        break;
    }
  }

  List<String> _relationshipSuggestions(AppLocalizations l10n) => [
    l10n.relDaughter,
    l10n.relSon,
    l10n.relSpouse,
    l10n.relSibling,
    l10n.relCaregiver,
    l10n.relFriend,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ContactFormViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text(viewModel.isEditing ? l10n.editContact : l10n.addContact),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              FeatureBanner(
                colors: AppTheme.contacts,
                icon: Icons.person_add_alt_1_rounded,
                text: l10n.contactFormIntro,
              ),
              FormSection(
                title: l10n.contactDetailsSection,
                icon: Icons.badge_rounded,
                children: [
                  if (viewModel.canPickFromPhone) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => _pickFromPhone(viewModel),
                      icon: const Icon(Icons.contact_phone_rounded),
                      label: Text(l10n.pickFromPhoneContacts),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.pickFromPhoneContactsHint,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // The name: from their PulseChat account when the number
                  // is on PulseChat, so only asked for otherwise (or to
                  // call them something else).
                  if (_showName(viewModel)) ...[
                    TextFormField(
                      controller: _name,
                      autofocus: _renaming,
                      decoration: InputDecoration(
                        labelText: l10n.nameLabel,
                        hintText: viewModel.accountName,
                        prefixIcon: const Icon(Icons.person_rounded),
                      ),
                      textCapitalization: TextCapitalization.words,
                      onChanged: (v) {
                        viewModel.name = v;
                        setState(() {});
                      },
                      validator: (_) => viewModel.nameError?.message(l10n),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _relationship,
                    decoration: InputDecoration(
                      labelText: l10n.relationshipLabel,
                      prefixIcon: const Icon(Icons.diversity_1_rounded),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (v) => viewModel.relationship = v,
                    validator: (_) =>
                        viewModel.relationshipError?.message(l10n),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final label in _relationshipSuggestions(l10n))
                        ChoiceChip(
                          label: Text(
                            label,
                            style: const TextStyle(fontSize: 18),
                          ),
                          selected: viewModel.relationship == label,
                          onSelected: (_) {
                            _relationship.text = label;
                            viewModel.setRelationship(label);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PhoneNumberField(
                    controller: _phone,
                    label: l10n.phoneLabel,
                    onChanged: viewModel.phoneChanged,
                    validator: (_) => viewModel.phoneError?.message(l10n),
                  ),
                  _PhoneCheckLine(
                    onInvite: () => _invite(viewModel),
                    showingName: _showName(viewModel),
                    onUseName: (name) {
                      _name.text = name;
                      viewModel.name = name;
                      setState(() {});
                    },
                    onOtherName: () => setState(() => _renaming = true),
                  ),
                ],
              ),
              FormSection(
                title: l10n.contactEmergencySection,
                icon: Icons.emergency_rounded,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.emergencyContactSwitch),
                    subtitle: Text(l10n.emergencyContactHint),
                    value: viewModel.isEmergencyContact,
                    onChanged: viewModel.canChangeEmergency
                        ? viewModel.setEmergencyContact
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.primaryContactSwitch),
                    subtitle: Text(l10n.primaryContactHint),
                    value: viewModel.isPrimary,
                    onChanged: viewModel.canChangePrimary
                        ? viewModel.setPrimary
                        : null,
                  ),
                ],
              ),
              FormActions(
                saveLabel: l10n.saveButton,
                cancelLabel: l10n.cancelButton,
                isSaving: viewModel.isSaving,
                onSave: () => _save(viewModel),
                onCancel: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Under the number: whether it belongs to a PulseChat account, as chat
/// apps show when adding a contact.
class _PhoneCheckLine extends StatelessWidget {
  const _PhoneCheckLine({
    required this.onUseName,
    required this.onInvite,
    required this.onOtherName,
    required this.showingName,
  });

  final void Function(String name) onUseName;
  final VoidCallback onInvite;
  final VoidCallback onOtherName;

  /// The name box is on screen.
  final bool showingName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ContactFormViewModel>();
    final account = viewModel.account;
    final (
      IconData icon,
      Color colour,
      String text,
    ) = switch (viewModel.phoneCheck) {
      PhoneCheck.none => (Icons.info_outline_rounded, AppTheme.mutedText, ''),
      PhoneCheck.checking => (
        Icons.hourglass_top_rounded,
        AppTheme.mutedText,
        l10n.phoneCheckChecking,
      ),
      PhoneCheck.onApp => (
        Icons.verified_rounded,
        AppTheme.safeGreen,
        l10n.phoneCheckOnApp(
          account?.name ?? '',
          account?.isElderly ?? false ? l10n.roleElderly : l10n.roleCaregiver,
        ),
      ),
      PhoneCheck.notOnApp => (
        Icons.person_off_rounded,
        viewModel.mustBeOnApp ? AppTheme.sosRed : AppTheme.orangeDark,
        viewModel.mustBeOnApp
            ? l10n.phoneCheckNotOnAppBlocked
            : l10n.phoneCheckNotOnApp,
      ),
      PhoneCheck.unknown => (
        Icons.cloud_off_rounded,
        AppTheme.mutedText,
        l10n.phoneCheckUnknown,
      ),
    };
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: colour),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colour,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (viewModel.phoneCheck == PhoneCheck.notOnApp)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onInvite,
                icon: const Icon(Icons.person_add_rounded),
                label: Text(l10n.contactsInviteFriends),
              ),
            // Saved under their account name; another name if wanted.
            if (viewModel.nameFromAccount && !showingName)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onOtherName,
                icon: const Icon(Icons.edit_rounded),
                label: Text(l10n.contactUseOtherName),
              )
            // A different name typed (or picked): back to theirs.
            else if (account != null &&
                account.name.isNotEmpty &&
                viewModel.name.trim().isNotEmpty &&
                viewModel.name.trim() != account.name.trim())
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => onUseName(account.name),
                icon: const Icon(Icons.person_rounded),
                label: Text(l10n.phoneCheckUseName(account.name)),
              ),
          ],
        ),
      ),
    );
  }
}
