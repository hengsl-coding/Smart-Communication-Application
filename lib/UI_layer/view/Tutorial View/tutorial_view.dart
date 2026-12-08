import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

typedef _TourPage = ({IconData icon, Color colour, String title, String body});

/// A five-step tour of PulseChat in large text, each page readable
/// aloud. [onDone] runs when it is finished or skipped.
class TutorialView extends StatefulWidget {
  const TutorialView({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<TutorialView> createState() => _TutorialViewState();
}

/// Opens the tour again (from Settings).
Future<void> openTutorial(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (routeContext) =>
        TutorialView(onDone: () => Navigator.of(routeContext).pop()),
  ),
);

class _TutorialViewState extends State<TutorialView> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_TourPage> _pages(BuildContext context) {
    final l10n = context.l10n;
    return [
      (
        icon: Icons.favorite_rounded,
        colour: AppTheme.teal,
        title: l10n.tourWelcomeTitle,
        body: l10n.tourWelcomeBody,
      ),
      (
        icon: Icons.sos_rounded,
        colour: AppTheme.sosRed,
        title: l10n.tourSosTitle,
        body: l10n.tourSosBody,
      ),
      (
        icon: Icons.medication_rounded,
        colour: AppTheme.orange,
        title: l10n.tourRemindersTitle,
        body: l10n.tourRemindersBody,
      ),
      (
        icon: Icons.mic_rounded,
        colour: AppTheme.navy,
        title: l10n.tourVoiceTitle,
        body: l10n.tourVoiceBody,
      ),
      (
        icon: Icons.shield_rounded,
        colour: AppTheme.safeGreen,
        title: l10n.tourSafetyTitle,
        body: l10n.tourSafetyBody,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = _pages(context);
    final last = _page == pages.length - 1;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.tourStep(_page + 1, pages.length)),
        actions: [
          if (!last)
            TextButton(onPressed: widget.onDone, child: Text(l10n.tourSkip)),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final page in pages)
                    ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 16),
                        Center(
                          child: CircleAvatar(
                            radius: 56,
                            backgroundColor: page.colour,
                            child: Icon(
                              page.icon,
                              size: 60,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: AppTheme.navy,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          page.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: () => context
                                .read<VoiceAssistanceViewModel>()
                                .speak('${page.title}. ${page.body}'),
                            icon: const Icon(Icons.volume_up_rounded),
                            label: Text(l10n.tourReadAloud),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Row(
                children: [
                  if (_page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _controller.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        child: Text(l10n.tourBack),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: last
                          ? widget.onDone
                          : () => _controller.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                      child: Text(last ? l10n.tourDone : l10n.tourNext),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
