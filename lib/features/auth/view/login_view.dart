import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../l10n/l10n_extensions.dart';
import '../viewmodel/auth_view_model.dart';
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

  Future<void> _submit(AuthViewModel viewModel) async {
    if (!_formKey.currentState!.validate()) return;
    await viewModel.signIn(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<AuthViewModel>();
    final errorText = viewModel.error?.message(l10n) ??
        (viewModel.hasUnexpectedError ? l10n.errorGeneric : null);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(l10n.appTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center),
              const SizedBox(height: 32),
              TextFormField(
                controller: _email,
                decoration: InputDecoration(labelText: l10n.emailLabel),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (v) => Validators.email(v)?.message(l10n),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(labelText: l10n.passwordLabel),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                validator: (v) => Validators.required(v)?.message(l10n),
                onFieldSubmitted: (_) => _submit(viewModel),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 16),
                Text(errorText,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 18)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: viewModel.isBusy ? null : () => _submit(viewModel),
                child: viewModel.isBusy
                    ? const CircularProgressIndicator()
                    : Text(l10n.loginButton),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  viewModel.clearError();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const RegisterView()));
                },
                child: Text(l10n.noAccountPrompt),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
