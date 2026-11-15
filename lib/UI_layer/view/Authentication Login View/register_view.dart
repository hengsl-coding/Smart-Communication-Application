import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/form_validators.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Shared Widgets/password_field.dart';
import '../Shared Widgets/brand_header.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.elderly;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthenticationViewModel viewModel) async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await viewModel.register(
      name: _name.text,
      age: int.parse(_age.text.trim()),
      role: _role,
      email: _email.text,
      password: _password.text,
      phoneNumber: _phone.text,
    );
    // AppGate now shows the signed-in user's next screen underneath.
    if (ok && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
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
            BrandHeader(
              title: l10n.registerTitle,
              subtitle: l10n.appTitle,
              icon: Icons.person_add_alt_1_rounded,
              leading: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  color: Colors.white,
                  iconSize: 30,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
            ),
            BrandSheet(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.roleLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<UserRole>(
                    segments: [
                      ButtonSegment(
                        value: UserRole.elderly,
                        label: Text(l10n.roleElderly),
                        icon: const Icon(Icons.elderly),
                      ),
                      ButtonSegment(
                        value: UserRole.caregiver,
                        label: Text(l10n.roleCaregiver),
                        icon: const Icon(Icons.family_restroom),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: (s) => setState(() => _role = s.first),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: l10n.nameLabel,
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => FormValidators.required(v)?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _age,
                    decoration: InputDecoration(
                      labelText: l10n.ageLabel,
                      prefixIcon: const Icon(Icons.cake_outlined),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) => FormValidators.age(v)?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(
                      labelText: l10n.emailLabel,
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => FormValidators.email(v)?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  // Shared with family members the user approves, so they
                  // can call them.
                  TextFormField(
                    controller: _phone,
                    decoration: InputDecoration(
                      labelText: l10n.phoneLabel,
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) => FormValidators.phone(v)?.message(l10n),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    label: l10n.passwordLabel,
                    isNewPassword: true,
                    validator: (v) => FormValidators.password(v)?.message(l10n),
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
                        : Text(l10n.registerButton),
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
