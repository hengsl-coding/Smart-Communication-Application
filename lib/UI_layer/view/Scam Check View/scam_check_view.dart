import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Scam Check ViewModel/scam_check_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';

/// [message] and [sender] (e.g. from a received message) are filled in
/// and checked straight away.
Future<void> openScamCheckView(
  NavigatorState navigator, {
  String? message,
  String? sender,
}) => navigator.push(
  MaterialPageRoute<void>(
    builder: (_) => ScamCheckView(message: message, sender: sender),
  ),
);

/// Scam checking screen (Heng Siang Lun, UC-04, Figure 4.5.8):
/// - check a chat: one person's recent messages are read together and the
///   chance of a scam, its kind and the messages behind it are shown;
/// - the automatic scam watch checks every new chat message for a chosen
///   time and warns straight away;
/// - or paste or type a message, enter who sent it or who called, or pick a
///   screenshot.
/// Then the risk, the reasons and what to do.
class ScamCheckView extends StatefulWidget {
  const ScamCheckView({super.key, this.message, this.sender});

  final String? message;
  final String? sender;

  @override
  State<ScamCheckView> createState() => _ScamCheckViewState();
}

class _ScamCheckViewState extends State<ScamCheckView> {
  final _message = TextEditingController();
  final _sender = TextEditingController();

  /// Brings a new result into view, so it is not missed below the form.
  final _resultKey = GlobalKey();
  Object? _shownResult;

  void _revealResult(Object? result) {
    if (result == null || identical(result, _shownResult)) return;
    _shownResult = result;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    context.read<ScamCheckViewModel>().reset();
    _message.text = widget.message ?? '';
    _sender.text = widget.sender ?? '';
    if (widget.message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _check();
      });
    }
  }

  @override
  void dispose() {
    _message.dispose();
    _sender.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) _message.text = text;
  }

  void _check() {
    FocusScope.of(context).unfocus();
    context.read<ScamCheckViewModel>().check(
      content: _message.text,
      sender: _sender.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    _revealResult(scam.result);
    final textTheme = Theme.of(context).textTheme;
    final history = scam.history;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scamCheckTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FeatureBanner(
              colors: AppTheme.scam,
              icon: Icons.gpp_maybe_rounded,
              text: l10n.scamCheckIntro,
            ),
            const SizedBox(height: 20),
            _SectionTitle(
              icon: Icons.forum_rounded,
              title: l10n.scamChatSectionTitle,
            ),
            const SizedBox(height: 4),
            Text(l10n.scamChatSectionHint, style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            if (scam.conversations.isEmpty)
              Text(l10n.scamNoChats, style: textTheme.bodyLarge)
            else
              for (final conversation in scam.conversations)
                _ChatTile(
                  conversation: conversation,
                  onTap: scam.isBusy
                      ? null
                      : () => scam.checkConversation(conversation),
                ),
            const SizedBox(height: 12),
            if (scam.isBusy) const LinearProgressIndicator(),
            if (scam.problem case final problem?)
              _ProblemCard(problem)
            else if (scam.result case final record?)
              KeyedSubtree(
                key: _resultKey,
                child: _ResultCard(record: record, analysis: scam.analysis),
              ),
            const SizedBox(height: 20),
            const _WatchCard(),
            const SizedBox(height: 24),
            _SectionTitle(
              icon: Icons.manage_search_rounded,
              title: l10n.scamOtherSectionTitle,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _message,
              minLines: 3,
              maxLines: 8,
              decoration: InputDecoration(
                labelText: l10n.scamMessageLabel,
                hintText: l10n.scamMessageHint,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: l10n.pasteButton,
                  icon: const Icon(Icons.content_paste),
                  onPressed: _paste,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sender,
              decoration: InputDecoration(
                labelText: l10n.scamSenderLabel,
                hintText: l10n.scamSenderHint,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.person_search),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: scam.isBusy ? null : _check,
              icon: const Icon(Icons.shield, size: 28),
              label: Text(l10n.scamCheckButton),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: scam.isBusy
                  ? null
                  : () => scam.checkScreenshot(sender: _sender.text),
              icon: const Icon(Icons.image_search, size: 28),
              label: Text(l10n.scamScreenshotButton),
            ),
            if (scam.blockedSenders.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.scamBlockedTitle, style: textTheme.titleMedium),
              for (final sender in scam.blockedSenders)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.block),
                  title: Text(sender),
                  trailing: TextButton(
                    onPressed: () => scam.unblock(sender),
                    child: Text(l10n.scamUnblockButton),
                  ),
                ),
            ],
            if (history.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.scamHistoryTitle, style: textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final record in history.take(5)) _HistoryTile(record),
            ],
          ],
        ),
      ),
    );
  }
}

