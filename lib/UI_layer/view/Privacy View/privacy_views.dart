import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Privacy ViewModel/privacy_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/password_field.dart';
import '../Shared Widgets/more_info.dart';

Future<void> openPrivacyNotice(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const PrivacyNoticeView()),
);

Future<void> openDeleteAccount(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const DeleteAccountView()),
);

/// The privacy notice in plain words: what is kept, who sees it, where,
/// and the user's rights.
class PrivacyNoticeView extends StatelessWidget {
  const PrivacyNoticeView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyNoticeTitle)),
      body: const SafeArea(child: _NoticeBody()),
    );
  }
}

class _NoticeBody extends StatelessWidget {
  const _NoticeBody({this.footer = const []});

  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = [
      (
        Icons.inventory_2_rounded,
        l10n.privacyWhatTitle,
        l10n.privacyWhatShort,
        l10n.privacyWhatBody,
      ),
      (
        Icons.groups_rounded,
        l10n.privacyWhoTitle,
        l10n.privacyWhoShort,
        l10n.privacyWhoBody,
      ),
      (
        Icons.cloud_rounded,
        l10n.privacyWhereTitle,
        l10n.privacyWhereShort,
        l10n.privacyWhereBody,
      ),
      (
        Icons.gavel_rounded,
        l10n.privacyRightsTitle,
        l10n.privacyRightsShort,
        l10n.privacyRightsBody,
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.privacyIntro, style: const TextStyle(fontSize: 18)),
        for (final (icon, title, short, body) in sections)
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: AppTheme.navy),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: AppTheme.navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(short, style: const TextStyle(fontSize: 17)),
                  MoreInfo(details: body),
                ],
              ),
            ),
          ),
        ...footer,
      ],
    );
  }
}

/// Shown once to an account that has not agreed yet.
class PrivacyConsentView extends StatelessWidget {
  const PrivacyConsentView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthenticationViewModel>();
    final userId = auth.currentUser?.userId;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.privacyNoticeTitle),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: _NoticeBody(
          footer: [
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: userId == null
                  ? null
                  : () => context.read<PrivacyViewModel>().accept(userId),
              icon: const Icon(Icons.check_circle_rounded),
              label: Text(l10n.privacyAgreeButton),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: auth.logout,
              child: Text(l10n.privacyDisagreeButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Delete my account and data": what goes, the password, then a last
/// confirmation.
class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({super.key});

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final auth = context.read<AuthenticationViewModel>();
    if (_password.text.isEmpty) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountConfirmTitle),
        content: Text(l10n.deleteAccountConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.sosRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteAccountButton),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final deleted = await auth.deleteAccount(_password.text);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      showAppSnackBar(context, l10n.deleteAccountDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthenticationViewModel>();
    final errorText =
        auth.error?.message(l10n) ??
        (auth.hasUnexpectedError ? l10n.errorGeneric : null);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.deleteAccountIntro, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            Text(
              l10n.deleteAccountKept,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 16),
            ),
            const SizedBox(height: 20),
            PasswordField(controller: _password, label: l10n.passwordLabel),
            if (errorText != null) ...[
              const SizedBox(height: 12),
              Text(
                errorText,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 17,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.sosRed,
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: auth.isLoading ? null : _delete,
              icon: auth.isLoading
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : const Icon(Icons.delete_forever_rounded),
              label: Text(l10n.deleteAccountButton),
            ),
          ],
        ),
      ),
    );
  }
}
