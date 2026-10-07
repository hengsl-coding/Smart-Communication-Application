import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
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

/// Scam checking screen (Heng Siang Lun, UC-04, Figure 4.5.8): paste or
/// type a message, enter who sent it or who called, or pick a screenshot;
/// then the risk level, the reasons and what to do.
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
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
            if (scam.isBusy) const LinearProgressIndicator(),
            if (scam.problem case final problem?)
              _ProblemCard(problem)
            else if (scam.result case final record?)
              KeyedSubtree(
                key: _resultKey,
                child: _ResultCard(record: record, analysis: scam.analysis),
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
                    l10n.scamRiskScore(score),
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
                if (record.contentText.trim().isNotEmpty) ...[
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
  const _HistoryTile(this.record);

  final ScamDetectionRecord record;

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
        leading: Icon(icon, color: color, size: 32),
        title: Text(levelLabel(l10n, record.riskLevel)),
        subtitle: Text(
          '$when · ${summary.replaceAll('\n', ' ')}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