String levelLabel(AppLocalizations l10n, ScamRiskLevel level) =>
    switch (level) {
      ScamRiskLevel.high => l10n.scamRiskHigh,
      ScamRiskLevel.medium => l10n.scamRiskMedium,
      ScamRiskLevel.low => l10n.scamRiskLow,
    };

(Color, IconData) levelStyle(ScamRiskLevel level) => switch (level) {
  ScamRiskLevel.high => (AppTheme.sosRed, Icons.gpp_bad),
  ScamRiskLevel.medium => (Colors.deepOrange.shade900, Icons.gpp_maybe),
  ScamRiskLevel.low => (AppTheme.safeGreen, Icons.gpp_good),
};

String indicatorReason(AppLocalizations l10n, ScamIndicator indicator) =>
    switch (indicator) {
      ScamIndicator.sensitiveDetails => l10n.scamReasonSensitive,
      ScamIndicator.moneyRequest => l10n.scamReasonMoney,
      ScamIndicator.personalInfo => l10n.scamReasonPersonal,
      ScamIndicator.urgencyOrThreat => l10n.scamReasonUrgent,
      ScamIndicator.prizeOrReward => l10n.scamReasonPrize,
      ScamIndicator.loanOrInvestment => l10n.scamReasonLoan,
      ScamIndicator.impersonation => l10n.scamReasonImpersonation,
      ScamIndicator.verifyOrClick => l10n.scamReasonVerify,
      ScamIndicator.link => l10n.scamReasonLink,
      ScamIndicator.shortOrOddLink => l10n.scamReasonOddLink,
      ScamIndicator.unknownNumber => l10n.scamReasonUnknownNumber,
      ScamIndicator.unknownSender => l10n.scamReasonUnknownSender,
      ScamIndicator.foreignNumber => l10n.scamReasonForeign,
      ScamIndicator.hiddenNumber => l10n.scamReasonHidden,
      ScamIndicator.blockedSender => l10n.scamReasonBlocked,
      ScamIndicator.trustThenAsk => l10n.scamReasonTrustThenAsk,
      ScamIndicator.repeatedPressure => l10n.scamReasonRepeated,
    };

