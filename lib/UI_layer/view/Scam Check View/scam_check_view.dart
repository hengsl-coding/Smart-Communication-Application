import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../../viewmodel/Scam Check ViewModel/scam_check_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/motion.dart';
import '../Shared Widgets/more_info.dart';

/// [message] and [sender] (e.g. from a received message) are filled in
/// and checked straight away; or the whole chat with one person
/// ([conversation], from the chat's "Check this chat for scams").
Future<void> openScamCheckView(
  NavigatorState navigator, {
  String? message,
  String? sender,
  Conversation? conversation,
}) => navigator.push(
  MaterialPageRoute<void>(
    builder: (_) => ScamCheckView(
      message: message,
      sender: sender,
      conversation: conversation,
    ),
  ),
);

/// Scam checking screen (Heng Siang Lun, UC-04, Figure 4.5.8), from top
/// to bottom:
/// - how protected the user is (the scam watch and call warnings);
/// - the latest result, right at the top so it is never missed: the
///   chance of a scam on a ring, why, the messages behind it, and what to
///   do now as big buttons;
/// - check a chat: one person's recent messages are read together;
/// - the automatic scam watch, which checks every new chat message for a
///   chosen time and warns straight away;
/// - scam call warnings, recent checks and blocked senders.
/// A single received message opened from a chat ("Check for scam") or the
/// AI Assistant is checked straight away.
class ScamCheckView extends StatefulWidget {
  const ScamCheckView({
    super.key,
    this.message,
    this.sender,
    this.conversation,
  });

  final String? message;
  final String? sender;

  /// A chat to check straight away (its result opens under it).
  final Conversation? conversation;

  @override
  State<ScamCheckView> createState() => _ScamCheckViewState();
}

class _ScamCheckViewState extends State<ScamCheckView> {
  /// The result is the first thing on the page: a new one scrolls back
  /// to the top, so it is never missed (also when it is not built yet,
  /// far below at large text sizes).
  final _scroll = ScrollController();
  Object? _shownResult;

  /// The chat being checked, for its spinner.
  String? _checkingChat;

  /// The chat whose result is shown, right under it; `null`: a single
  /// message's result, shown at the top.
  String? _resultFor;
  final _resultKey = GlobalKey();

  // Finding one person among many.
  String _query = '';
  bool _showAll = false;
  _ChatRole _role = _ChatRole.all;

  /// How many chats show before "Show all".
  static const int _firstChats = 3;

