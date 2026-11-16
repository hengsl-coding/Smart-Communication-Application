import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/code_field.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/password_field.dart';

/// Forgot Password (Heng Siang Lun, Figure 4.5.2), adapted from the
/// MysteryMalaysia flow: enter the e-mail, then a "check your e-mail" step
/// where the user types the 6-digit code that was e-mailed and a new
/// password, then signs in with it.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    if (!_sent && !_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthenticationViewModel>().sendResetCode(
      _email.text,
    );
    if (!ok || !mounted) return;
    if (_sent) showAppSnackBar(context, l10n.codeSent);
    setState(() => _sent = true);
  }

  Future<void> _reset() async {
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthenticationViewModel>().resetPassword(
      email: _email.text,
      code: _code.text,
      newPassword: _new.text,
    );
    if (!ok || !mounted) return;
    showAppSnackBar(context, l10n.resetPasswordDone);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final viewModel = context.watch<AuthenticationViewModel>();
    final errorText =
        viewModel.error?.message(l10n) ??
        (viewModel.hasUnexpectedError ? l10n.errorGeneric : null);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: _sent
                ? [
                    const Icon(Icons.mark_email_read, size: 80),
                    const SizedBox(height: 16),
                    Text(
                      l10n.resetLinkSentTitle,
                      style: textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.resetCodeSentBody(_email.text.trim()),
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.codeSpamHint, style: textTheme.bodyMedium),
                    const SizedBox(height: 20),
                    CodeField(
                      controller: _code,
                      label: l10n.codeLabel,
                      autofocus: true,
                      validator: (v) => FormValidators.code(v)?.message(l10n),
                    ),
                    const SizedBox(height: 16),
                    PasswordField(
                      controller: _new,
                      label: l10n.newPasswordLabel,
                      isNewPassword: true,
                      validator: (v) =>
                          FormValidators.password(v)?.message(l10n),
                    ),
                    const SizedBox(height: 16),
                    PasswordField(
                      controller: _confirm,
                      label: l10n.confirmPasswordLabel,
                      isNewPassword: true,
                      validator: (v) =>
                          v != _new.text ? l10n.passwordsDoNotMatch : null,
                      onSubmitted: (_) => _reset(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 16),
                      _ErrorBanner(errorText),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: viewModel.isLoading ? null : _reset,
                      child: viewModel.isLoading
                          ? const CircularProgressIndicator()
                          : Text(l10n.resetPasswordButton),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: viewModel.isLoading ? null : _send,
                      child: Text(l10n.codeResend),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.backToSignInButton),
                    ),
                  ]
                : [
                    FeatureBanner(
                      colors: AppTheme.voice,
                      icon: Icons.lock_reset_rounded,
                      text: l10n.forgotPasswordIntro,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _email,
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        prefixIcon: const Icon(Icons.mail_outline_rounded),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) => FormValidators.email(v)?.message(l10n),
                      onFieldSubmitted: (_) => _send(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 16),
                      _ErrorBanner(errorText),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: viewModel.isLoading ? null : _send,
                      child: viewModel.isLoading
                          ? const CircularProgressIndicator()
                          : Text(l10n.sendResetCodeButton),
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

/// Error shown in a clear red box (MysteryMalaysia AuthErrorBanner style).
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onErrorContainer, fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
