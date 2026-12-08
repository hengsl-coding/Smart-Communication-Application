import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/password_field.dart';
import '../Shared Widgets/app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Change Password from Profile & Accessibility (as in MysteryMalaysia's
/// profile): the current password is checked first.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final auth = context.read<AuthenticationViewModel>();
    final ok = await auth.changePassword(
      currentPassword: _current.text,
      newPassword: _new.text,
    );
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(context, l10n.passwordChanged);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<AuthenticationViewModel>();
    final errorText =
        viewModel.error?.message(l10n) ??
        (viewModel.hasUnexpectedError ? l10n.errorGeneric : null);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePasswordTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FeatureBanner(
              colors: AppTheme.voice,
              icon: Icons.lock_rounded,
              text: l10n.changePasswordIntro,
            ),
            const SizedBox(height: 20),
            PasswordField(
              controller: _current,
              label: l10n.currentPasswordLabel,
              validator: (v) => FormValidators.required(v)?.message(l10n),
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _new,
              label: l10n.newPasswordLabel,
              isNewPassword: true,
              validator: (v) => FormValidators.password(v)?.message(l10n),
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _confirm,
              label: l10n.confirmPasswordLabel,
              isNewPassword: true,
              validator: (v) =>
                  v != _new.text ? l10n.passwordsDoNotMatch : null,
              onSubmitted: (_) => _save(),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 16),
              Text(
                errorText,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 18,
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: viewModel.isLoading ? null : _save,
              child: viewModel.isLoading
                  ? const CircularProgressIndicator()
                  : Text(l10n.changePasswordTitle),
            ),
          ],
        ),
      ),
    );
  }
}
