import 'package:flutter/material.dart';

import '../../../app_theme.dart';

/// Gradient header with the app mark, used on the first screens (language
/// choice, sign-in). The rest of the page scrolls under it in a rounded
/// sheet.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.mic_none_rounded,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final IconData icon;

  /// e.g. a back button.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppTheme.brandGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: EdgeInsets.fromLTRB(24, topInset + 16, 24, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?leading,
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.teal,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                color: Colors.white,
                fontSize: 30,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              style: const TextStyle(color: Colors.white, fontSize: 19),
            ),
          ],
        ],
      ),
    );
  }
}

/// The rounded sheet that overlaps the bottom of a [BrandHeader].
class BrandSheet extends StatelessWidget {
  const BrandSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -24),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge + 8),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: child,
      ),
    );
  }
}
