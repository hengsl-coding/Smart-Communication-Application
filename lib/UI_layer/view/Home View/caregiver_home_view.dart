import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Settings View/settings_view.dart';

/// Caregiver / family-member home. Linked elderly users, invitations and
/// safety alerts need Firebase (FCM + Firestore) and will be added then.
class CaregiverHomeView extends StatelessWidget {
  const CaregiverHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.caregiverHomeTitle),
        actions: [
          IconButton(
            iconSize: 32,
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsView()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            l10n.homeGreeting(user?.name ?? ''),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.caregiverHomeBody),
            ),
          ),
        ],
      ),
    );
  }
}
