import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Cloud Sync ViewModel/cloud_sync_viewmodel.dart';
import '../../viewmodel/Language ViewModel/language_viewmodel.dart';
import '../Voice Assistance View/voice_settings_section.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.watch<LanguageViewModel>();
    final isSignedIn =
        context.watch<AuthenticationViewModel>().currentUser != null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.languageSetting,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          RadioGroup<AppLanguage>(
            groupValue: language.language,
            onChanged: (value) => language.selectLanguage(value!),
            child: Column(
              children: [
                RadioListTile(
                  value: AppLanguage.english,
                  title: Text(l10n.languageEnglish),
                ),
                RadioListTile(
                  value: AppLanguage.malay,
                  title: Text(l10n.languageMalay),
                ),
              ],
            ),
          ),
          if (isSignedIn) ...[
            const Divider(height: 48),
            const VoiceSettingsSection(),
          ],
          const SizedBox(height: 32),
          Row(
            children: [
              Icon(
                context.watch<CloudSyncViewModel>().isEnabled
                    ? Icons.cloud_done
                    : Icons.cloud_off,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.watch<CloudSyncViewModel>().isEnabled
                      ? l10n.cloudSyncOn
                      : l10n.cloudSyncOff,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              final auth = context.read<AuthenticationViewModel>();
              Navigator.of(context).popUntil((r) => r.isFirst);
              await auth.logout();
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }
}
