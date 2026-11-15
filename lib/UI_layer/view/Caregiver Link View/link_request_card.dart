import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../Shared Widgets/feature_widgets.dart';
import 'link_caregiver_view.dart';

/// The elderly user's pending link requests from caregiver accounts, each
/// with Decline and Approve (UC-04 A10, FR4.14). Shows nothing when there
/// are none.
class LinkRequestsSection extends StatelessWidget {
  const LinkRequestsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<CaregiverLinkViewModel>().requests;
    if (requests.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Semantics(
            header: true,
            child: Text(
              context.l10n.linkRequestsTitle,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                color: AppTheme.navy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        for (final request in requests) LinkRequestCard(request),
      ],
    );
  }
}

/// Before approving: the elderly user's own number, so the caregiver can
/// call them, and whether to share their well-being summary. Both are
/// optional; returns `null` when cancelled.
Future<({String phone, bool shareWellbeing})?> _askMyPhone(
  BuildContext context,
  CaregiverLinkViewModel links,
  String caregiverName,
) {
  final controller = TextEditingController(text: links.sharedPhone);
  String? error;
  var share = false;
  return showDialog<({String phone, bool shareWellbeing})>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return StatefulBuilder(
        builder: (context, setState) {
          void submit() {
            if (!links.isValidSharedPhone(controller.text)) {
              setState(() => error = l10n.errorInvalidPhone);
              return;
            }
            Navigator.pop(context, (
              phone: controller.text.trim(),
              shareWellbeing: share,
            ));
          }

          return AlertDialog(
            title: Text(l10n.shareMyPhoneTitle),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.shareMyPhoneBody(caregiverName),
                  style: const TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  autofocus: true,
                  onSubmitted: (_) => submit(),
                  decoration: InputDecoration(
                    labelText: l10n.myPhoneLabel,
                    prefixIcon: const Icon(Icons.phone_rounded),
                    errorText: error,
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: share,
                  onChanged: (value) => setState(() => share = value),
                  title: Text(l10n.shareWellbeingSwitch(caregiverName)),
                  subtitle: Text(l10n.shareWellbeingDetail),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.cancelButton),
              ),
              FilledButton(onPressed: submit, child: Text(l10n.approveButton)),
            ],
          );
        },
      );
    },
  ).whenComplete(controller.dispose);
}

/// Orange card: who asks, as what, and their phone number.
class LinkRequestCard extends StatelessWidget {
  const LinkRequestCard(this.request, {super.key});

  final CaregiverLink request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final links = context.watch<CaregiverLinkViewModel>();

    Future<void> answer({required bool approve}) async {
      // This card disappears once the request is answered, so the message
      // is shown through the screen's messenger, captured now.
      final messenger = ScaffoldMessenger.of(context);
      final errorColor = Theme.of(context).colorScheme.error;
      ({String phone, bool shareWellbeing})? answers;
      if (approve) {
        answers = await _askMyPhone(context, links, request.caregiverName);
        if (answers == null) return; // cancelled
      }
      final error = approve
          ? await links.approve(
              request,
              myPhone: answers!.phone,
              shareWellbeing: answers.shareWellbeing,
            )
          : await links.decline(request);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error != null
                  ? linkErrorText(l10n, error)
                  : approve
                  ? l10n.requestApproved(request.caregiverName)
                  : l10n.requestDeclined,
            ),
            backgroundColor: error != null ? errorColor : null,
          ),
        );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.orangeSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.orange, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.person_add_alt_1_rounded,
                color: Color(0xFFD86A00),
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.linkRequestText(
                        request.caregiverName,
                        request.relationshipType,
                      ),
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (request.caregiverPhone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        request.caregiverPhone,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: links.isBusy
                      ? null
                      : () => answer(approve: false),
                  child: Text(l10n.declineButton),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: links.isBusy ? null : () => answer(approve: true),
                  child: Text(l10n.approveButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
