import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Check Request ViewModel/check_request_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';

/// Elderly home: a caregiver asks "Are you OK?", answered with one big
/// button each way.
class CheckRequestCards extends StatelessWidget {
  const CheckRequestCards({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final checks = context.watch<CheckRequestViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final request in checks.pending)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppTheme.navy, width: 2),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        l10n.checkRequestTitle(request.caregiverName),
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          color: AppTheme.navy,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    // Whether the caregiver got the answer (and a retry).
                    switch (checks.deliveryOf(request)) {
                      CheckAnswerDelivery.sending => Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.checkAnswerSending,
                          style: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      CheckAnswerDelivery.failed => Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                l10n.checkAnswerFailed,
                                style: const TextStyle(
                                  color: AppTheme.sosRed,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              onPressed: () => checks.retry(request),
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(l10n.checkAnswerRetry),
                            ),
                          ],
                        ),
                      ),
                      _ => const SizedBox.shrink(),
                    },
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.safeGreen,
                        minimumSize: const Size.fromHeight(64),
                        textStyle: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => checks.answer(request, CheckAnswer.ok),
                      icon: const Icon(Icons.thumb_up_alt_rounded, size: 30),
                      label: Text(l10n.checkAnswerOk),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.sosRed,
                        minimumSize: const Size.fromHeight(64),
                        textStyle: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => checks.answer(request, CheckAnswer.help),
                      icon: const Icon(Icons.sos_rounded, size: 30),
                      label: Text(l10n.checkAnswerHelp),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Caregiver: "Ask: Are you OK?" for a linked person, and their answer.
class AskAreYouOkButton extends StatelessWidget {
  const AskAreYouOkButton({super.key, required this.link});

  final CaregiverLink link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final checks = context.watch<CheckRequestViewModel>();
    if (!checks.isAvailable) return const SizedBox.shrink();
    final request = checks.requestFor(link.linkId);
    final time = DateFormat.jm(Localizations.localeOf(context).languageCode);
    final (String? status, Color colour) = switch (request?.answer) {
      _ when request == null => (null, AppTheme.navy),
      CheckAnswer.ok => (
        l10n.checkAnsweredOk(
          link.elderlyName,
          time.format(request.answeredAt ?? request.requestedAt),
        ),
        AppTheme.safeGreen,
      ),
      CheckAnswer.help => (
        l10n.checkAnsweredHelp(link.elderlyName),
        AppTheme.sosRed,
      ),
      null => (
        l10n.checkWaiting(time.format(request.requestedAt)),
        AppTheme.mutedText,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: () async {
            final sent = await checks.ask(link);
            if (!context.mounted) return;
            showAppSnackBar(
              context,
              sent ? l10n.checkAskSent(link.elderlyName) : l10n.errorGeneric,
              isError: !sent,
            );
          },
          icon: const Icon(Icons.waving_hand_rounded),
          label: Text(l10n.checkAskButton),
        ),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              status,
              style: TextStyle(
                color: colour,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
