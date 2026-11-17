import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detection_record.dart';
import '../../../Data_layer/service/Screenshot Text Service/screenshot_text.dart';
import '../../../l10n/app_localizations.dart';
import '../Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Messaging ViewModel/messaging_viewmodel.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Voice Command ViewModel/voice_command_viewmodel.dart';

export '../../../Data_layer/repository/Scam Detection Repository/scam_detection_record.dart';

/// Why a check gave no risk result.
enum ScamCheckProblem {
  /// M2: no readable text in the screenshot.
  screenshotUnreadable,

  /// M5: the analysis or the screenshot reader failed.
  unavailable,

  /// M6: not enough to analyse.
  insufficient,
}

/// Scam checking screen (Heng Siang Lun, UC-04, Figure 4.5.8): message,
/// caller or screenshot in; risk level, reasons and warning out.
///
/// A High risk is sent to the Voice-Assisted Communication and Safety
/// Support subsystem as a SCAM_WARNING action when voice warnings are on
/// (FR04_13), and the primary trusted contact is offered when caregiver
/// support is on (FR04_14).
///
/// The warning page's safety actions (Figure 4.5.8) happen only when the
/// user chooses them: explain the warning aloud, notify linked caregivers
/// by message, block the sender (later checks from it are High risk),
/// report the scam to the National Scam Response Centre (997), and look up
/// account or phone numbers on the police's Semak Mule list.
///
/// Like the scam detection in phone messaging apps, a chat can be checked
/// as a whole conversation ([checkConversation]), and the automatic scam
/// watch ([startWatch]) checks every new chat message for a chosen time,
/// with a notification (and a spoken warning for High risk) when one
/// looks like a scam.
class ScamCheckViewModel extends ChangeNotifier {
  ScamCheckViewModel({
    required this._repository,
    required this._screenshots,
    required this._contacts,
    required this._voiceCommands,
    required this._userId,
    required this._profile,
    required this._strings,
    required this._voice,
    required this._messaging,
    required this._dial,
    this._notify,
    this._openWeb,
    this._clock = DateTime.now,
  }) {
    _messageSubscription = _messaging.newMessages.listen(_onNewMessage);
  }

  /// National Scam Response Centre (Malaysia).
  static const String scamHotline = '997';

  /// The Royal Malaysia Police's Semak Mule: bank accounts, phone numbers
  /// and companies reported in scam cases.
  static final Uri semakMule = Uri.parse('https://semakmule.rmp.gov.my/');

  /// "Always on" for the automatic scam watch.
  static final DateTime watchForever = DateTime(9999);

  final ScamDetectionRepository _repository;
  final ScreenshotTextService _screenshots;
  final ContactListViewModel _contacts;
  final VoiceCommandViewModel _voiceCommands;
  final String? Function() _userId;
  final UserProfile? Function() _profile;
  final AppLocalizations Function() _strings;
  final VoiceAssistanceViewModel _voice;
  final MessagingViewModel _messaging;
  final Future<bool> Function(String phoneNumber) _dial;

  /// Shows a phone notification (automatic scam watch).
  final Future<void> Function(String title, String body)? _notify;

  /// Opens a web page in the phone's browser.
  final Future<bool> Function(Uri uri)? _openWeb;
  final DateTime Function() _clock;

  late final StreamSubscription<ChatMessage> _messageSubscription;
  Timer? _watchEnd;

  /// Warnings raised by the automatic scam watch, newest first.
  final List<ScamDetectionRecord> _watchAlerts = [];
  final Map<String, ScamAnalysis> _alertAnalyses = {};
  final Set<String> _warnedMessages = {};

  bool _isBusy = false;
  ScamAnalysis? _analysis;
  ScamDetectionRecord? _record;
  ScamCheckProblem? _problem;
  String? _screenshotText;
  int _warnings = 0;

  bool get isBusy => _isBusy;

  /// The chats that can be checked (linked caregivers or family).
  List<Conversation> get conversations =>
      _messaging.isAvailable ? _messaging.conversations : const [];

  /// Until when the automatic scam watch runs, or `null` when it is off.
  DateTime? get watchUntil {
    final userId = _userId();
    final until = userId == null ? null : _repository.watchUntil(userId);
    return until != null && until.isAfter(_clock()) ? until : null;
  }

  bool get isWatching => watchUntil != null;
  bool get watchingAlways => watchUntil == watchForever;

  /// Warnings raised by the automatic scam watch, newest first.
  List<ScamDetectionRecord> get watchAlerts => List.unmodifiable(_watchAlerts);

  /// Bank account and phone numbers in the last result, for Semak Mule.
  List<String> get numbersToCheck => _analysis?.numbersToCheck ?? const [];

