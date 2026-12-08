import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/User Profile ViewModel/profile_photo_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';

/// The signed-in user's photo with a camera badge. Tapping it offers
/// "Choose from photos", "Take a photo" and (with a photo) "Remove photo".
class ProfilePhotoButton extends StatelessWidget {
  const ProfilePhotoButton({
    super.key,
    required this.userId,
    required this.name,
    this.radius = 40,
  });

  final String userId;
  final String name;
  final double radius;

  Future<void> _choose(BuildContext context) => chooseProfilePhoto(context);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saving = context.watch<ProfilePhotoViewModel>().isSaving;
    // Its own TalkBack item, not merged into the profile card.
    return Semantics(
      container: true,
      button: true,
      label: l10n.profilePhotoChange,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: saving ? null : () => _choose(context),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            InitialAvatar(
              name: name,
              userId: userId,
              color: AppTheme.navy,
              radius: radius,
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: radius * 0.75,
                height: radius * 0.75,
                decoration: BoxDecoration(
                  color: AppTheme.tealDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: saving
                    ? const Padding(
                        padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        Icons.photo_camera_rounded,
                        color: Colors.white,
                        size: radius * 0.42,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks where the new profile photo comes from (gallery or camera), or
/// removes the current one, and saves it.
Future<void> chooseProfilePhoto(BuildContext context) async {
  final l10n = context.l10n;
  final photos = context.read<ProfilePhotoViewModel>();
  final hasPhoto = photos.myPhoto != null;
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.profilePhotoTitle,
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.pop(sheet, 'gallery'),
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(l10n.profilePhotoGallery),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.navy),
              onPressed: () => Navigator.pop(sheet, 'camera'),
              icon: const Icon(Icons.photo_camera_rounded),
              label: Text(l10n.profilePhotoCamera),
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.sosRed,
                  side: const BorderSide(color: AppTheme.sosRed, width: 2),
                ),
                onPressed: () => Navigator.pop(sheet, 'remove'),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.profilePhotoRemove),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'remove') {
    await photos.remove();
    return;
  }
  final saved = await photos.pick(fromCamera: choice == 'camera');
  if (!saved && context.mounted) {
    showAppSnackBar(context, l10n.profilePhotoFailed, isError: true);
  }
}
