import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Language ViewModel/language_viewmodel.dart';

/// First-launch screen. Both language names are always shown in their own
/// language so the user can recognise their choice.
class LanguageSelectionView extends StatelessWidget {
  const LanguageSelectionView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.read<LanguageViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.translate, size: 72),
                const SizedBox(height: 16),
                Text(
                  'Choose your language\nPilih bahasa anda',
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.chooseLanguageSubtitle,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () =>
                      viewModel.selectLanguage(AppLanguage.english),
                  child: Text(l10n.languageEnglish),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => viewModel.selectLanguage(AppLanguage.malay),
                  child: Text(l10n.languageMalay),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