  /// Turns the automatic scam watch on for [duration] (`null`: always).
  Future<void> startWatch(Duration? duration) async {
    final userId = _userId();
    if (userId == null) return;
    await _repository.setWatchUntil(
      userId,
      duration == null ? watchForever : _clock().add(duration),
    );
    _scheduleWatchEnd();
    notifyListeners();
  }

  Future<void> stopWatch() async {
    final userId = _userId();
    if (userId == null) return;
    await _repository.setWatchUntil(userId, null);
    _scheduleWatchEnd();
    notifyListeners();
  }

  /// Refreshes the screen when the watch time is over.
  void _scheduleWatchEnd() {
    _watchEnd?.cancel();
    final until = watchUntil;
    if (until == null || until == watchForever) return;
    _watchEnd = Timer(until.difference(_clock()), notifyListeners);
  }

  /// Checks a new chat message, with the conversation it belongs to, while
  /// the automatic scam watch is on.
  Future<void> _onNewMessage(ChatMessage message) async {
    final userId = _userId();
    if (userId == null || !isWatching) return;
    final conversation = _messaging.conversations
        .where((c) => c.link.linkId == message.linkId)
        .firstOrNull;
    if (conversation == null) return;
    final ScamAnalysis analysis;
    try {
      analysis = _analyseConversation(conversation, userId);
    } on InsufficientContentException {
      return;
    }
    // Only when this new message is one of those that raised the risk, and
    // once per message.
    if (analysis.riskLevel == ScamRiskLevel.low ||
        !analysis.flaggedMessages.contains(message.messageText.trim()) ||
        !_warnedMessages.add(message.messageId)) {
      return;
    }
    final warning = warningFor(analysis.riskLevel);
    final record = await _repository.save(
      userId: userId,
      analysis: analysis,
      content: analysis.flaggedMessages.join('\n'),
      sender: conversation.otherName,
      warningText: warning,
      linkId: conversation.link.linkId,
    );
    _watchAlerts.insert(0, record);
    _alertAnalyses[record.detectionId] = analysis;
    notifyListeners();
    final l10n = _strings();
    try {
      await _notify?.call(
        l10n.scamWatchAlertTitle(conversation.otherName),
        warning,
      );
    } catch (e) {
      debugPrint('Scam watch notification failed: $e');
    }
    await _warnAloud(record, analysis.flaggedMessages.join(' '));
  }

  /// Shows a watch alert's result on the screen.
  void openAlert(ScamDetectionRecord record) {
    _record = record;
    _analysis = _alertAnalyses[record.detectionId];
    _problem = null;
    _screenshotText = null;
    notifyListeners();
  }

  /// Opens Semak Mule in the browser (the user pastes the number there).
  Future<bool> openSemakMule() async =>
      await _openWeb?.call(semakMule) ?? false;

  /// Checks one chat's received messages together.
  Future<ScamDetectionRecord?> checkConversation(Conversation conversation) =>
      _check(content: '', conversation: conversation);

  ScamAnalysis _analyseConversation(Conversation conversation, String userId) =>
      _repository.detector.analyseConversation(
        lines: [
          for (final m in _messaging.receivedIn(conversation.link.linkId))
            (text: m.messageText, sentAt: m.sentAt),
        ],
        sender: conversation.otherName,
        blocked: _repository.blockedFor(userId),
        trusted: _trusted,
      );

  List<TrustedSender> get _trusted => [
    for (final c in _contacts.contacts)
      (name: c.name, phoneNumber: c.phoneNumber),
  ];
  ScamAnalysis? get analysis => _analysis;
  ScamDetectionRecord? get result => _record;
  ScamCheckProblem? get problem => _problem;

  /// Text read from the last screenshot, shown so the user can check it.
  String? get screenshotText => _screenshotText;

  /// The primary trusted contact, offered after a High risk when the
  /// profile allows it (FR04_14).
  TrustedContact? get suggestedContact {
    final record = _record;
    if (record == null ||
        record.riskLevel != ScamRiskLevel.high ||
        !(_profile()?.scamSuggestCaregiver ?? true)) {
      return null;
    }
    return _contacts.primaryContact;
  }

  List<ScamDetectionRecord> get history {
    final userId = _userId();
    return userId == null ? const [] : _repository.historyFor(userId);
  }

  List<String> get blockedSenders {
    final userId = _userId();
    return userId == null ? const [] : _repository.blockedFor(userId);
  }

  bool get senderBlocked {
    final sender = _record?.senderContact;
    return sender != null && ScamDetector.isBlocked(sender, blockedSenders);
  }

