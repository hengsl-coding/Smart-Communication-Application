import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_dependencies.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Opens the add/edit form. Resolves to `true` when a contact was saved.
Future<bool> openContactForm(
  BuildContext context, {
  required String elderlyUserId,
  TrustedContact? existing,
  bool isInitialSetup = false,
}) async {
  final dependencies = context.read<AppDependencies>();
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
  late final TextEditingController _relationship;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<ContactFormViewModel>();
    _name = TextEditingController(text: viewModel.name);
    _relationship = TextEditingController(text: viewModel.relationship);
    _phone = TextEditingController(text: viewModel.phone);
  }

  @override
  void dispose() {
    _name.dispose();
    _relationship.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(ContactFormViewModel viewModel) async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final ok = await viewModel.save();
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(context, l10n.contactSaved);
      Navigator.of(context).pop(true);
    } else {
      final message =
          viewModel.saveError?.message(l10n) ?? l10n.contactSaveFailed;
      showAppSnackBar(context, message, isError: true);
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
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: l10n.nameLabel,
                      prefixIcon: const Icon(Icons.person_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                    onChanged: (v) => viewModel.name = v,
                    validator: (_) => viewModel.nameError?.message(l10n),
                  ),
                  const SizedBox(height: 16),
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
                  TextFormField(
                    controller: _phone,
                    decoration: InputDecoration(
                      labelText: l10n.phoneLabel,
                      prefixIcon: const Icon(Icons.phone_rounded),
                    ),
                    keyboardType: TextInputType.phone,
                    onChanged: (v) => viewModel.phone = v,
                    validator: (_) => viewModel.phoneError?.message(l10n),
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