  void _revealResult(Object? result) {
    if (result == null || identical(result, _shownResult)) return;
    _shownResult = result;
    // A chat's result opens under it, where the user is looking.
    if (_resultFor != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset == 0) return;
      _scroll.animateTo(
        0,
        duration: Motion.of(context, Motion.medium),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _checkChat(
    ScamCheckViewModel scam,
    Conversation conversation,
  ) async {
    setState(() {
      _checkingChat = conversation.otherUserId;
      _resultFor = conversation.otherUserId;
    });
    await scam.checkConversation(conversation);
    if (!mounted) return;
    setState(() => _checkingChat = null);
    // The chat at the top of the screen, its result starting below it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          duration: Motion.of(context, Motion.medium),
          curve: Curves.easeOut,
        );
      }
    });
  }

  static bool _isElderly(Conversation c) =>
      c.otherUserId.isNotEmpty && c.otherUserId == c.link.elderlyUserId;

  /// Whoever messaged most recently first (the likeliest to check); chats
  /// without messages last; then the search and the filter.
  List<Conversation> _sortedChats(List<Conversation> all) {
    final query = _query.trim().toLowerCase();
    final list = [
      for (final c in all)
        if ((_role == _ChatRole.all ||
                (_role == _ChatRole.elderly) == _isElderly(c)) &&
            (query.isEmpty || c.otherName.toLowerCase().contains(query)))
          c,
    ];
    list.sort((a, b) {
      final ta = a.lastIncoming?.sentAt;
      final tb = b.lastIncoming?.sentAt;
      if (ta == null && tb == null) return a.otherName.compareTo(b.otherName);
      if (ta == null) return 1;
      if (tb == null) return -1;
      return tb.compareTo(ta);
    });
    return list;
  }

  /// The checked chat's result (or problem), under its chat.
  Widget? _chatResult(ScamCheckViewModel scam, Conversation conversation) {
    if (_resultFor != conversation.otherUserId ||
        _checkingChat == conversation.otherUserId) {
      return null;
    }
    final problem = scam.problem;
    final record = scam.result;
    if (problem == null && record == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: problem != null
          ? _ProblemCard(problem)
          : Appear(
              key: ValueKey(record),
              child: _ResultCard(
                record: record!,
                analysis: scam.analysis,
                onClose: () => setState(() {
                  scam.reset();
                  _resultFor = null;
                }),
              ),
            ),
    );
  }

  @override
  void initState() {
    super.initState();
    context.read<ScamCheckViewModel>()
      ..reset()
      ..refreshCallWarnings();
    // Opened from a received message ("Check for scam") or the AI
    // Assistant: that message is checked straight away.
    // Opened from a chat: that whole chat is checked straight away, with
    // the latest messages (when it has any received).
    final chat = widget.conversation;
    if (chat != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final scam = context.read<ScamCheckViewModel>();
        final current =
            scam.conversations
                .where((c) => c.link.linkId == chat.link.linkId)
                .firstOrNull ??
            chat;
        if (current.lastIncoming != null) {
          _checkChat(scam, current);
        } else {
          // Nothing received yet: the chat stays in view, Check greyed.
          setState(() => _resultFor = current.otherUserId);
        }
      });
    }
    final message = widget.message;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<ScamCheckViewModel>().check(
            content: message,
            sender: widget.sender,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    _revealResult(scam.result);
    final history = scam.history;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scamCheckTitle)),
      body: SafeArea(
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // The result first, so it is seen without scrolling.
            if (scam.isBusy && _checkingChat == null) ...[
              const LinearProgressIndicator(minHeight: 6),
              const SizedBox(height: 16),
            ],
            if (_resultFor != null)
              const SizedBox.shrink()
            else if (scam.problem case final problem?) ...[
              _ProblemCard(problem),
              const SizedBox(height: 16),
            ] else if (scam.result case final record?) ...[
              Appear(
                key: ValueKey(record),
                child: _ResultCard(
                  record: record,
                  analysis: scam.analysis,
                  onClose: () => setState(scam.reset),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const _ShieldHeader(),
            const SizedBox(height: 24),
            _SectionTitle(
              icon: Icons.forum_rounded,
              title: l10n.scamChatSectionTitle,
            ),
            const SizedBox(height: 4),
            MoreInfo(
              summary: l10n.scamChatSectionShort,
              details: l10n.scamChatSectionHint,
              textColour: AppTheme.navy,
            ),
            if (scam.aiAvailable) ...[
              const SizedBox(height: 6),
              _Note(icon: Icons.auto_awesome_rounded, text: l10n.scamAiNotice),
            ],
            const SizedBox(height: 4),
            if (scam.conversations.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.scamNoChats,
                  style: const TextStyle(fontSize: 17),
                ),
              )
            else ...[
              // Many people: a search, and caregivers / elderly when both.
              if (scam.conversations.length > _firstChats) ...[
                const SizedBox(height: 8),
                TextField(
                  onChanged: (text) => setState(() => _query = text),
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(
                    hintText: l10n.scamSearchChats,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                if (scam.conversations.any(_isElderly) &&
                    scam.conversations.any((c) => !_isElderly(c))) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (role, label, icon) in [
                        (
                          _ChatRole.all,
                          l10n.contactsFilterAll,
                          Icons.groups_rounded,
                        ),
                        (
                          _ChatRole.caregivers,
                          l10n.contactsFilterCaregivers,
                          Icons.health_and_safety_rounded,
                        ),
                        (
                          _ChatRole.elderly,
                          l10n.contactsFilterElderly,
                          Icons.elderly_rounded,
                        ),
                      ])
                        ChoiceChip(
                          avatar: Icon(icon, size: 18),
                          label: Text(label),
                          selected: _role == role,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _role = role),
                        ),
                    ],
                  ),
                ],
              ],
              ...() {
                final chats = _sortedChats(scam.conversations);
                final searching = _query.trim().isNotEmpty;
                var shown = _showAll || searching
                    ? chats
                    : chats.take(_firstChats).toList();
                // The checked chat stays in view with its result.
                final checked = chats
                    .where((c) => c.otherUserId == _resultFor)
                    .firstOrNull;
                if (checked != null && !shown.contains(checked)) {
                  shown = [...shown, checked];
                }
                return [
                  if (chats.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        l10n.scamNoChatMatch,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  for (final conversation in shown) ...[
                    _ChatTile(
                      key: conversation.otherUserId == _resultFor
                          ? _resultKey
                          : null,
                      conversation: conversation,
                      lastCheck: history
                          .where(
                            (r) => r.senderContact == conversation.otherName,
                          )
                          .firstOrNull,
                      checking: _checkingChat == conversation.otherUserId,
                      onCheck: scam.isBusy
                          ? null
                          : () => _checkChat(scam, conversation),
                    ),
                    ?_chatResult(scam, conversation),
                  ],
                  if (!searching && chats.length > _firstChats)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _showAll = !_showAll),
                        icon: Icon(
                          _showAll
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                        label: Text(
                          _showAll
                              ? l10n.scamShowFewerChats
                              : l10n.scamShowAllChats(chats.length),
                        ),
                      ),
                    ),
                ];
              }(),
            ],
            const SizedBox(height: 24),
            const _WatchCard(),
            if (scam.callWarningsSupported) ...[
              const SizedBox(height: 16),
              const _CallWarningsCard(),
            ],
            if (history.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionTitle(
                icon: Icons.history_rounded,
                title: l10n.scamHistoryTitle,
              ),
              const SizedBox(height: 4),
              for (final record in history.take(5)) _HistoryTile(record),
            ],
            if (scam.blockedSenders.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionTitle(icon: Icons.block, title: l10n.scamBlockedTitle),
              const SizedBox(height: 4),
              for (final sender in scam.blockedSenders)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: ListTile(
                    leading: const Icon(Icons.block, color: AppTheme.sosRed),
                    title: Text(sender),
                    trailing: TextButton(
                      onPressed: () => scam.unblock(sender),
                      child: Text(l10n.scamUnblockButton),
                    ),
                  ),
                ),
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

