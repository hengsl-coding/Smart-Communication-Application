import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app_theme.dart';
import '../../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';

/// Large navigation tile for the elderly home screen: a coloured icon
/// badge, a bold label and an optional status line, on the feature's light
/// accent colour. In high-contrast mode tiles use the strong primary
/// colours instead. A [badge] (e.g. unread messages) shows on the icon.
class FeatureTile extends StatelessWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.label,
    required this.colors,
    this.onTap,
    this.subtitle,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final FeatureColors colors;
  final VoidCallback? onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highContrast = context.watch<UserProfileViewModel>().highContrast;
    final background = highContrast ? scheme.primary : colors.container;
    final foreground = highContrast ? scheme.onPrimary : colors.onContainer;
    final badgeColor = highContrast ? scheme.onPrimary : colors.accent;
    final badgeIcon = highContrast ? scheme.primary : Colors.white;
    final count = badge ?? 0;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        onTap: onTap,
        child: ConstrainedBox(
          // Grows with the text instead of clipping at large font sizes.
          constraints: const BoxConstraints(minHeight: 150),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Badge(
                  isLabelVisible: count > 0,
                  largeSize: 26,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  label: Text('$count'),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Icon(icon, size: 32, color: badgeIcon),
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two tiles per row; each row is as tall as its tallest tile.
class FeatureTileGrid extends StatelessWidget {
  const FeatureTileGrid({super.key, required this.tiles});

  final List<FeatureTile> tiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[i]),
                  const SizedBox(width: 14),
                  Expanded(
                    child: i + 1 < tiles.length
                        ? tiles[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
