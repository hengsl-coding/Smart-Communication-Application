import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Friend ViewModel/friend_viewmodel.dart';
import '../Shared Widgets/feature_widgets.dart';
import 'link_caregiver_view.dart';

/// Friend requests from other elderly users, each with Decline and Accept.
/// Shows nothing when there are none (or for a caregiver account).
class FriendRequestsSection extends StatelessWidget {
  const FriendRequestsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<FriendViewModel?>()?.requests ?? const [];
    if (requests.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Semantics(
            header: true,
            child: Text(
              context.l10n.friendRequestsTitle,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                color: AppTheme.navy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        for (final request in requests) FriendRequestCard(request),
      ],
    );
  }
}

/// Teal card: who asks to be friends, their number, and what friends can
/// do (chat and calls, no alerts or sharing).
class FriendRequestCard extends StatelessWidget {
  const FriendRequestCard(this.request, {super.key});

  final CaregiverLink request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final friends = context.watch<FriendViewModel>();
    final name = request.caregiverName;

    Future<void> answer({required bool accept}) async {
      // The card disappears once answered: the screen's messenger is used.
      final messenger = ScaffoldMessenger.of(context);
      final errorColor = Theme.of(context).colorScheme.error;
      final error = accept
          ? await friends.accept(request)
          : await friends.decline(request);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error != null
                  ? linkErrorText(l10n, error)
                  : accept
                  ? l10n.friendAccepted(name)
                  : l10n.friendDeclined,
            ),
            backgroundColor: error != null ? errorColor : null,
          ),
        );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.tealSurface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.teal, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBadge(
                icon: Icons.people_alt_rounded,
                color: AppTheme.tealDark,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.friendReceivedNote(name),
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (request.caregiverPhone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        PhoneNumber.display(request.caregiverPhone),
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
          const SizedBox(height: 8),
          Text(
            l10n.friendRequestExplain,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: friends.isBusy
                      ? null
                      : () => answer(accept: false),
                  child: Text(l10n.declineButton),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: friends.isBusy ? null : () => answer(accept: true),
                  child: Text(l10n.friendAccept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
