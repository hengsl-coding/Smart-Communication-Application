import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../Shared Widgets/phone_number_field.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/more_info.dart';

Future<void> openLinkElderlyView(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LinkElderlyView()));

/// Text for a failed link request or answer.
String linkErrorText(AppLocalizations l10n, CaregiverLinkError e) =>
    switch (e) {
      CaregiverLinkError.accountNotFound => l10n.linkErrorNotFound,
      CaregiverLinkError.notElderlyAccount => l10n.linkErrorNotElderly,
      CaregiverLinkError.notCaregiverAccount => l10n.linkErrorNotCaregiver,
      CaregiverLinkError.ownAccount => l10n.linkErrorOwnAccount,
      CaregiverLinkError.alreadyLinked => l10n.linkErrorAlreadyLinked,
      CaregiverLinkError.notAllowed => l10n.linkErrorNotAllowed,
      CaregiverLinkError.unavailable => l10n.linkErrorUnavailable,
    };

/// The caregiver asks to link with an elderly user's account (UC-04 A10).
/// The link stays pending until the elderly user approves it in their app;
/// approving adds the caregiver to their trusted contacts.
class LinkElderlyView extends StatefulWidget {
  const LinkElderlyView({super.key});

  @override
  State<LinkElderlyView> createState() => _LinkElderlyViewState();
}

class _LinkElderlyViewState extends State<LinkElderlyView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _relationship = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _relationship.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final error = await context.read<CaregiverHomeViewModel>().requestLink(
      elderlyEmail: _email.text,
      phone: _phone.text,
      relationship: _relationship.text,
    );
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, linkErrorText(l10n, error), isError: true);
      return;
    }
    showAppSnackBar(context, l10n.requestSent);
    Navigator.of(context).pop();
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
    final isBusy = context.watch<CaregiverHomeViewModel>().isBusy;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.linkElderlyButton)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FeatureBanner(
              colors: AppTheme.contacts,
              icon: Icons.link_rounded,
              text: l10n.linkElderlyIntro,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.elderlyEmailLabel,
                prefixIcon: const Icon(Icons.email_rounded),
              ),
              validator: (value) => FormValidators.email(value)?.message(l10n),
            ),
            const SizedBox(height: 16),
            PhoneNumberField(
              controller: _phone,
              label: l10n.yourPhoneLabel,
              validator: (value) => FormValidators.phone(value)?.message(l10n),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _relationship,
              decoration: InputDecoration(
                labelText: l10n.yourRelationshipLabel,
                prefixIcon: const Icon(Icons.diversity_1_rounded),
              ),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              validator: (value) =>
                  FormValidators.required(value)?.message(l10n),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final label in _relationshipSuggestions(l10n))
                  ChoiceChip(
                    label: Text(label, style: const TextStyle(fontSize: 18)),
                    selected: _relationship.text == label,
                    onSelected: (_) =>
                        setState(() => _relationship.text = label),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isBusy ? null : _send,
              icon: isBusy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(l10n.sendRequestButton),
            ),
            const SizedBox(height: 16),
            MoreInfo(
              summary: l10n.linkPrivacyShort,
              details: l10n.linkElderlyPrivacy,
            ),
          ],
        ),
      ),
    );
  }
}
