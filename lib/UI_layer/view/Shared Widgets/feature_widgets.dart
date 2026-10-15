import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../viewmodel/User Profile ViewModel/profile_photo_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';

/// Building blocks shared by the inner screens so they match the home
/// screen: each screen uses its feature's [FeatureColors].

/// Rounded square with a white icon on the feature's accent colour.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 52,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.56),
    );
  }
}

/// Coloured introduction at the top of a screen: icon badge, optional
/// title and explanation. High-contrast mode uses the plain surface.
class FeatureBanner extends StatelessWidget {
  const FeatureBanner({
    super.key,
    required this.colors,
    required this.icon,
    required this.text,
    this.title,
    this.trailing,
  });

  final FeatureColors colors;
  final IconData icon;
  final String? title;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highContrast = context.watch<UserProfileViewModel>().highContrast;
    final foreground = highContrast ? scheme.onSurface : colors.onContainer;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highContrast ? scheme.surface : colors.container,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: highContrast
            ? Border.all(color: scheme.onSurface, width: 2)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: colors.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      fontFamily: AppTheme.displayFont,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.3,
                    color: foreground,
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bold section title used between groups of cards.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: scheme.primary, size: 26),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontSize: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A card that groups related settings or details, with padding.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: padding ?? const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// A person's profile photo, or the first letter of [name] on [color]
/// when there is none (or [userId] is not known).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    required this.color,
    this.radius = 26,
    this.userId,
  });

  final String name;
  final Color color;
  final double radius;

  /// Whose photo to show, when known.
  final String? userId;

  Uint8List? _photo(BuildContext context) {
    final id = userId;
    if (id == null || id.isEmpty) return null;
    try {
      return context.select<ProfilePhotoViewModel, Uint8List?>(
        (photos) => photos.photoOf(id),
      );
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo(context);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundImage: photo == null ? null : MemoryImage(photo),
        child: Text(
          name.trim().isEmpty
              ? '?'
              : name.trim().characters.first.toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            fontSize: radius * 0.85,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// A titled group of form fields: [SectionHeader] above a padded card.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.title,
    required this.children,
    this.icon,
  });

  final String title;
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title, icon: icon),
        GroupCard(padding: const EdgeInsets.all(16), children: children),
      ],
    );
  }
}

/// Save and Cancel at the end of a form.
class FormActions extends StatelessWidget {
  const FormActions({
    super.key,
    required this.saveLabel,
    required this.cancelLabel,
    required this.onSave,
    required this.onCancel,
    this.isSaving = false,
  });

  final String saveLabel;
  final String cancelLabel;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
            ),
            onPressed: isSaving ? null : onSave,
            icon: isSaving
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : const Icon(Icons.check_rounded, size: 28),
            label: Text(saveLabel),
          ),
          const SizedBox(height: 12),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: onCancel,
            child: Text(cancelLabel),
          ),
        ],
      ),
    );
  }
}

/// Large icon in a tinted circle, for the top of setup and intro screens.
class HeroIcon extends StatelessWidget {
  const HeroIcon(this.icon, {super.key, this.color = AppTheme.tealDark});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ExcludeSemantics(
        child: Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 64, color: color),
        ),
      ),
    );
  }
}
