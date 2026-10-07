import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/form_validators.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/brand_header.dart';
import '../Shared Widgets/password_field.dart';
import 'forgot_password_view.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthenticationViewModel viewModel) async {
    if (!_formKey.currentState!.validate()) return;
    await viewModel.login(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<AuthenticationViewModel>();
    final errorText =
        viewModel.error?.message(l10n) ??
        (viewModel.hasUnexpectedError ? l10n.errorGeneric : null);

    return Scaffold(
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            BrandHeader(title: l10n.appTitle, subtitle: l10n.loginSubtitle),
            BrandSheet(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.loginTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(
                      labelText: l10n.emailLabel,
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) => FormValidators.email(v)?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    label: l10n.passwordLabel,
                    validator: (v) => FormValidators.required(v)?.message(l10n),
                    onSubmitted: (_) => _submit(viewModel),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        viewModel.clearError();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ForgotPasswordView(initialEmail: _email.text),
                          ),
                        );
                      },
                      child: Text(l10n.forgotPasswordButton),
                    ),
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
                    onPressed: viewModel.isLoading
                        ? null
                        : () => _submit(viewModel),
                    child: viewModel.isLoading
                        ? const CircularProgressIndicator()
                        : Text(l10n.loginButton),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      viewModel.clearError();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RegisterView(),
                        ),
                      );
                    },
                    child: Text(l10n.noAccountPrompt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
