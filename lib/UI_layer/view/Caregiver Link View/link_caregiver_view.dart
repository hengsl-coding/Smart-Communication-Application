import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

Future<void> openLinkCaregiverView(
  BuildContext context,
  TrustedContact contact,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => LinkCaregiverView(contact: contact)),
);

/// Invites the caregiver account behind a trusted contact (UC-04 A10). The
/// link stays pending until the caregiver accepts it in their app.
class LinkCaregiverView extends StatefulWidget {
  const LinkCaregiverView({super.key, required this.contact});

  final TrustedContact contact;

  @override
  State<LinkCaregiverView> createState() => _LinkCaregiverViewState();
}

class _LinkCaregiverViewState extends State<LinkCaregiverView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final error = await context.read<CaregiverLinkViewModel>().invite(
      widget.contact,
      _email.text,
    );
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, linkErrorText(l10n, error), isError: true);
      return;
    }
    showAppSnackBar(context, l10n.invitationSent);
    Navigator.of(context).pop();
  }

  static String linkErrorText(AppLocalizations l10n, CaregiverLinkError e) =>
      switch (e) {
        CaregiverLinkError.accountNotFound => l10n.linkErrorNotFound,
        CaregiverLinkError.notCaregiverAccount => l10n.linkErrorNotCaregiver,
        CaregiverLinkError.ownAccount => l10n.linkErrorOwnAccount,
        CaregiverLinkError.alreadyLinked => l10n.linkErrorAlreadyLinked,
        CaregiverLinkError.unavailable => l10n.linkErrorUnavailable,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBusy = context.watch<CaregiverLinkViewModel>().isBusy;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.linkCaregiverButton)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FeatureBanner(
              colors: AppTheme.contacts,
              icon: Icons.link_rounded,
              text: l10n.linkCaregiverIntro(widget.contact.name),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.caregiverEmailLabel,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return l10n.errorRequired;
                if (!text.contains('@')) return l10n.errorInvalidEmail;
                return null;
              },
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
              label: Text(l10n.sendInvitationButton),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.linkCaregiverPrivacy,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
