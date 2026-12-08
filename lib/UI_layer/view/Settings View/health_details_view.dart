import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Health Suggestion ViewModel/health_suggestion_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/haptics.dart';
import 'profile_view.dart';

/// Opens "My health details" (from the Profile or the Health tab's tips).
Future<void> openHealthDetailsView(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const HealthDetailsView()),
);

/// "My health details" on the Profile: height and sex, which with the age
/// (from "Edit info") fit the Health tab's tips and suggested goals. The
/// rest is taken from what the app already has: weight from the latest
/// weight reading, how much they move from their steps, and conditions
/// and allergies from the medical card.
class HealthDetailsView extends StatefulWidget {
  const HealthDetailsView({super.key});

  @override
  State<HealthDetailsView> createState() => _HealthDetailsViewState();
}

class _HealthDetailsViewState extends State<HealthDetailsView> {
  late final UserProfile? _start = context.read<UserProfileViewModel>().profile;
  late final _height = TextEditingController(
    text: _start?.heightCm?.toString() ?? '',
  );
  late Sex? _sex = _start?.sex;
  String? _heightError;
  bool _saving = false;

  @override
  void dispose() {
    _height.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final text = _height.text.trim();
    final height = int.tryParse(text);
    setState(() {
      _heightError =
          text.isNotEmpty && (height == null || height < 100 || height > 220)
          ? l10n.healthAboutBadHeight
          : null;
    });
    if (_heightError != null) return;
    setState(() => _saving = true);
    await context.read<UserProfileViewModel>().setHealthDetails(
      heightCm: height,
      sex: _sex,
    );
    if (!mounted) return;
    // New tips and goals that fit.
    final tips = context.read<HealthSuggestionViewModel?>();
    Haptics.confirm();
    showAppSnackBar(context, l10n.healthDetailsSaved);
    Navigator.of(context).pop();
    await tips?.profileChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final age = context.watch<AuthenticationViewModel>().currentUser?.age ?? 0;
    const label = TextStyle(
      color: AppTheme.navy,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthDetailsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text(
            l10n.healthDetailsIntro,
            style: const TextStyle(fontSize: 16, height: 1.35),
          ),
          const SizedBox(height: 20),
          // The age is in "Edit info", with the name and phone number.
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.cake_rounded, color: AppTheme.navy),
              title: Text(
                age > 0 ? '$age' : l10n.healthDetailsNoAge,
                style: TextStyle(
                  color: age > 0 ? AppTheme.navy : AppTheme.orangeDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(l10n.ageLabel),
              trailing: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EditProfileView(),
                  ),
                ),
                child: Text(l10n.healthAboutEdit),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _height,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: InputDecoration(
              labelText: l10n.healthAboutHeight,
              hintText: '160',
              errorText: _heightError,
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.healthAboutSex, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final (value, text) in [
                (Sex.male, l10n.healthAboutMale),
                (Sex.female, l10n.healthAboutFemale),
              ])
                ChoiceChip(
                  label: Text(text, style: const TextStyle(fontSize: 17)),
                  selected: _sex == value,
                  onSelected: (on) => setState(() => _sex = on ? value : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          // What else is used, without asking.
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.teal.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppTheme.teal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.healthDetailsAuto,
                    style: const TextStyle(fontSize: 15, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.healthAboutPrivacy,
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _saving ? null : _save,
            child: Text(l10n.healthAboutSave),
          ),
        ],
      ),
    );
  }
}
