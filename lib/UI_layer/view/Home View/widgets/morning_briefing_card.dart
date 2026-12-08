import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../viewmodel/Morning Briefing ViewModel/morning_briefing_viewmodel.dart';
import '../../Shared Widgets/haptics.dart';

/// In the morning: "Today's plan" with the briefing text and a button
/// that reads it aloud. Hidden after noon or when switched off.
class MorningBriefingCard extends StatelessWidget {
  const MorningBriefingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final briefing = context.watch<MorningBriefingViewModel>();
    if (!briefing.showCard) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.wb_sunny_rounded,
                    color: AppTheme.orange,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.briefingCardTitle,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: AppTheme.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.checkInHide,
                    color: AppTheme.mutedText,
                    iconSize: 26,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      Haptics.select();
                      briefing.hideCardForToday();
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                briefing.briefingText(),
                style: const TextStyle(fontSize: 17, height: 1.35),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: briefing.readNow,
                icon: const Icon(Icons.volume_up_rounded),
                label: Text(l10n.briefingCardButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