  /// A sender that is not a trusted contact can be blocked.
  bool get canBlockSender =>
      _record?.senderContact != null &&
      !(_analysis?.senderIsTrusted ?? false) &&
      !senderBlocked;

  /// Linked caregivers or family members can be messaged.
  bool get canNotifyCaregivers =>
      _messaging.isAvailable && _messaging.conversations.isNotEmpty;

  bool hasDone(ScamUserAction action) =>
      _record?.userActions.contains(action) ?? false;

  /// Plain-language advice for each sign found ("ask the assistant to
  /// explain").
  List<String> explanation() {
    final l10n = _strings();
    final indicators = _record?.indicators ?? const [];
    final tips = <String>{
      for (final i in indicators)
        switch (i) {
          ScamIndicator.sensitiveDetails => l10n.scamTipSensitive,
          ScamIndicator.moneyRequest => l10n.scamTipMoney,
          ScamIndicator.personalInfo => l10n.scamTipSensitive,
          ScamIndicator.urgencyOrThreat => l10n.scamTipUrgent,
          ScamIndicator.prizeOrReward => l10n.scamTipPrize,
          ScamIndicator.loanOrInvestment => l10n.scamTipLoan,
          ScamIndicator.impersonation => l10n.scamTipImpersonation,
          ScamIndicator.verifyOrClick ||
          ScamIndicator.link ||
          ScamIndicator.shortOrOddLink => l10n.scamTipLink,
          ScamIndicator.unknownNumber ||
          ScamIndicator.unknownSender ||
          ScamIndicator.foreignNumber ||
          ScamIndicator.hiddenNumber => l10n.scamTipUnknown,
          ScamIndicator.blockedSender => l10n.scamTipBlocked,
          ScamIndicator.trustThenAsk ||
          ScamIndicator.repeatedPressure => l10n.scamTipTrustThenAsk,
        },
    };
    return tips.isEmpty ? [l10n.scamTipNone] : tips.toList();
  }

  /// Reads the warning and the advice aloud.
  Future<void> explain() async {
    final record = _record;
    if (record == null) return;
    _voice.speak(
      [record.warningText, ...explanation()].join(' '),
      priority: SpeechPriority.scamWarning,
    );
    await _recordAction(ScamUserAction.explained);
  }

  /// Sends linked caregivers a message about this check. Returns how many
  /// were told.
  Future<int> notifyCaregivers() async {
    final record = _record;
    if (record == null) return 0;
    final l10n = _strings();
    final excerpt = record.contentText.isEmpty
        ? (record.senderContact ?? '')
        : record.contentText.length > 160
        ? '${record.contentText.substring(0, 160)}…'
        : record.contentText;
    final sent = await _messaging.sendToAll(
      l10n.scamCaregiverMessage(
        switch (record.riskLevel) {
          ScamRiskLevel.high => l10n.scamRiskHigh,
          ScamRiskLevel.medium => l10n.scamRiskMedium,
          ScamRiskLevel.low => l10n.scamRiskLow,
        },
        record.senderContact ?? l10n.scamUnknownSender,
        excerpt,
      ),
    );
    if (sent > 0) await _recordAction(ScamUserAction.caregiverNotified);
    return sent;
  }

  Future<void> blockSender() async {
    final userId = _userId();
    final sender = _record?.senderContact;
    if (userId == null || sender == null) return;
    await _repository.block(userId, sender);
    await _recordAction(ScamUserAction.blocked);
  }

  Future<void> unblock(String sender) async {
    final userId = _userId();
    if (userId == null) return;
    await _repository.unblock(userId, sender);
    notifyListeners();
  }

  /// Records the report and opens the dialler at 997 (the user still
  /// decides whether to call).
  Future<bool> report() async {
    await _recordAction(ScamUserAction.reported);
    return _dial(scamHotline);
  }

  Future<void> _recordAction(ScamUserAction action) async {
    final record = _record;
    if (record == null) return;
    await _repository.recordAction(record.detectionId, action);
    final userId = _userId();
    if (userId != null) {
      _record = _repository
          .historyFor(userId)
          .where((r) => r.detectionId == record.detectionId)
          .firstOrNull;
    }
    notifyListeners();
  }

  /// A quick risk level for a received message, without storing anything
  /// (real-time protection in conversations). `null` when there is too
  /// little text.
  ScamRiskLevel? quickRisk(String content, {String? sender}) {
    final userId = _userId();
    try {
      return _repository.detector
          .analyse(
            content: content,
            sender: sender,
            blocked: userId == null ? const [] : _repository.blockedFor(userId),
            trusted: [
              for (final c in _contacts.contacts)
                (name: c.name, phoneNumber: c.phoneNumber),
            ],
          )
          .riskLevel;
    } on InsufficientContentException {
      return null;
    }
  }

