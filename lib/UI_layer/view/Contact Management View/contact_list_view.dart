import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Caregiver Link View/link_request_card.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Shared Widgets/voice_tip_card.dart';
import 'contact_form_view.dart';
import 'widgets/contact_card.dart';
import '../Shared Widgets/skeleton.dart';

class ContactListView extends StatelessWidget {
  const ContactListView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ContactListViewModel>();
    final links = context.watch<CaregiverLinkViewModel>();
    final userId = viewModel.elderlyUserId;
    // Design: a full-width teal button at the end of the list.
    final addButton = userId == null
        ? const SizedBox.shrink()
        : FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
            ),
            onPressed: () => openContactForm(context, elderlyUserId: userId),
            icon: const Icon(Icons.person_add_rounded),
            label: Text(l10n.addContact),
          );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.contactsTitle)),
      body: viewModel.isLoading
          ? SkeletonList(label: l10n.loadingLabel)
          : viewModel.contacts.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const LinkRequestsSection(),
                FeatureBanner(
                  colors: AppTheme.contacts,
                  icon: Icons.contacts_rounded,
                  text: l10n.noContacts,
                ),
                const SizedBox(height: 16),
                addButton,
                const SizedBox(height: 12),
                VoiceTipCard(phrase: l10n.exampleCallDaughter),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
              // Link requests from caregivers come first; the last item
              // teaches the voice command for calling.
              itemCount: viewModel.contacts.length + 3,
              separatorBuilder: (_, index) => SizedBox(
                height: index == 0 && links.requests.isEmpty ? 0 : 12,
              ),
              itemBuilder: (context, item) {
                if (item == 0) return const LinkRequestsSection();
                final index = item - 1;
                if (index == viewModel.contacts.length) return addButton;
                if (index > viewModel.contacts.length) {
                  return VoiceTipCard(phrase: l10n.exampleCallDaughter);
                }
                final contact = viewModel.contacts[index];
                final link = links.linkFor(contact);
                return ContactCard(
                  contact: contact,
                  link: link,
                  onRevokeLink: link == null
                      ? null
                      : () => _revokeLink(context, links, link),
                  onAlertPreferencesChanged: link == null
                      ? null
                      : ({
                          emergencyAlerts,
                          safeZoneAlerts,
                          wellbeingSharing,
                          backup,
                        }) async {
                          final error = await links.setAlertPreferences(
                            link,
                            emergencyAlerts: emergencyAlerts,
                            safeZoneAlerts: safeZoneAlerts,
                            wellbeingSharing: wellbeingSharing,
                            backup: backup,
                          );
                          if (error != null && context.mounted) {
                            showAppSnackBar(
                              context,
                              l10n.linkErrorUnavailable,
                              isError: true,
                            );
                          }
                        },
                  onCall: () => _call(context, viewModel, contact),
                  onEdit: () => openContactForm(
                    context,
                    elderlyUserId: contact.elderlyUserId,
                    existing: contact,
                  ),
                  onSetPrimary: () => _setPrimary(context, viewModel, contact),
                  onRemove: () => _remove(context, viewModel, contact),
                  onReadName: () =>
                      context.read<VoiceAssistanceViewModel>().speak(
                        l10n.contactSpeech(
                          contact.name,
                          contact.relationshipLabel,
                        ),
                      ),
                );
              },
            ),
    );
  }

  Future<void> _revokeLink(
    BuildContext context,
    CaregiverLinkViewModel links,
    CaregiverLink link,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.revokeLinkButton),
        content: Text(l10n.revokeLinkConfirm(link.caregiverName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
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

  Future<void> _call(
    BuildContext context,
    ContactListViewModel viewModel,
    TrustedContact contact,
  ) async {
    final opened = await viewModel.call(contact);
    if (!opened && context.mounted) {
      showAppSnackBar(context, context.l10n.dialFailed, isError: true);
    }
  }

  Future<void> _setPrimary(
    BuildContext context,
    ContactListViewModel viewModel,
    TrustedContact contact,
  ) async {
    final error = await viewModel.setPrimary(contact);
    if (context.mounted) _report(context, error, context.l10n.primaryUpdated);
  }

  Future<void> _remove(
    BuildContext context,
    ContactListViewModel viewModel,
    TrustedContact contact,
  ) async {
    final l10n = context.l10n;
    if (viewModel.isLastEmergencyContact(contact)) {
      _report(context, ContactError.lastEmergencyContact, '');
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
    if (context.mounted) _report(context, error, l10n.contactRemoved);
  }

  void _report(BuildContext context, ContactError? error, String success) {
    final l10n = context.l10n;
    if (error == null) {
      showAppSnackBar(context, success);
    } else {
      showAppSnackBar(context, error.message(l10n), isError: true);
    }
  }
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
