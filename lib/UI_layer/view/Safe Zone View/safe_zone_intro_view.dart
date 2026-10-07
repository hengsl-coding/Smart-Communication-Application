import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/feature_widgets.dart';

import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import 'safe_zone_form_view.dart';

/// Optional Safe-Zone step of the initial safety setup (Chapter 3 §3.1.2):
/// set it up now or "Skip for now".
class SafeZoneIntroView extends StatelessWidget {
  const SafeZoneIntroView({super.key, required this.elderlyUserId});

  final String elderlyUserId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.safetySetupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const HeroIcon(Icons.share_location_rounded),
            const SizedBox(height: 24),
            Text(
              l10n.safeZoneIntroTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.safeZoneIntroBody,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () =>
                  openSafeZoneForm(context, elderlyUserId: elderlyUserId),
              icon: const Icon(Icons.add_location_alt),
              label: Text(l10n.setUpSafeZoneButton),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  context.read<SafeZoneViewModel>().markSetupOffered(),
              child: Text(l10n.skipForNowButton),
            ),
          ],
        ),
      ),
    );
  }
}
