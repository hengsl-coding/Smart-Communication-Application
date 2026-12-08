import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Check In ViewModel/check_in_viewmodel.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/haptics.dart';

/// The daily check-in on the elderly home screen: a big "I'm OK today"
/// button until they have checked in, then a short "Checked in at 9:12".
/// Hidden when the check-in is switched off in Settings.
class CheckInCard extends StatelessWidget {
  const CheckInCard({super.key});

  @override
  Widget build(BuildContext context) {
    final checkIn = context.watch<CheckInViewModel>();
    // The button turns into the confirmation with a crossfade.
    return SmoothSwitch(
      child: KeyedSubtree(
        key: ValueKey(checkIn.checkedInToday),
        child: _content(context, checkIn),
      ),
    );
  }

  Widget _content(BuildContext context, CheckInViewModel checkIn) {
    final l10n = context.l10n;
    if (checkIn.userId == null ||
        !checkIn.isEnabled ||
        checkIn.cardHiddenToday) {
      return const SizedBox.shrink();
    }
    final last = checkIn.lastCheckIn;
    if (checkIn.checkedInToday && last != null) {
      final time = DateFormat.jm(Localizations.localeOf(context).languageCode)
          .format(last);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.safeSurface,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: AppTheme.safeGreen),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.safeGreen,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.checkInDone(time),
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _HideButton(onPressed: checkIn.hideCardForToday),
              ],
            ),
          ),
        ),
      );
    }
    final hour = '${checkIn.checkInHour.toString().padLeft(2, '0')}:00';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppTheme.safeGreen, width: 2),
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.waving_hand_rounded,
                    color: AppTheme.safeGreen,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.checkInTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          color: AppTheme.navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  _HideButton(onPressed: checkIn.hideCardForToday),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.checkInHint(hour),
                style: const TextStyle(color: AppTheme.navy, fontSize: 17),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.safeGreen,
                  minimumSize: const Size.fromHeight(64),
                  textStyle: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () {
                  Haptics.confirm();
                  checkIn.checkIn();
                },
                icon: const Icon(Icons.thumb_up_alt_rounded, size: 30),
                label: Text(l10n.checkInButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Closes the card until tomorrow.
class _HideButton extends StatelessWidget {
  const _HideButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.checkInHide,
    color: AppTheme.mutedText,
    iconSize: 26,
    style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: () {
      Haptics.select();
      onPressed();
    },
    icon: const Icon(Icons.close_rounded),
  );
}
