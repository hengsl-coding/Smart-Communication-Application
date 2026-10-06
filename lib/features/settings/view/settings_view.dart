import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../auth/viewmodel/auth_view_model.dart';
import '../viewmodel/language_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.watch<LanguageViewModel>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.languageSetting,
              style: Theme.of(context).textTheme.titleMedium),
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
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () async {
              final auth = context.read<AuthViewModel>();
              Navigator.of(context).popUntil((r) => r.isFirst);
              await auth.signOut();
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }
}
