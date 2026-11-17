import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Health View/health_view.dart';
import '../Privacy View/privacy_views.dart';
import '../Tutorial View/tutorial_view.dart';
import '../Medical Card View/medical_card_view.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../Shared Widgets/phone_number_field.dart';
import '../../viewmodel/Check In ViewModel/check_in_viewmodel.dart';
import '../../viewmodel/Phone Watch ViewModel/phone_watch_viewmodel.dart';
import '../../viewmodel/Morning Briefing ViewModel/morning_briefing_viewmodel.dart';
import '../../viewmodel/Assistant ViewModel/assistant_viewmodel.dart';
import '../../viewmodel/Wake Word ViewModel/wake_word_viewmodel.dart';
import '../../viewmodel/form_validators.dart';
import '../../viewmodel/Caregiver Link ViewModel/caregiver_link_viewmodel.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Cloud Sync ViewModel/cloud_sync_viewmodel.dart';
import '../../viewmodel/Language ViewModel/language_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Authentication Login View/change_password_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Voice Assistance View/voice_settings_section.dart';
import '../../../app_theme.dart';
import '../Shared Widgets/feature_widgets.dart';
import 'profile_photo_button.dart';

/// Profile & Accessibility (Heng Siang Lun's User Profile Management,
/// Figure 4.5.6, UC-05): personal details, language, voice, display,
/// chatbot and scam-warning preferences, favourite commands and the device
/// permission status.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<UserProfileViewModel>().refreshPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final language = context.watch<LanguageViewModel>();
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final profile = context.watch<UserProfileViewModel>();
    final isElderly = user != null && user.isElderly;

    Widget heading(String text, IconData icon) =>
        SectionHeader(text, icon: icon);
    const inset = EdgeInsets.all(16);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
        children: [
          if (user != null) ...[
            // Design: profile card with the name, age and role.
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ProfilePhotoButton(userId: user.userId, name: user.name),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              color: AppTheme.navy,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${l10n.ageLabel} ${user.age} · '
                            '${isElderly ? l10n.roleElderly : l10n.caregiverHomeTitle}',
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            heading(l10n.profileDetailsTitle, Icons.person_rounded),
            _AccountCard(
              key: ValueKey(user.userId),
              name: user.name,
              age: user.age,
              phoneNumber: user.phoneNumber,
              preferredName: profile.preferredName ?? '',
              showPreferredName: isElderly,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                context.read<AuthenticationViewModel>().clearError();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChangePasswordView(),
                  ),
                );
              },
              icon: const Icon(Icons.password),
              label: Text(l10n.changePasswordTitle),
            ),
          ],
          heading(l10n.languageSetting, Icons.translate_rounded),
          GroupCard(
            children: [
              RadioGroup<AppLanguage>(
                groupValue: language.language,
                onChanged: (value) => language.selectLanguage(value!),
                child: Column(
                  children: [
                    RadioListTile(
                      value: AppLanguage.english,
                      title: Text(l10n.languageEnglish),
                    ),
                    RadioListTile(
                      value: AppLanguage.malay,
                      title: Text(l10n.languageMalay),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (user != null) ...[
            const VoiceSettingsSection(),
            heading(l10n.displaySettingsTitle, Icons.text_fields_rounded),
            GroupCard(
              padding: inset,
              children: [
                Text(l10n.textSizeLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<TextSizePreference>(
                  // The navy fill shows the choice; a tick would squeeze the words.
                  showSelectedIcon: false,
                  segments: [
                    for (final size in TextSizePreference.values)
                      ButtonSegment(
                        value: size,
                        label: Text(_textSizeLabel(l10n, size)),
                      ),
                  ],
                  selected: {
                    profile.profile?.textSize ?? TextSizePreference.standard,
                  },
                  onSelectionChanged: (s) => profile.setTextSize(s.single),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.highContrastSwitch),
                  subtitle: Text(l10n.highContrastHint),
                  value: profile.highContrast,
                  onChanged: profile.setHighContrast,
                ),
              ],
            ),
          ],
          if (isElderly) ...[
            heading(l10n.chatbotSettingsTitle, Icons.favorite_rounded),
            GroupCard(
              children: [
                SwitchListTile(
                  title: Text(l10n.chatbotAloudSwitch),
                  value: profile.profile?.chatbotRepliesAloud ?? true,
                  onChanged: profile.setChatbotRepliesAloud,
                ),
                const _AiAssistantSwitch(),
                const WakeWordSwitch(),
              ],
            ),
            heading(l10n.medicalCardTitle, Icons.medical_information_rounded),
            GroupCard(
              children: [
                ListTile(
                  leading: const Icon(Icons.monitor_heart_rounded),
                  title: Text(l10n.healthTitle),
                  subtitle: Text(l10n.healthSettingsHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => openHealthView(Navigator.of(context)),
                ),
                ListTile(
                  leading: const Icon(Icons.medical_information_rounded),
                  title: Text(l10n.medicalCardTitle),
                  subtitle: Text(l10n.medicalSettingsHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => openMedicalCardView(Navigator.of(context)),
                ),
              ],
            ),
            heading(l10n.checkInSettingsTitle, Icons.waving_hand_rounded),
            const GroupCard(children: [_CheckInSettings()]),
            heading(l10n.briefingSettingsTitle, Icons.wb_sunny_rounded),
            const GroupCard(children: [_MorningBriefingSettings()]),
            heading(l10n.phoneWatchTitle, Icons.phonelink_ring_rounded),
            const GroupCard(children: [_PhoneWatchSettings()]),
            heading(l10n.scamSettingsTitle, Icons.gpp_maybe_rounded),
            GroupCard(
              children: [
                SwitchListTile(
                  title: Text(l10n.scamAloudSwitch),
                  value: profile.profile?.scamWarningsAloud ?? true,
                  onChanged: profile.setScamWarningsAloud,
                ),
                SwitchListTile(
                  title: Text(l10n.scamCaregiverSwitch),
                  value: profile.profile?.scamSuggestCaregiver ?? true,
                  onChanged: profile.setScamSuggestCaregiver,
                ),
              ],
            ),
            heading(l10n.commonCommandsTitle, Icons.star_rounded),
            GroupCard(
              padding: inset,
              children: [
                Text(l10n.commonCommandsHint, style: textTheme.bodyMedium),
                for (final command in profile.commonCommands)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mic_rounded),
                    title: Text(command),
                    trailing: IconButton(
                      tooltip: l10n.removeButton,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => profile.removeCommonCommand(command),
                    ),
                  ),
                const SizedBox(height: 8),
                const _AddCommandField(),
              ],
            ),
          ],
          if (user != null) ...[
            heading(l10n.permissionsTitle, Icons.verified_user_rounded),
            GroupCard(
              children: [
                for (final permission in AppPermission.values)
                  _PermissionTile(permission: permission),
              ],
            ),
          ],
          const SizedBox(height: 16),
          GroupCard(
            children: [
              ListTile(
                leading: Icon(
                  context.watch<CloudSyncViewModel>().isEnabled
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  size: 30,
                ),
                title: Text(
                  context.watch<CloudSyncViewModel>().isEnabled
                      ? l10n.cloudSyncOn
                      : l10n.cloudSyncOff,
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          heading(l10n.privacyNoticeTitle, Icons.privacy_tip_rounded),
          GroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.school_rounded),
                title: Text(l10n.tourOpen),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => openTutorial(context),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_rounded),
                title: Text(l10n.privacyNoticeTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => openPrivacyNotice(Navigator.of(context)),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l10n.deleteAccountTitle,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => openDeleteAccount(Navigator.of(context)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(
                color: Theme.of(context).colorScheme.error,
                width: 1.5,
              ),
            ),
            onPressed: () async {
              final auth = context.read<AuthenticationViewModel>();
              Navigator.of(context).popUntil((r) => r.isFirst);
              await auth.logout();
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }

  static String _textSizeLabel(AppLocalizations l10n, TextSizePreference s) =>
      switch (s) {
        TextSizePreference.standard => l10n.textSizeStandard,
        TextSizePreference.large => l10n.textSizeLarge,
        TextSizePreference.extraLarge => l10n.textSizeExtraLarge,
      };
}

/// Name, age and the name the chatbot uses (FR5.1, FR5.3).
class _AccountCard extends StatefulWidget {
  const _AccountCard({
    super.key,
    required this.name,
    required this.age,
    required this.phoneNumber,
    required this.preferredName,
    required this.showPreferredName,
  });

  final String name;
  final String phoneNumber;
  final int age;
  final String preferredName;
  final bool showPreferredName;

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _age = TextEditingController(
    text: widget.age > 0 ? '${widget.age}' : '',
  );
  late final _phone = TextEditingController(text: widget.phoneNumber);
  late final _preferredName = TextEditingController(text: widget.preferredName);

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _preferredName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showAppSnackBar(context, context.l10n.profileInvalid, isError: true);
      return;
    }
    final l10n = context.l10n;
    final auth = context.read<AuthenticationViewModel>();
    final profile = context.read<UserProfileViewModel>();
    final ok = await auth.updateDetails(
      name: _name.text,
      age: int.parse(_age.text.trim()),
      phoneNumber: _phone.text,
    );
    // Caregivers already linked get the new number too.
    if (ok && widget.showPreferredName && mounted) {
      await context.read<CaregiverLinkViewModel>().updateMyPhone(_phone.text);
    }
    if (widget.showPreferredName) {
      await profile.setPreferredName(_preferredName.text);
    }
    if (!mounted) return;
    showAppSnackBar(
      context,
      ok ? l10n.profileSaved : l10n.profileSaveFailed,
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            decoration: InputDecoration(labelText: l10n.nameLabel),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? l10n.errorRequired : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.ageLabel),
            validator: (v) {
              final age = int.tryParse((v ?? '').trim());
              return age == null || age < 1 || age > 120
                  ? l10n.errorInvalidAge
                  : null;
            },
          ),
          const SizedBox(height: 12),
          PhoneNumberField(
            controller: _phone,
            label: l10n.phoneLabel,
            // Older accounts may have none yet; an entered one must be valid.
            validator: (v) => v.trim().isEmpty
                ? null
                : FormValidators.phone(v)?.message(l10n),
          ),
          if (widget.showPreferredName) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _preferredName,
              decoration: InputDecoration(
                labelText: l10n.preferredNameLabel,
                helperText: l10n.preferredNameHint,
                helperMaxLines: 3,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: Text(l10n.saveButton),
          ),
        ],
      ),
    );
  }
}

class _AddCommandField extends StatefulWidget {
  const _AddCommandField();

  @override
  State<_AddCommandField> createState() => _AddCommandFieldState();
}

class _AddCommandFieldState extends State<_AddCommandField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final added = await context.read<UserProfileViewModel>().addCommonCommand(
      _controller.text,
    );
    if (!mounted) return;
    if (added) {
      _controller.clear();
    } else if (_controller.text.trim().isNotEmpty) {
      showAppSnackBar(
        context,
        context.l10n.commonCommandNotAdded,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            decoration: InputDecoration(hintText: l10n.exampleCallDaughter),
            onSubmitted: (_) => _add(),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: l10n.addCommonCommandButton,
          onPressed: _add,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({required this.permission});

  final AppPermission permission;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = context.watch<UserProfileViewModel>();
    final granted = profile.isGranted(permission);
    final (icon, label) = switch (permission) {
      AppPermission.notifications => (
        Icons.notifications,
        l10n.permissionNotifications,
      ),
      AppPermission.location => (Icons.location_on, l10n.permissionLocation),
      AppPermission.microphone => (Icons.mic, l10n.permissionMicrophone),
      AppPermission.camera => (Icons.videocam, l10n.permissionCamera),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(
        granted ? l10n.permissionAllowed : l10n.permissionNotAllowed,
      ),
      trailing: granted
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : TextButton(
              onPressed: () => profile.requestPermission(permission),
              child: Text(l10n.allowButton),
            ),
    );
  }
}

/// "Listen for 'Hi Po'": off until the user turns it on; greyed out when
/// the app has no wake-word model.
class WakeWordSwitch extends StatelessWidget {
  const WakeWordSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wake = context.watch<WakeWordViewModel>();
    return SwitchListTile(
      secondary: const Icon(Icons.record_voice_over_rounded),
      title: Text(l10n.wakeWordSwitch),
      subtitle: Text(
        wake.isAvailable ? l10n.wakeWordDetail : l10n.wakeWordNotSetUp,
      ),
      value: wake.isAvailable && wake.isEnabled,
      onChanged: wake.isAvailable
          ? (value) async {
              final ok = await wake.setEnabled(value);
              if (!ok && context.mounted) {
                showAppSnackBar(
                  context,
                  l10n.wakeWordNeedsMicrophone,
                  isError: true,
                );
              }
            }
          : null,
    );
  }
}

/// Daily check-in: on or off, and the time to check in by.
class _CheckInSettings extends StatelessWidget {
  const _CheckInSettings();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final checkIn = context.watch<CheckInViewModel>();
    return Column(
      children: [
        SwitchListTile(
          title: Text(l10n.checkInSwitch),
          subtitle: Text(l10n.checkInSwitchHint),
          value: checkIn.isEnabled,
          onChanged: checkIn.setEnabled,
        ),
        if (checkIn.isEnabled)
          ListTile(
            title: Text(l10n.checkInTimeLabel),
            trailing: DropdownButton<int>(
              value: checkIn.checkInHour,
              onChanged: (hour) {
                if (hour != null) checkIn.setCheckInHour(hour);
              },
              items: [
                for (final hour in CheckInViewModel.hours)
                  DropdownMenuItem(
                    value: hour,
                    child: Text(
                      '${hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Low battery and no-movement alerts to caregivers.
/// "Smarter assistant (Gemini)": shown only when Gemini is set up.
class _AiAssistantSwitch extends StatelessWidget {
  const _AiAssistantSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final assistant = context.watch<AssistantViewModel>();
    if (!assistant.aiAvailable) return const SizedBox.shrink();
    return SwitchListTile(
      title: Text(l10n.aiAssistantSwitch),
      subtitle: Text(l10n.aiAssistantSwitchHint),
      value: assistant.aiEnabled,
      onChanged: assistant.setAiEnabled,
    );
  }
}

class _MorningBriefingSettings extends StatelessWidget {
  const _MorningBriefingSettings();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final briefing = context.watch<MorningBriefingViewModel>();
    return Column(
      children: [
        SwitchListTile(
          title: Text(l10n.briefingSwitch),
          subtitle: Text(l10n.briefingSwitchHint),
          value: briefing.enabled,
          onChanged: briefing.setEnabled,
        ),
        ListTile(
          leading: const Icon(Icons.volume_up_rounded),
          title: Text(l10n.briefingReadNow),
          onTap: briefing.readNow,
        ),
      ],
    );
  }
}

class _PhoneWatchSettings extends StatelessWidget {
  const _PhoneWatchSettings();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final watch = context.watch<PhoneWatchViewModel>();
    return Column(
      children: [
        SwitchListTile(
          title: Text(l10n.lowBatterySwitch),
          subtitle: Text(l10n.lowBatterySwitchHint),
          value: watch.lowBatteryAlertOn,
          onChanged: watch.setLowBatteryAlert,
        ),
        SwitchListTile(
          title: Text(l10n.noMovementSwitch),
          subtitle: Text(l10n.noMovementSwitchHint),
          value: watch.noMovementAlertOn,
          onChanged: watch.setNoMovementAlert,
        ),
      ],
    );
  }
}
