import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Language ViewModel/language_viewmodel.dart';

/// First-launch screen (design frame 01). Both language names are always
/// shown in their own language so the user can recognise their choice; the
/// choice is confirmed with Continue.
class LanguageSelectionView extends StatefulWidget {
  const LanguageSelectionView({super.key});

  @override
  State<LanguageSelectionView> createState() => _LanguageSelectionViewState();
}

class _LanguageSelectionViewState extends State<LanguageSelectionView> {
  AppLanguage _selected = AppLanguage.english;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topInset = MediaQuery.paddingOf(context).top;
    final malay = _selected == AppLanguage.malay;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Logo on navy; the light page below fills the screen.
                ColoredBox(
                  color: AppTheme.navy,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, topInset + 32, 24, 28),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppTheme.teal,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusLarge,
                            ),
                          ),
                          child: const Icon(
                            Icons.mic_none_rounded,
                            size: 46,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.appTagline,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.headerMuted,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Sheet, its rounded corners over the navy.
                ColoredBox(
                  color: AppTheme.navy,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            'Choose your language / Pilih bahasa anda',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTheme.displayFont,
                              color: AppTheme.navy,
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.chooseLanguageSubtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _LanguageOption(
                          code: 'EN',
                          label: l10n.languageEnglish,
                          subtitle: 'Bahasa Inggeris',
                          selected: !malay,
                          onTap: () =>
                              setState(() => _selected = AppLanguage.english),
                        ),
                        const SizedBox(height: 16),
                        _LanguageOption(
                          code: 'BM',
                          label: l10n.languageMalay,
                          subtitle: 'Malay',
                          selected: malay,
                          onTap: () =>
                              setState(() => _selected = AppLanguage.malay),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Continue stays in view, in the chosen language.
          ColoredBox(
            color: AppTheme.surface,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(64),
                  ),
                  onPressed: () => context
                      .read<LanguageViewModel>()
                      .selectLanguage(_selected),
                  child: Text(
                    malay ? 'Teruskan' : 'Continue',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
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
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radius);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? AppTheme.tealSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppTheme.tealDark : AppTheme.border,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 80),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.tealDark
                            : AppTheme.indigoSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        code,
                        style: TextStyle(
                          color: selected ? Colors.white : AppTheme.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: AppTheme.navy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        ExcludeSemantics(
                          child: Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Radio mark.
                  ExcludeSemantics(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? AppTheme.tealDark : null,
                        border: Border.all(
                          color: selected ? AppTheme.tealDark : AppTheme.border,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
