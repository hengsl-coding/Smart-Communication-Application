import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';

/// "Verify your email": shown after registering, and at sign-in until the
/// link Firebase emailed has been tapped. Coming back to the app (from
/// Gmail) checks again by itself.
class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  late final AppLifecycleListener _lifecycle;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () =>
          context.read<AuthenticationViewModel>().checkEmailVerified(),
    );
    // Counts down the "Resend" wait.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final l10n = context.l10n;
    final verified = await context
        .read<AuthenticationViewModel>()
        .checkEmailVerified();
    if (verified != true && mounted) {
      showAppSnackBar(
        context,
        // Not checked is not the same as not verified.
        verified == null ? l10n.errorNetwork : l10n.verifyEmailNotYet,
        isError: true,
      );
    }
  }

  Future<void> _resend() async {
    final l10n = context.l10n;
    final sent = await context
        .read<AuthenticationViewModel>()
        .resendVerificationEmail();
    if (mounted) {
      showAppSnackBar(
        context,
        sent ? l10n.verifyEmailSent : l10n.verifyEmailSendFailed,
        isError: !sent,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthenticationViewModel>();
    final email = auth.currentUser?.email ?? '';
    final wait = auth.resendSecondsLeft;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppTheme.tealSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_unread_rounded,
                  color: AppTheme.tealDark,
                  size: 52,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                l10n.verifyEmailTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  color: AppTheme.navy,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.verifyEmailBody(email),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.navy, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.verifyEmailSpamHint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 16),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: auth.isLoading ? null : _check,
              icon: const Icon(Icons.verified_rounded),
              label: Text(l10n.verifyEmailDone),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: wait > 0 ? null : _resend,
              icon: const Icon(Icons.forward_to_inbox_rounded),
              label: Text(
                wait > 0
                    ? l10n.verifyEmailResendIn(wait)
                    : l10n.verifyEmailResend,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.read<AuthenticationViewModel>().logout(),
              child: Text(l10n.verifyEmailOtherAccount),
            ),
          ],
        ),
      ),
    );
  }
}