String scamTypeLabel(AppLocalizations l10n, ScamType type) => switch (type) {
  ScamType.officerImpersonation => l10n.scamTypeOfficer,
  ScamType.bankAccount => l10n.scamTypeBank,
  ScamType.parcel => l10n.scamTypeParcel,
  ScamType.investment => l10n.scamTypeInvestment,
  ScamType.job => l10n.scamTypeJob,
  ScamType.love => l10n.scamTypeLove,
  ScamType.prize => l10n.scamTypePrize,
  ScamType.familyEmergency => l10n.scamTypeFamily,
};

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.record, required this.analysis});

  final ScamDetectionRecord record;
  final ScamAnalysis? analysis;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final (color, icon) = levelStyle(record.riskLevel);
    final contact = scam.suggestedContact;
    final screenshotText = scam.screenshotText;
    final trustedName = analysis?.trustedSenderName;

    final score = analysis?.riskPercent ?? record.riskScore;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color, width: 2),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Risk banner (design: "HIGH RISK" with the confidence bar).
          Semantics(
            liveRegion: true,
            child: Container(
              color: color,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: Colors.white, size: 34),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.scamAnalysisCompleted,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              levelLabel(l10n, record.riskLevel).toUpperCase(),
                              style: const TextStyle(
                                fontFamily: AppTheme.displayFont,
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.scamChance(score),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: score / 100,
                        minHeight: 10,
                        color: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  record.warningText,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (record.scamType case final type?) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.scamLooksLike(scamTypeLabel(l10n, type)),
                    style: TextStyle(
                      color: color,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (record.sourceType == ScamSourceType.chat &&
                    record.flaggedMessages.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l10n.scamFlaggedTitle, style: textTheme.titleMedium),
                  for (final message in record.flaggedMessages)
                    _Quote(
                      text: message,
                      sender: record.senderContact,
                      color: color,
                    ),
                ] else if (record.contentText.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  // Message preview (design: the checked message, quoted).
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      border: Border.all(color: color.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (record.senderContact case final sender?
                            when sender.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  size: 20,
                                  color: AppTheme.mutedText,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    sender,
                                    style: const TextStyle(
                                      color: AppTheme.mutedText,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Text(
                          '"${record.contentText.trim()}"',
                          maxLines: 6,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 17,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (trustedName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.scamTrustedSender(trustedName),
                    style: textTheme.bodyLarge,
                  ),
                ],
                if (record.indicators.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l10n.scamReasonsTitle, style: textTheme.titleMedium),
                  for (final indicator in record.indicators)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded, color: color),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              indicatorReason(l10n, indicator),
                              style: textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (analysis case final a?
                      when a.matchedWords.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.scamMatchedWords(a.matchedWords.join(', ')),
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ],
                if (scam.numbersToCheck.isNotEmpty &&
                    record.riskLevel != ScamRiskLevel.low) ...[
                  const SizedBox(height: 12),
                  Text(l10n.scamSemakMuleTitle, style: textTheme.titleMedium),
                  for (final number in scam.numbersToCheck)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: number));
                          final opened = await scam.openSemakMule();
                          if (!context.mounted) return;
                          showAppSnackBar(
                            context,
                            opened
                                ? l10n.scamSemakMuleCopied
                                : l10n.scamWebFailed,
                            isError: !opened,
                          );
                        },
                        icon: const Icon(Icons.travel_explore_rounded),
                        label: Text(l10n.scamSemakMuleButton(number)),
                      ),
                    ),
                ],
                if (screenshotText != null) ...[
                  const SizedBox(height: 12),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l10n.scamScreenshotTextTitle),
                    children: [SelectableText(screenshotText)],
                  ),
                ],
                if (contact != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.safeGreen,
                      minimumSize: const Size.fromHeight(64),
                    ),
                    onPressed: () async {
                      final opened = await scam.callSuggestedContact();
                      if (!opened && context.mounted) {
                        showAppSnackBar(
                          context,
                          l10n.dialFailed,
                          isError: true,
                        );
                      }
                    },
                    icon: const Icon(Icons.call),
                    label: Text(l10n.scamAskContact(contact.name)),
                  ),
                ],
                if (record.riskLevel != ScamRiskLevel.low)
                  const _SafetyActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The warning page's safety actions (Figure 4.5.8). Each is done only
/// when the user taps it.
class _SafetyActions extends StatelessWidget {
  const _SafetyActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final explained = scam.hasDone(ScamUserAction.explained);

