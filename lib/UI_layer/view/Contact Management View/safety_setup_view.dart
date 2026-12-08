import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';

import '../Shared Widgets/feature_widgets.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import 'contact_form_view.dart';

/// Initial safety setup: an elderly user must add at least one emergency
/// contact before reaching the home screen (FR4.11, constraint C4).
class SafetySetupView extends StatelessWidget {
  const SafetySetupView({super.key, required this.elderlyUserId});

  final String elderlyUserId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.safetySetupTitle),
        actions: [
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthenticationViewModel>().logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const HeroIcon(
              Icons.contact_emergency_rounded,
              color: AppTheme.sosRed,
            ),
            const SizedBox(height: 24),
            Text(
              l10n.safetySetupIntro,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => openContactForm(
                context,
                elderlyUserId: elderlyUserId,
                isInitialSetup: true,
              ),
              icon: const Icon(Icons.person_add),
              label: Text(l10n.addEmergencyContactButton),
            ),
          ],
        ),
      ),
    );
  }
}
