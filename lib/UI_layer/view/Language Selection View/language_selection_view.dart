import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Language ViewModel/language_viewmodel.dart';
import '../Shared Widgets/brand_header.dart';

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
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const BrandHeader(
            icon: Icons.translate_rounded,
            title: 'Choose your language\nPilih bahasa anda',
          ),
          BrandSheet(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.chooseLanguageSubtitle, style: textTheme.bodyLarge),
                const SizedBox(height: 24),
                _LanguageOption(
                  code: 'EN',
                  label: l10n.languageEnglish,
                  onTap: () => viewModel.selectLanguage(AppLanguage.english),
                ),
                const SizedBox(height: 16),
                _LanguageOption(
                  code: 'BM',
                  label: l10n.languageMalay,
                  onTap: () => viewModel.selectLanguage(AppLanguage.malay),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.code,
    required this.label,
    required this.onTap,
  });

  final String code;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: scheme.primary,
                  child: Text(
                    code,
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: scheme.primary,
                size: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