    // Design: each safety action in its own colour.
    Widget action({
      required IconData icon,
      required String label,
      required String doneLabel,
      required bool done,
      required VoidCallback? onPressed,
      Color color = AppTheme.navy,
    }) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: AppTheme.safeSurface,
          disabledForegroundColor: AppTheme.safeGreen,
          minimumSize: const Size.fromHeight(60),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        onPressed: done ? null : onPressed,
        icon: Icon(done ? Icons.check_circle_rounded : icon),
        label: Text(done ? doneLabel : label),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(l10n.scamActionsTitle, style: textTheme.titleMedium),
        action(
          icon: Icons.record_voice_over_rounded,
          label: l10n.scamExplainButton,
          doneLabel: l10n.scamExplainButton,
          done: false,
          onPressed: scam.explain,
          color: AppTheme.navyLight,
        ),
        if (explained)
          for (final tip in scam.explanation())
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tip, style: textTheme.bodyLarge)),
                ],
              ),
            ),
        if (scam.canNotifyCaregivers)
          action(
            icon: Icons.family_restroom,
            label: l10n.scamNotifyCaregiverButton,
            doneLabel: l10n.scamCaregiverNotified,
            done: scam.hasDone(ScamUserAction.caregiverNotified),
            color: AppTheme.tealDark,
            onPressed: () async {
              final sent = await scam.notifyCaregivers();
              if (sent == 0 && context.mounted) {
                showAppSnackBar(context, l10n.messageSendFailed, isError: true);
              }
            },
          ),
        if (scam.canBlockSender || scam.senderBlocked)
          action(
            icon: Icons.block,
            label: l10n.scamBlockButton,
            doneLabel: l10n.scamSenderBlocked,
            done: scam.senderBlocked,
            onPressed: scam.blockSender,
            color: AppTheme.sosRed,
          ),
        action(
          icon: Icons.report,
          label: l10n.scamReportButton,
          doneLabel: l10n.scamReportButton,
          done: false,
          onPressed: () async {
            final opened = await scam.report();
            if (!opened && context.mounted) {
              showAppSnackBar(context, l10n.dialFailed, isError: true);
            }
          },
        ),
        if (scam.hasDone(ScamUserAction.reported))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l10n.scamReportInfo, style: textTheme.bodyLarge),
          ),
      ],
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard(this.problem);

  final ScamCheckProblem problem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: scheme.error, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(switch (problem) {
                  ScamCheckProblem.screenshotUnreadable =>
                    l10n.scamScreenshotUnreadable,
                  ScamCheckProblem.unavailable => l10n.scamUnavailable,
                  ScamCheckProblem.insufficient => l10n.scamInsufficient,
                }, style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile(this.record, {this.onTap});

  final ScamDetectionRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (color, icon) = levelStyle(record.riskLevel);
    final summary = record.contentText.isNotEmpty
        ? record.contentText
        : record.senderContact ?? '';
    final when = DateFormat.MMMd(Localizations.localeOf(context).languageCode)
        .add_jm()
        .format(record.createdAt);
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color, size: 32),
        title: Text(
          record.senderContact == null
              ? levelLabel(l10n, record.riskLevel)
              : '${levelLabel(l10n, record.riskLevel)} · ${record.senderContact}',
        ),
        subtitle: Text(
          '$when · ${summary.replaceAll('\n', ' ')}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Row(
      children: [
        Icon(icon, color: AppTheme.navy, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppTheme.displayFont,
              color: AppTheme.navy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

/// One chat to check: the person and their last message.
class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.conversation, required this.onTap});

  final Conversation conversation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = conversation.lastIncoming;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        minTileHeight: 72,
        onTap: onTap,
        leading: InitialAvatar(
          name: conversation.otherName,
          color: AppTheme.tealDark,
          userId: conversation.otherUserId,
        ),
        title: Text(
          conversation.otherName,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          last == null ? l10n.scamNoMessagesYet : last.preview(l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.shield_outlined, size: 30),
      ),
    );
  }
}

/// A checked message, quoted.
class _Quote extends StatelessWidget {
  const _Quote({required this.text, required this.color, this.sender});

  final String text;
  final String? sender;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(AppTheme.radius),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sender case final name? when name.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              name,
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        Text(
          '"$text"',
          maxLines: 6,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.navy,
            fontSize: 17,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
  );
}

/// The automatic scam watch: on for a chosen time, and its warnings.
class _WatchCard extends StatelessWidget {
  const _WatchCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final until = scam.watchUntil;
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final sameDay =
        until != null &&
        until.year == now.year &&
        until.month == now.month &&
        until.day == now.day;
    final untilText = until == null
        ? ''
        : (sameDay ? DateFormat.jm(locale) : DateFormat.MMMd(locale).add_jm())
              .format(until);

    Widget duration(String label, Duration? length) => OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size(120, 52)),
      onPressed: () => scam.startWatch(length),
      child: Text(label),
    );

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: scam.isWatching
              ? AppTheme.safeGreen
              : Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionTitle(
              icon: scam.isWatching
                  ? Icons.verified_user_rounded
                  : Icons.shield_moon_outlined,
              title: l10n.scamWatchTitle,
            ),
            const SizedBox(height: 4),
            Text(l10n.scamWatchHint, style: textTheme.bodyLarge),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                scam.watchingAlways
                    ? l10n.scamWatchOnAlways
                    : until != null
                    ? l10n.scamWatchOnUntil(untilText)
                    : l10n.scamWatchOff,
                style: TextStyle(
                  color: scam.isWatching ? AppTheme.safeGreen : AppTheme.navy,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (scam.isWatching)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: scam.stopWatch,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(l10n.scamWatchStop),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  duration(l10n.scamWatchHour, const Duration(hours: 1)),
                  duration(l10n.scamWatchDay, const Duration(days: 1)),
                  duration(l10n.scamWatchWeek, const Duration(days: 7)),
                  duration(l10n.scamWatchAlways, null),
                ],
              ),
            if (scam.watchAlerts.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l10n.scamWatchAlertsTitle, style: textTheme.titleMedium),
              for (final record in scam.watchAlerts.take(5))
                _HistoryTile(record, onTap: () => scam.openAlert(record)),
            ],
          ],
        ),
      ),
    );
  }
}
