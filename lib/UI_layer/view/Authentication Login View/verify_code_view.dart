import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/code_field.dart';

/// "Confirm your email" after registering, or "New phone sign-in" the first
/// time an account signs in on this phone: the user types the 6-digit code
/// that was emailed to them (see [AuthenticationViewModel.pendingCode]).
class VerifyCodeView extends StatefulWidget {
  const VerifyCodeView({super.key});

  @override
  State<VerifyCodeView> createState() => _VerifyCodeViewState();
}

class _VerifyCodeViewState extends State<VerifyCodeView> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Counts down the "Send a new code" wait.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthenticationViewModel>().confirmCode(
      _code.text,
    );
    if (!ok && mounted) _code.clear();
  }

  Future<void> _resend() async {
    final l10n = context.l10n;
    final sent = await context.read<AuthenticationViewModel>().resendCode();
    if (sent && mounted) {
      _code.clear();
      showAppSnackBar(context, l10n.codeSent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthenticationViewModel>();
    final email = auth.currentUser?.email ?? '';
    final isDevice = auth.pendingCode == CodePurpose.device;
    final wait = auth.resendSecondsLeft;
    final errorText =
        auth.error?.message(l10n) ??
        (auth.hasUnexpectedError ? l10n.errorGeneric : null);

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: AppTheme.tealSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDevice
                        ? Icons.phonelink_lock_rounded
                        : Icons.mark_email_unread_rounded,
                    color: AppTheme.tealDark,
                    size: 52,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  isDevice ? l10n.codeTitleDevice : l10n.codeTitleRegister,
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
              if (isDevice) ...[
                Text(
                  l10n.codeDeviceHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.navy, fontSize: 18),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                l10n.codeBody(email),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.navy, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.codeSpamHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 16),
              ),
              const SizedBox(height: 24),
              CodeField(
                controller: _code,
                label: l10n.codeLabel,
                autofocus: true,
                validator: (v) => FormValidators.code(v)?.message(l10n),
                onCompleted: (_) => _confirm(),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    errorText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: auth.isLoading ? null : _confirm,
                icon: const Icon(Icons.verified_rounded),
                label: Text(l10n.codeConfirm),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: wait > 0 || auth.isLoading ? null : _resend,
                icon: const Icon(Icons.forward_to_inbox_rounded),
                label: Text(
                  wait > 0 ? l10n.codeResendIn(wait) : l10n.codeResend,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    context.read<AuthenticationViewModel>().logout(),
                child: Text(l10n.codeOtherAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
