import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../Data_layer/repository/Scam Detection Repository/scam_detection_record.dart';
import '../../../Data_layer/service/Screenshot Text Service/screenshot_text.dart';
import '../../../l10n/app_localizations.dart';
import '../Contact Management ViewModel/contact_list_viewmodel.dart';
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
/// support is on (FR04_14). Results are advice only: nothing is blocked or
/// done for the user.
class ScamCheckViewModel extends ChangeNotifier {
  ScamCheckViewModel({
    required this._repository,
    required this._screenshots,
    required this._contacts,
    required this._voiceCommands,
    required this._userId,
    required this._profile,
    required this._strings,
  });

  final ScamDetectionRepository _repository;
  final ScreenshotTextService _screenshots;
  final ContactListViewModel _contacts;
  final VoiceCommandViewModel _voiceCommands;
  final String? Function() _userId;
  final UserProfile? Function() _profile;
  final AppLocalizations Function() _strings;

  bool _isBusy = false;
  ScamAnalysis? _analysis;
  ScamDetectionRecord? _record;
  ScamCheckProblem? _problem;
  String? _screenshotText;
  int _warnings = 0;

  bool get isBusy => _isBusy;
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
  }) async {
    final userId = _userId();
    if (userId == null || _isBusy) return null;
    final keepScreenshot = sourceType == ScamSourceType.screenshot;
    _start(keepScreenshot: keepScreenshot);

    final ScamAnalysis analysis;
    try {
      analysis = _repository.detector.analyse(
        content: content,
        sender: sender,
        sourceType: sourceType,
        trusted: [
          for (final c in _contacts.contacts)
            (name: c.name, phoneNumber: c.phoneNumber),
        ],
      );
    } on InsufficientContentException {
      return _fail(ScamCheckProblem.insufficient);
    } catch (e) {
      debugPrint('Scam analysis failed: $e');
      return _fail(ScamCheckProblem.unavailable);
    }

    final warning = warningFor(analysis.riskLevel);
    final record = await _repository.save(
      userId: userId,
      analysis: analysis,
      content: content,
      sender: sender,
      warningText: warning,
    );
    _analysis = analysis;
    _record = record;
    _isBusy = false;
    notifyListeners();

    if (analysis.riskLevel == ScamRiskLevel.high &&
        (_profile()?.scamWarningsAloud ?? true)) {
      await _voiceCommands.execute(
        ActionRequest(
          requestId: 'scam-${record.detectionId}-${++_warnings}',
          actionName: ActionCode.scamWarning.wireName,
          parameters: {
            ActionParameter.warningText: warning,
            ActionParameter.riskLevel: 'high',
            if (content.trim().isNotEmpty)
              ActionParameter.suspiciousContent: content.trim(),
          },
        ),
      );
    }
    return record;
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
