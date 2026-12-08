import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/profile_photo_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Authentication Login View/change_password_view.dart';
import '../Medical Card View/medical_card_view.dart';
import '../Privacy View/privacy_views.dart';
import 'health_details_view.dart';
import 'profile_photo_button.dart';
import 'settings_view.dart';

/// The Profile tab, laid out like familiar chat apps (Telegram): the
/// photo and name on top, three buttons (Set photo, Edit info, Settings),
/// then the account details. Language, voice, display and every other
/// preference are behind the Settings button.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final profile = context.watch<UserProfileViewModel>();
    if (user == null) return const Scaffold(body: SizedBox.shrink());
    final isElderly = user.isElderly;
    final saving = context.watch<ProfilePhotoViewModel>().isSaving;
    final preferred = profile.preferredName ?? '';

    void open(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        // Room below for the AI Assistant button.
        padding: const EdgeInsets.only(bottom: 150),
        children: [
          // Navy header: photo, name, role.
          Container(
            color: AppTheme.navy,
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: Column(
              children: [
                ProfilePhotoButton(
                  userId: user.userId,
                  name: user.name,
                  radius: 56,
                ),
                const SizedBox(height: 14),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isElderly ? l10n.roleElderly : l10n.roleCaregiver,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.headerMuted,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  spacing: 10,
                  children: [
                    _HeaderButton(
                      icon: Icons.add_a_photo_rounded,
                      label: l10n.profileSetPhoto,
                      onTap: saving ? null : () => chooseProfilePhoto(context),
                    ),
                    _HeaderButton(
                      icon: Icons.edit_rounded,
                      label: l10n.profileEditInfo,
                      onTap: () => open(const EditProfileView()),
                    ),
                    _HeaderButton(
                      icon: Icons.settings_rounded,
                      label: l10n.settingsTitle,
                      onTap: () => open(const SettingsView()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _DetailTile(
                        icon: Icons.phone_rounded,
                        value: user.phoneNumber.isEmpty
                            ? l10n.profileNoPhone
                            : PhoneNumber.display(user.phoneNumber),
                        label: l10n.profileMobile,
                        missing: user.phoneNumber.isEmpty,
                        onTap: user.phoneNumber.isEmpty
                            ? () => open(const EditProfileView())
                            : null,
                      ),
                      _DetailTile(
                        icon: Icons.email_rounded,
                        value: user.email,
                        label: l10n.emailLabel,
                      ),
                      if (isElderly && preferred.isNotEmpty)
                        _DetailTile(
                          icon: Icons.record_voice_over_rounded,
                          value: preferred,
                          label: l10n.profileCalledBy,
                        ),
                      if (user.age > 0)
                        _DetailTile(
                          icon: Icons.cake_rounded,
                          value: '${user.age}',
                          label: l10n.ageLabel,
                        ),
                    ],
                  ),
                ),
                if (isElderly) ...[
                  const SizedBox(height: 14),
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      minVerticalPadding: 14,
                      leading: const Icon(
                        Icons.medical_information_rounded,
                        color: AppTheme.sosRed,
                        size: 30,
                      ),
                      title: Text(
                        l10n.medicalCardTitle,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(l10n.medicalSettingsHint),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openMedicalCardView(Navigator.of(context)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Height and sex, for the Health tab's suggested goals.
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      minVerticalPadding: 14,
                      leading: const Icon(
                        Icons.accessibility_new_rounded,
                        color: AppTheme.tealDark,
                        size: 30,
                      ),
                      title: Text(
                        l10n.healthDetailsTitle,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(switch (profile.profile) {
                        UserProfile(heightCm: final h?, :final sex) => [
                          '$h cm',
                          if (sex == Sex.male) l10n.healthAboutMale,
                          if (sex == Sex.female) l10n.healthAboutFemale,
                        ].join(', '),
                        _ => l10n.healthDetailsHint,
                      }),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openHealthDetailsView(Navigator.of(context)),
                    ),
                  ),
                ],
                // At the bottom, as in chat apps: log out, then delete the
                // account (red, behind its own confirmation page).
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.sosRed,
                    side: const BorderSide(color: AppTheme.sosRed, width: 1.5),
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: () async {
                    final auth = context.read<AuthenticationViewModel>();
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    await auth.logout();
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(l10n.signOut),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.sosRed,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => openDeleteAccount(Navigator.of(context)),
                  icon: const Icon(Icons.delete_forever_rounded),
                  label: Text(l10n.deleteAccountTitle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded button in the header: icon over a short label.
class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: AppTheme.navyLight,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.value,
    required this.label,
    this.missing = false,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool missing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minVerticalPadding: 12,
    leading: Icon(icon, color: AppTheme.navy),
    title: Text(
      value,
      style: TextStyle(
        color: missing ? AppTheme.orangeDark : AppTheme.navy,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    subtitle: Text(
      label,
      style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
    ),
  );
}

/// "Edit info": name, age, phone number, what the assistant calls you, and
/// changing the password.
class EditProfileView extends StatelessWidget {
  const EditProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final profile = context.watch<UserProfileViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileEditInfo)),
      body: user == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AccountDetailsForm(
                      key: ValueKey(user.userId),
                      name: user.name,
                      age: user.age,
                      phoneNumber: user.phoneNumber,
                      preferredName: profile.preferredName ?? '',
                      showPreferredName: user.isElderly,
                      onSaved: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: () {
                    context.read<AuthenticationViewModel>().clearError();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChangePasswordView(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.password_rounded),
                  label: Text(l10n.changePasswordTitle),
                ),
              ],
            ),
    );
  }
}
