import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Forgot Password (Heng Siang Lun, Figure 4.5.2), adapted from the
/// MysteryMalaysia flow: enter the e-mail, then a "check your e-mail" step.
/// Firebase e-mails a link to its own secure page for choosing the new
/// password, after which the user signs in as usual.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthenticationViewModel>().sendPasswordReset(
      _email.text,
    );
    if (ok && mounted) setState(() => _sent = true);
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
                      l10n.resetLinkSentBody(_email.text.trim()),
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.backToSignInButton),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: viewModel.isLoading ? null : _send,
                      child: Text(l10n.resendLinkButton),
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
                          : Text(l10n.sendResetLinkButton),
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