/// An icon for each warning sign, so the list reads at a glance.
IconData _indicatorIcon(ScamIndicator indicator) => switch (indicator) {
  ScamIndicator.sensitiveDetails => Icons.password_rounded,
  ScamIndicator.moneyRequest => Icons.payments_rounded,
  ScamIndicator.personalInfo => Icons.badge_rounded,
  ScamIndicator.urgencyOrThreat => Icons.alarm_rounded,
  ScamIndicator.prizeOrReward => Icons.card_giftcard_rounded,
  ScamIndicator.loanOrInvestment => Icons.trending_up_rounded,
  ScamIndicator.impersonation => Icons.account_balance_rounded,
  ScamIndicator.verifyOrClick => Icons.touch_app_rounded,
  ScamIndicator.link || ScamIndicator.shortOrOddLink => Icons.link_rounded,
  ScamIndicator.unknownNumber ||
  ScamIndicator.foreignNumber ||
  ScamIndicator.hiddenNumber => Icons.phone_rounded,
  ScamIndicator.unknownSender => Icons.person_off_rounded,
  ScamIndicator.blockedSender => Icons.block_rounded,
  ScamIndicator.trustThenAsk => Icons.heart_broken_rounded,
  ScamIndicator.repeatedPressure => Icons.repeat_rounded,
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

/// How protected the user is: a shield, and the scam watch and call
/// warnings each On or Off.
class _ShieldHeader extends StatelessWidget {
  const _ShieldHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final calls = scam.callWarningsSupported;
    final on = [scam.isWatching, if (calls) scam.callWarningsOn];
    final all = on.every((o) => o);
    final none = on.every((o) => !o);
    final (title, colour, icon) = all
        ? (l10n.scamShieldOn, AppTheme.safeGreen, Icons.verified_user_rounded)
        : none
        ? (l10n.scamShieldOff, AppTheme.orangeDark, Icons.shield_outlined)
        : (l10n.scamShieldPartly, AppTheme.tealDark, Icons.shield_rounded);

    Widget status(String label, bool isOn) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              isOn ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: isOn ? const Color(0xFF8DE0A6) : const Color(0xFFFFB4A8),
              size: 22,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$label: ${isOn ? l10n.scamStatusOn : l10n.scamStatusOff}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.navy, Color(0xFF24476B)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 34),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          MoreInfo(
            summary: l10n.scamCheckIntroShort,
            details: l10n.scamCheckIntro,
            textColour: AppTheme.headerMuted,
            colour: Colors.white,
          ),
          const SizedBox(height: 12),
          // Both boxes as tall as the taller one, whatever their words.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                status(l10n.scamShieldWatch, scam.isWatching),
                if (calls) ...[
                  const SizedBox(width: 8),
                  status(l10n.scamShieldCalls, scam.callWarningsOn),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The result: the chance of a scam on a ring in the risk colour, what it
/// looks like, why, the messages behind it, and what to do now.
class _ResultCard extends StatefulWidget {
  const _ResultCard({
    required this.record,
    required this.analysis,
    required this.onClose,
  });

  final ScamDetectionRecord record;
  final ScamAnalysis? analysis;
  final VoidCallback onClose;

  @override
  State<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<_ResultCard> {
  /// Long chats show their first messages until "Show all".
  bool _allMessages = false;
  static const _firstMessages = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final record = widget.record;
    final analysis = widget.analysis;
    final (color, icon) = levelStyle(record.riskLevel);
    final contact = scam.suggestedContact;
    final trustedName = analysis?.trustedSenderName;
    final score =
        analysis?.riskPercent ??
        record.riskPercent ??
        (record.riskScore * 100 / ScamDetector.fullScale).round().clamp(0, 100);
    final byAi = analysis?.checkedByAi ?? record.checkedByAi;
    final aiReasons = analysis?.aiReasons ?? record.aiReasons;
    final flagged = record.sourceType == ScamSourceType.chat
        ? record.flaggedMessages
        : <String>[
            if (record.contentText.trim().isNotEmpty) record.contentText.trim(),
          ];
    final shownMessages = _allMessages
        ? flagged
        : flagged.take(_firstMessages).toList();
    final risky = record.riskLevel != ScamRiskLevel.low;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color, width: 2),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The risk: a ring with the chance, the level and what it is.
          Semantics(
            liveRegion: true,
            child: Container(
              color: color.withValues(alpha: 0.1),
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _RiskRing(percent: score, color: color),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icon, color: color, size: 26),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  levelLabel(
                                    l10n,
                                    record.riskLevel,
                                  ).toUpperCase(),
                                  style: TextStyle(
                                    fontFamily: AppTheme.displayFont,
                                    color: color,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            l10n.scamChance(score),
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (record.scamType case final type?)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                l10n.scamLooksLike(scamTypeLabel(l10n, type)),
                                style: TextStyle(
                                  color: color,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          _Note(
                            icon: byAi
                                ? Icons.auto_awesome_rounded
                                : Icons.phone_android_rounded,
                            text: byAi
                                ? l10n.scamCheckedByAi
                                : l10n.scamCheckedOnPhone,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.scamCloseResult,
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close_rounded),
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
                if (trustedName != null) ...[
                  const SizedBox(height: 8),
                  _Note(
                    icon: Icons.verified_rounded,
                    text: l10n.scamTrustedSender(trustedName),
                  ),
                ],
                // The messages behind it.
                if (flagged.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  if (record.sourceType == ScamSourceType.chat)
                    _SubTitle(l10n.scamFlaggedTitle),
                  for (final message in shownMessages)
                    _Quote(
                      text: message,
                      sender: record.senderContact,
                      color: color,
                    ),
                  if (flagged.length > _firstMessages && !_allMessages)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _allMessages = true),
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(l10n.scamShowAllMessages(flagged.length)),
                      ),
                    ),
                ],
                // Why: what Gemini noticed, then the warning signs.
                if (aiReasons.isNotEmpty || record.indicators.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SubTitle(
                    aiReasons.isNotEmpty
                        ? l10n.scamAiReasonsTitle
                        : l10n.scamReasonsTitle,
                  ),
                  for (final reason in aiReasons)
                    _Reason(
                      icon: Icons.auto_awesome_rounded,
                      text: reason,
                      color: color,
                    ),
                  if (aiReasons.isNotEmpty && record.indicators.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _SubTitle(l10n.scamReasonsTitle),
                  ],
                  for (final indicator in record.indicators)
                    _Reason(
                      icon: _indicatorIcon(indicator),
                      text: indicatorReason(l10n, indicator),
                      color: color,
                    ),
                  if (analysis case final a? when a.matchedWords.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final word in a.matchedWords)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(word),
                              backgroundColor: color.withValues(alpha: 0.08),
                              side: BorderSide(
                                color: color.withValues(alpha: 0.4),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
                // What to do now.
                if (contact != null) ...[
                  const SizedBox(height: 18),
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
                if (risky) const _SafetyActions(),
                if (scam.numbersToCheck.isNotEmpty && risky) ...[
                  const SizedBox(height: 16),
                  _SubTitle(l10n.scamSemakMuleTitle),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The chance of a scam as a ring that fills, with the number inside.
class _RiskRing extends StatelessWidget {
  const _RiskRing({required this.percent, required this.color});

  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 88,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: percent / 100),
        duration: Motion.of(context, Motion.long),
        curve: Motion.curve,
        builder: (context, value, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
            Center(
              child: Text(
                '${(value * 100).round()}%',
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// What to do now, as big buttons two to a row, each in its own colour.
/// Each is done only when the user taps it.
class _SafetyActions extends StatelessWidget {
  const _SafetyActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final explained = scam.hasDone(ScamUserAction.explained);

    final tiles = <Widget>[
      _ActionTile(
        icon: Icons.record_voice_over_rounded,
        label: l10n.scamExplainButton,
        color: AppTheme.navyLight,
        onPressed: scam.explain,
      ),
      if (scam.canNotifyCaregivers)
        _ActionTile(
          icon: Icons.family_restroom,
          label: scam.hasDone(ScamUserAction.caregiverNotified)
              ? l10n.scamCaregiverNotified
              : l10n.scamNotifyCaregiverButton,
          color: AppTheme.tealDark,
          done: scam.hasDone(ScamUserAction.caregiverNotified),
          onPressed: () async {
            final sent = await scam.notifyCaregivers();
            if (sent == 0 && context.mounted) {
              showAppSnackBar(context, l10n.messageSendFailed, isError: true);
            }
          },
        ),
      if (scam.canBlockSender || scam.senderBlocked)
        _ActionTile(
          icon: Icons.block,
          label: scam.senderBlocked
              ? l10n.scamSenderBlocked
              : l10n.scamBlockButton,
          color: AppTheme.sosRed,
          done: scam.senderBlocked,
          onPressed: scam.blockSender,
        ),
      _ActionTile(
        icon: Icons.local_police_rounded,
        label: l10n.scamReportButton,
        color: AppTheme.navy,
        onPressed: () async {
          final opened = await scam.report();
          if (!opened && context.mounted) {
            showAppSnackBar(context, l10n.dialFailed, isError: true);
          }
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        _SubTitle(l10n.scamActionsTitle),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 10.0;
            // Two to a row; one when the words are very large.
            final columns = MediaQuery.textScalerOf(context).scale(1) > 1.6
                ? 1
                : 2;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final tile in tiles) SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
        if (explained)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.navyLight.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Column(
              children: [
                for (final tip in scam.explanation())
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_rounded,
                          color: AppTheme.orangeDark,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (scam.hasDone(ScamUserAction.reported))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Note(icon: Icons.info_rounded, text: l10n.scamReportInfo),
          ),
      ],
    );
  }
}

/// One safety action: a big coloured tile with an icon over its words;
/// green with a tick once done.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.done = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final background = done ? AppTheme.safeSurface : color;
    final foreground = done ? AppTheme.safeGreen : Colors.white;
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      enabled: !done,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: done ? null : onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  done ? Icons.check_circle_rounded : icon,
                  color: foreground,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
      margin: EdgeInsets.zero,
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

/// A past check: a stripe and badge in its risk colour, who and when.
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
    final radius = BorderRadius.circular(AppTheme.radius);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        elevation: 0.5,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border(left: BorderSide(color: color, width: 6)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.senderContact == null
                            ? levelLabel(l10n, record.riskLevel)
                            : '${levelLabel(l10n, record.riskLevel)} · '
                                  '${record.senderContact}',
                        style: TextStyle(
                          color: color,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$when · ${summary.replaceAll('\n', ' ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.mutedText,
                  ),
              ],
            ),
          ),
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

/// A small heading inside the result.
class _SubTitle extends StatelessWidget {
  const _SubTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        color: AppTheme.navy,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// A small icon and a short note in grey.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: AppTheme.mutedText),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
        ),
      ),
    ],
  );
}

/// One reason: an icon for the sign and its words, on the risk colour.
class _Reason extends StatelessWidget {
  const _Reason({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              text,
              style: const TextStyle(color: AppTheme.navy, fontSize: 17),
            ),
          ),
        ),
      ],
    ),
  );
}

/// One chat to check: the person, their last message, the last result
/// for them, and a Check button.
class _ChatTile extends StatelessWidget {
  const _ChatTile({
    super.key,
    required this.conversation,
    required this.onCheck,
    this.lastCheck,
    this.checking = false,
  });

  final Conversation conversation;
  final VoidCallback? onCheck;
  final ScamDetectionRecord? lastCheck;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = conversation.lastIncoming;
    final previous = lastCheck;
    final radius = BorderRadius.circular(AppTheme.radius);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        elevation: 0.5,
        child: InkWell(
          borderRadius: radius,
          onTap: last == null ? null : onCheck,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                InitialAvatar(
                  name: conversation.otherName,
                  color: AppTheme.tealDark,
                  userId: conversation.otherUserId,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conversation.otherName,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        last == null
                            ? l10n.scamNoMessagesYet
                            : last.preview(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 15,
                        ),
                      ),
                      if (previous != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _LevelChip(level: previous.riskLevel),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                checking
                    ? const SizedBox.square(
                        dimension: 32,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : FilledButton.tonalIcon(
                        onPressed: last == null ? null : onCheck,
                        icon: const Icon(Icons.shield_rounded),
                        label: Text(l10n.scamCheckChatButton),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Last check: High risk" as a small coloured chip.
class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});

  final ScamRiskLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (color, icon) = levelStyle(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              l10n.scamLastChecked(levelLabel(l10n, level)),
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A checked message, quoted like a chat bubble.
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
      color: color.withValues(alpha: 0.05),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(4),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(16),
      ),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sender case final name? when name.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 18,
                  color: AppTheme.mutedText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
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
    final on = scam.isWatching;

    Widget duration(String label, Duration? length) => ActionChip(
      avatar: const Icon(Icons.play_arrow_rounded, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 17)),
      onPressed: () => scam.startWatch(length),
    );

    return _ProtectionCard(
      on: on,
      icon: on ? Icons.verified_user_rounded : Icons.shield_moon_outlined,
      title: l10n.scamWatchTitle,
      hint: l10n.scamWatchHint,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            scam.watchingAlways
                ? l10n.scamWatchOnAlways
                : until != null
                ? l10n.scamWatchOnUntil(untilText)
                : l10n.scamWatchOff,
            style: TextStyle(
              color: on ? AppTheme.safeGreen : AppTheme.navy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (on)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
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
          _SubTitle(l10n.scamWatchAlertsTitle),
          for (final record in scam.watchAlerts.take(5))
            _HistoryTile(record, onTap: () => scam.openAlert(record)),
        ],
      ],
    );
  }
}

/// A protection (the scam watch, call warnings): green edge and icon when
/// on, grey when off.
class _ProtectionCard extends StatelessWidget {
  const _ProtectionCard({
    required this.on,
    required this.icon,
    required this.title,
    required this.hint,
    required this.children,
  });

  final bool on;
  final IconData icon;
  final String title;
  final String hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colour = on ? AppTheme.safeGreen : AppTheme.mutedText;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: on
              ? AppTheme.safeGreen
              : Theme.of(context).colorScheme.outlineVariant,
          width: on ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon: icon, color: colour, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: AppTheme.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            MoreInfo(details: hint, textColour: AppTheme.navy),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Scam call warnings: on or off, and the calls warned about.
class _CallWarningsCard extends StatelessWidget {
  const _CallWarningsCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scam = context.watch<ScamCheckViewModel>();
    final locale = Localizations.localeOf(context).languageCode;
    String kind(String code) => switch (code) {
      'blocked' => l10n.scamCallKindBlocked,
      'hidden' => l10n.scamCallKindHidden,
      'overseas' => l10n.scamCallKindOverseas,
      _ => l10n.scamCallKindUnknown,
    };
    return _ProtectionCard(
      on: scam.callWarningsOn,
      icon: Icons.phone_callback_rounded,
      title: l10n.scamCallTitle,
      hint: l10n.scamCallHint,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            l10n.scamCallSwitch,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          value: scam.callWarningsOn,
          onChanged: scam.setCallWarnings,
        ),
        if (scam.callRoleRefused)
          Text(
            l10n.scamCallRefused,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 16,
            ),
          ),
        if (scam.warnedCalls.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SubTitle(l10n.scamCallRecentTitle),
          for (final call in scam.warnedCalls.take(5))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.phone_missed_rounded,
                color: AppTheme.sosRed,
              ),
              title: Text(
                call.number.isEmpty ? kind(call.kind) : call.number,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${kind(call.kind)} · '
                '${DateFormat.MMMd(locale).add_jm().format(call.at)}',
              ),
              // Reported in scams? The police's Semak Mule list.
              trailing: call.number.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.scamSemakMuleButton(call.number),
                      icon: const Icon(Icons.travel_explore_rounded),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: call.number),
                        );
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
                    ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: scam.clearWarnedCalls,
              child: Text(l10n.scamCallClear),
            ),
          ),
        ],
      ],
    );
  }
}

/// Which people the chat list shows.
enum _ChatRole { all, caregivers, elderly }
