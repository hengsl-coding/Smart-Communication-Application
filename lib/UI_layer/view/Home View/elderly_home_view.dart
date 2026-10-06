import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../Contact Management View/contact_list_view.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Settings View/settings_view.dart';
import 'widgets/feature_tile.dart';
import 'widgets/sos_hold_button.dart';

class ElderlyHomeView extends StatelessWidget {
  const ElderlyHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final contacts = context.watch<ContactListViewModel>();
    final primary = contacts.primaryContact;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeGreeting(user?.name ?? '')),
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: SosHoldButton(
                label: l10n.sosLabel,
                hint: l10n.sosHoldHint,
                // Emergency and Fall Response is Increment 4.
                onActivated: () => showAppSnackBar(context, l10n.sosComingSoon),
              ),
            ),
            if (primary != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () async {
                  final opened = await contacts.call(primary);
                  if (!opened && context.mounted) {
                    showAppSnackBar(context, l10n.dialFailed, isError: true);
                  }
                },
                icon: const Icon(Icons.call),
                label: Text(l10n.callPrimaryButton(primary.name)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.safeGreen,
                  minimumSize: const Size.fromHeight(64),
                ),
              ),
            ],
            const SizedBox(height: 24),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                FeatureTile(
                  icon: Icons.contacts,
                  label: l10n.tileContacts,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ContactListView(),
                    ),
                  ),
                ),
                FeatureTile(
                  icon: Icons.medication,
                  label: l10n.tileReminders,
                  subtitle: l10n.comingSoon,
                ),
                FeatureTile(
                  icon: Icons.share_location,
                  label: l10n.tileSafeZone,
                  subtitle: l10n.comingSoon,
                ),
                FeatureTile(
                  icon: Icons.record_voice_over,
                  label: l10n.tileVoice,
                  subtitle: l10n.comingSoon,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