  /// Clears the last result when the screen opens. Does not notify: it is
  /// called before the screen first builds.
  void reset() {
    _analysis = null;
    _record = null;
    _problem = null;
    _screenshotText = null;
  }

  /// Checks a typed or pasted message and / or a sender or caller.
  Future<ScamDetectionRecord?> check({
    required String content,
    String? sender,
  }) => _check(content: content, sender: sender);

  /// Lets the user pick a screenshot, reads its text and checks it (A1).
  Future<ScamDetectionRecord?> checkScreenshot({String? sender}) async {
    if (_isBusy) return null;
    _start();
    final screenshot = await _screenshots.pickAndRead();
    switch (screenshot.status) {
      case ScreenshotTextStatus.cancelled:
        _isBusy = false;
        notifyListeners();
        return null;
      case ScreenshotTextStatus.unreadable:
        return _fail(ScamCheckProblem.screenshotUnreadable);
      case ScreenshotTextStatus.unavailable:
        return _fail(ScamCheckProblem.unavailable);
      case ScreenshotTextStatus.read:
        _screenshotText = screenshot.text;
        _isBusy = false;
        return _check(
          content: screenshot.text,
          sender: sender,
          sourceType: ScamSourceType.screenshot,
        );
    }
  }

  Future<bool> callSuggestedContact() async {
    final contact = suggestedContact;
    return contact != null && await _contacts.call(contact);
  }

  /// The warning for [level] (M3 / medium / M4).
  String warningFor(ScamRiskLevel level) {
    final l10n = _strings();
    return switch (level) {
      ScamRiskLevel.high => l10n.scamHighWarning,
      ScamRiskLevel.medium => l10n.scamMediumWarning,
      ScamRiskLevel.low => l10n.scamLowWarning,
    };
  }

  Future<ScamDetectionRecord?> _check({
    required String content,
    String? sender,
    ScamSourceType? sourceType,
    Conversation? conversation,
  }) async {
    final userId = _userId();
    if (userId == null || _isBusy) return null;
    final keepScreenshot = sourceType == ScamSourceType.screenshot;
    _start(keepScreenshot: keepScreenshot);

    final ScamAnalysis analysis;
    try {
      analysis = conversation != null
          ? _analyseConversation(conversation, userId)
          : _repository.detector.analyse(
              content: content,
              sender: sender,
              sourceType: sourceType,
              blocked: _repository.blockedFor(userId),
              trusted: _trusted,
            );
    } on InsufficientContentException {
      return _fail(ScamCheckProblem.insufficient);
    } catch (e) {
      debugPrint('Scam analysis failed: $e');
      return _fail(ScamCheckProblem.unavailable);
    }

    final warning = warningFor(analysis.riskLevel);
    final checked = conversation != null
        ? analysis.flaggedMessages.join('\n')
        : content;
    final record = await _repository.save(
      userId: userId,
      analysis: analysis,
      content: checked,
      sender: conversation?.otherName ?? sender,
      warningText: warning,
      linkId: conversation?.link.linkId,
    );
    _analysis = analysis;
    _record = record;
    _isBusy = false;
    notifyListeners();
    await _warnAloud(record, checked);
    return record;
  }

  /// A High risk is spoken as a SCAM_WARNING when voice warnings are on
  /// (FR04_13).
  Future<void> _warnAloud(ScamDetectionRecord record, String content) async {
    if (record.riskLevel != ScamRiskLevel.high ||
        !(_profile()?.scamWarningsAloud ?? true)) {
      return;
    }
    await _voiceCommands.execute(
      ActionRequest(
        requestId: 'scam-${record.detectionId}-${++_warnings}',
        actionName: ActionCode.scamWarning.wireName,
        parameters: {
          ActionParameter.warningText: record.warningText,
          ActionParameter.riskLevel: 'high',
          if (content.trim().isNotEmpty)
            ActionParameter.suspiciousContent: content.trim(),
        },
      ),
    );
  }

  @override
  void dispose() {
    _messageSubscription.cancel();
    _watchEnd?.cancel();
    super.dispose();
  }

  void _start({bool keepScreenshot = false}) {
    _isBusy = true;
    _analysis = null;
    _record = null;
    _problem = null;
    if (!keepScreenshot) _screenshotText = null;
    notifyListeners();
  }

  ScamDetectionRecord? _fail(ScamCheckProblem problem) {
    _problem = problem;
    _isBusy = false;
    notifyListeners();
    return null;
  }
}
