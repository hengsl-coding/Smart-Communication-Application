import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
import '../../../Data_layer/repository/Command Repository/action_validator.dart';
import '../../../Data_layer/repository/Contact Repository/contact_matcher.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Health Repository/health_reading.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../Data_layer/repository/Intent Repository/command_log.dart';
import '../../../Data_layer/repository/Intent Repository/intent_recognizer.dart';
import '../../../Data_layer/repository/Intent Repository/intent_rules.dart';
import '../../../Data_layer/repository/Feedback Repository/complaint_detector.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Emergency ViewModel/emergency_viewmodel.dart';
import '../Feedback ViewModel/feedback_viewmodel.dart';
import '../Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../Smart Reminder ViewModel/reminder_form_viewmodel.dart';
import '../Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

/// Screen the view should open after an OPEN_* or CREATE_REMINDER action,
/// or one of the AI subsystem's own routes (chatbot, scam check, profile).
enum CommandDestination {
  contacts,
  health,
  reminders,
  newReminder,
  safeZone,
  chatbot,
  scamCheck,
  profile,
  feedback,
}

/// What the assistant can do in the modules that are not passed in
/// directly (health readings, sleep, check-in, the day's plan, messages to
/// caregivers). Each one is optional: without it, the action is reported
/// as not available.
class AssistantHooks {
  const AssistantHooks({
    this.logReading,
    this.logSleep,
    this.healthSummary,
    this.checkIn,
    this.dailyPlan,
    this.messageRecipients,
    this.messageFriends,
    this.sendMessage,
  });

  /// Saves a reading as if typed in on the Health page.
  final Future<HealthReading?> Function(
    HealthType type,
    double value,
    double? value2,
  )?
  logReading;

  /// Saves a night's sleep; `false` when the times make no sense.
  final Future<bool> Function(DateTime from, DateTime to)? logSleep;

  /// Today's health in a few spoken sentences (steps, sleep, readings).
  final String Function(AppLocalizations l10n)? healthSummary;

  /// The daily "I'm OK" check-in.
  final Future<void> Function()? checkIn;

  /// The day's plan (medicines, appointments, tasks), as spoken.
  final String Function()? dailyPlan;

  /// The names of the caregivers and friends the user can message.
  final List<String> Function()? messageRecipients;

  /// Which of [messageRecipients] are friends, not caregivers.
  final List<String> Function()? messageFriends;

  /// Sends [text] to [name] (one of [messageRecipients]); `false` when it
  /// could not be sent.
  final Future<bool> Function(String name, String text)? sendMessage;
}

/// A task recognised in the AI Assistant chat, waiting for the user to
/// confirm it before anything happens.
class PendingCommand {
  const PendingCommand({
    required this.utterance,
    required this.intent,
    required this.request,
  });

  final String utterance;
  final IntentResult intent;
  final ActionRequest request;

  /// The action to run, or `null` for one of the assistant's own routes
  /// (scam check, profile).
  ActionCode? get action => request.action;
}

/// The global voice assistant.
///
/// - Intent recognition and command routing (Heng Siang Lun, UC-02): what
///   the user said is recognised by [IntentRepository]; the AI subsystem's
///   own actions open its screens, unknown commands ask the user to repeat.
/// - Command execution (Siah Soon Kang, FR6.1 – FR6.8): the agreed actions
///   are validated, run in the right module, shown and spoken, and the
///   result is logged back to the AI subsystem.
///
/// Uncertain actions are never guessed: a missing parameter or several
/// matching records produce a clarification result, and an emergency
/// request asks for confirmation first (C6).
class VoiceCommandViewModel extends ChangeNotifier {
  VoiceCommandViewModel({
    required this._intents,
    required this._userId,
    required this._contacts,
    required this._reminders,
    required this._safeZone,
    required this._emergency,
    required this._voice,
    required this._strings,
    required this._languageCode,
    this._messageToRead = _noMessages,
    this._setWakeWord,
    this._wakeWordAvailable = _never,
    this._hooks = const AssistantHooks(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AssistantHooks _hooks;
  final DateTime Function() _clock;

  static String? _noMessages(String? messageId) => null;
  static bool _never() => false;

  /// Turns "Hi Po" on or off; `false` when it could not (see
  /// [_wakeWordAvailable], or the microphone was refused).
  final Future<bool> Function(bool on)? _setWakeWord;

  /// Whether this phone has the "Hi Po" model.
  final bool Function() _wakeWordAvailable;

  /// The in-app message READ_MESSAGE reads (by id, or the next unread).
  final String? Function(String? messageId) _messageToRead;

  final IntentRepository _intents;
  final String? Function() _userId;
  int _nextRequestId = 1;
  final ContactListViewModel _contacts;
  final ReminderViewModel _reminders;
  final SafeZoneViewModel _safeZone;
  final EmergencyViewModel _emergency;
  final VoiceAssistanceViewModel _voice;
  final AppLocalizations Function() _strings;
  final String Function() _languageCode;

  /// Without an answer in this time, a voice emergency request is
  /// cancelled (A3-1).
  static const Duration emergencyConfirmationTimeout = Duration(seconds: 20);

  /// Actions whose own output is the spoken feedback.
  static const Set<ActionCode> _silentOnSuccess = {
    ActionCode.stopSpeaking,
    ActionCode.replaySpeech,
    ActionCode.scamWarning,
    ActionCode.triggerEmergency,
    ActionCode.readMessage,
    ActionCode.readNotification,
    ActionCode.readContactName,
    ActionCode.readReminder,
  };

  bool _isBusy = false;
  String? _lastUtterance;
  ActionRequest? _lastRequest;
  IntentResult? _lastIntent;
  ActionResult? _lastResult;
  Completer<bool>? _emergencyAnswer;
  Timer? _confirmationTimer;
  ActionRequest? _choiceRequest;
  List<TrustedContact> _contactChoices = const [];
  List<Reminder> _reminderChoices = const [];
  List<ReminderSlot> _dueChoices = const [];
  List<String> _recipientChoices = const [];
  CommandDestination? _destination;
  ReminderDraft? _reminderDraft;

  /// The user already confirmed in the AI Assistant chat, so an emergency
  /// does not ask again.
  bool _confirmedInChat = false;

  bool get isBusy => _isBusy;
  String? get lastUtterance => _lastUtterance;

  /// The last request received from the AI subsystem (integration log).
  ActionRequest? get lastRequest => _lastRequest;

  /// How the last command was recognised (intent, confidence), shown in the
  /// integration details for testing (Heng's Table 3.1).
  IntentResult? get lastIntent => _lastIntent;
  ActionResult? get lastResult => _lastResult;
  bool get awaitingEmergencyConfirmation => _emergencyAnswer != null;

  /// Choices for a clarification result, in the order of
  /// [ActionResult.options].
  List<TrustedContact> get contactChoices => _contactChoices;
  List<Reminder> get reminderChoices => _reminderChoices;

  FeedbackDraft? _feedbackDraft;

  /// Prefill for [CommandDestination.feedback]: what the user said.
  FeedbackDraft? get feedbackDraft => _feedbackDraft;

  /// Prefill for [CommandDestination.newReminder].
  ReminderDraft? get reminderDraft => _reminderDraft;

  /// Returns the screen to open once, then clears it.
  CommandDestination? takeDestination() {
    final destination = _destination;
    _destination = null;
    return destination;
  }

  /// Clears the previous command when the voice assistant is reopened.
  /// Called before the view first builds, so listeners are not notified.
  void reset() {
    if (_isBusy || awaitingEmergencyConfirmation) return;
    _lastUtterance = null;
    _lastRequest = null;
    _lastIntent = null;
    _lastResult = null;
    _destination = null;
    _clearChoices();
  }

  /// Recognises what the user wrote or said in the AI Assistant chat.
  /// Returns the task to confirm, or `null` when it is conversation (no
  /// command recognised, or a feeling that belongs to the chatbot).
  Future<PendingCommand?> recognise(String utterance) async {
    final text = utterance.trim();
    if (text.isEmpty || _isBusy) return null;
    final intent = await _intents.recognise(
      text,
      userId: _userId(),
      languageCode: _languageCode(),
      contactNames: [for (final c in _contacts.contacts) c.name],
    );
    if (intent.isUnknown || intent.actionCode == AssistantAction.openChatbot) {
      return null;
    }
    return PendingCommand(
      utterance: text,
      intent: intent,
      request: ActionRequest(
        requestId: 'cmd-${_nextRequestId++}',
        actionName: intent.actionCode,
        parameters: intent.parameters,
        languageCode: _languageCode(),
      ),
    );
  }

  /// The category of an action code, for the command log.
  static IntentCategory categoryOf(String actionName) => switch (actionName) {
    'CALL_CONTACT' ||
    'OPEN_CONTACTS' ||
    'READ_CONTACT_NAME' => IntentCategory.communication,
    'READ_MESSAGE' => IntentCategory.readMessage,
    'CREATE_REMINDER' ||
    'READ_REMINDER' ||
    'OPEN_REMINDERS' => IntentCategory.reminder,
    'MARK_REMINDER_DONE' || 'READ_DAILY_PLAN' => IntentCategory.reminder,
    'SEND_MESSAGE' => IntentCategory.communication,
    'TRIGGER_EMERGENCY' || 'CANCEL_EMERGENCY' => IntentCategory.emergency,
    'LOG_HEALTH_READING' ||
    'LOG_SLEEP' ||
    'READ_HEALTH_SUMMARY' ||
    'OPEN_HEALTH' ||
    'DAILY_CHECK_IN' => IntentCategory.health,
    'CHECK_SAFE_ZONE' || 'OPEN_SAFE_ZONE' => IntentCategory.safeZone,
    AssistantAction.checkScamMessage => IntentCategory.scamCheck,
    AssistantAction.openProfileSetting => IntentCategory.profileUpdate,
    AssistantAction.openFeedback => IntentCategory.chatbot,
    _ => IntentCategory.voiceAssistance,
  };

  /// A task Gemini found in [utterance] (see `AiAssistantService`), as a
  /// command to confirm; logged like a recognised one. `null` for an
  /// action this app does not run.
  ///
  /// [recognisedBy] is `rules` for a command the assistant's own rules
  /// found (the feedback form).
  Future<PendingCommand?> commandFromAi(
    String utterance,
    String actionName,
    Map<String, String> parameters, {
    String recognisedBy = 'gemini',
  }) async {
    final known =
        ActionCode.fromWireName(actionName) != null ||
        AssistantAction.all.contains(actionName);
    if (!known ||
        actionName == AssistantAction.openChatbot ||
        actionName == ActionCode.scamWarning.wireName) {
      return null;
    }
    final intent = IntentResult(
      category: categoryOf(actionName),
      actionCode: actionName,
      confidence: 1,
      parameters: parameters,
      matchedPhrases: [recognisedBy],
      requiresConfirmation: actionName == ActionCode.triggerEmergency.wireName,
    );
    await _intents.record(
      utterance.trim(),
      intent,
      userId: _userId(),
      languageCode: _languageCode(),
      recognisedBy: recognisedBy,
    );
    return PendingCommand(
      utterance: utterance.trim(),
      intent: intent,
      request: ActionRequest(
        requestId: 'cmd-${_nextRequestId++}',
        actionName: actionName,
        parameters: parameters,
        languageCode: _languageCode(),
      ),
    );
  }

  /// The contact a call or name request means, when exactly one matches
  /// ("my daughter" → Mei Ling), so the confirmation can name them.
  /// Whether [command] names exactly one of the user's contacts ("call my
  /// daughter"), not "her" or a name that fits several.
  bool namesOneContact(PendingCommand command) {
    final spoken = command.request.parameter(ActionParameter.contactName);
    if (spoken == null || spoken.trim().isEmpty) return false;
    return _contacts.matchForCall(spoken).outcome == MatchOutcome.single;
  }

  String? contactNameFor(PendingCommand command) {
    final spoken = command.request.parameter(ActionParameter.contactName);
    if (spoken == null || spoken.trim().isEmpty) return null;
    final match = _contacts.matchForCall(spoken);
    return match.outcome == MatchOutcome.single
        ? match.candidates.single.name
        : spoken;
  }

  /// Runs a task the user confirmed in the AI Assistant chat. An emergency
  /// starts without asking again: the chat's confirmation was the question.
  Future<ActionResult> runConfirmed(PendingCommand command) async {
    _lastUtterance = command.utterance;
    _lastIntent = command.intent;
    if (_isWakeWordAction(command.request.actionName)) {
      return _switchWakeWord(command.request);
    }
    if (AssistantAction.all.contains(command.request.actionName)) {
      return _routeInAssistant(command.request, command.intent);
    }
    _confirmedInChat = true;
    try {
      return await execute(command.request);
    } finally {
      _confirmedInChat = false;
    }
  }

  /// Sends what the user said to the AI subsystem and executes the
  /// recognised action. While an emergency confirmation is pending, "yes"
  /// or "no" answers it instead.
  Future<ActionResult?> submitUtterance(String utterance) async {
    final text = utterance.trim();
    if (text.isEmpty) return null;
    if (awaitingEmergencyConfirmation) {
      final answer = _yesOrNo(text);
      if (answer != null) confirmEmergency(answer);
      return null;
    }
    if (_isBusy) return null;
    _lastUtterance = text;
    _isBusy = true;
    _clearChoices();
    notifyListeners();

    final intent = await _intents.recognise(
      text,
      userId: _userId(),
      languageCode: _languageCode(),
      contactNames: [for (final c in _contacts.contacts) c.name],
    );
    _lastIntent = intent;
    final request = ActionRequest(
      requestId: 'cmd-${_nextRequestId++}',
      actionName: intent.actionCode,
      parameters: intent.parameters,
      languageCode: _languageCode(),
    );
    if (_isWakeWordAction(intent.actionCode)) {
      return _switchWakeWord(request);
    }
    if (intent.isUnknown || AssistantAction.all.contains(intent.actionCode)) {
      return _routeInAssistant(request, intent);
    }
    return execute(request);
  }

  static bool _isWakeWordAction(String actionCode) =>
      actionCode == AssistantAction.wakeWordOn ||
      actionCode == AssistantAction.wakeWordOff;

  /// "Turn on Hi Po" / "Turn off Hi Po": the same switch as on the Profile
  /// screen.
  Future<ActionResult> _switchWakeWord(ActionRequest request) async {
    final l10n = _strings();
    final on = request.actionName == AssistantAction.wakeWordOn;
    final available = _wakeWordAvailable();
    var done = false;
    final switcher = _setWakeWord;
    if (switcher != null && (available || !on)) {
      try {
        done = await switcher(on);
      } catch (e) {
        debugPrint('Hi Po not switched: $e');
      }
    }
    final result = ActionResult(
      requestId: request.requestId,
      actionName: request.actionName,
      status: done ? ActionStatus.success : ActionStatus.failure,
      reason: done
          ? null
          : !available
          ? ActionReason.notAvailable
          : ActionReason.executionFailed,
      message: done
          ? (on ? l10n.wakeWordTurnedOn : l10n.wakeWordTurnedOff)
          : !available
          ? l10n.wakeWordNotSetUp
          : l10n.wakeWordNeedsMicrophone,
    );
    _isBusy = false;
    _lastRequest = request;
    _lastResult = result;
    notifyListeners();
    _voice.speak(result.message);
    return result;
  }

  /// The AI subsystem's own routes (Table 3.2): open the chatbot, the scam
  /// check or the profile; ASK_REPEAT_COMMAND when nothing was recognised.
  ActionResult _routeInAssistant(ActionRequest request, IntentResult intent) {
    final l10n = _strings();
    final (destination, message) = switch (intent.actionCode) {
      AssistantAction.openChatbot => (
        CommandDestination.chatbot,
        l10n.openingChatbot,
      ),
      AssistantAction.checkScamMessage => (
        CommandDestination.scamCheck,
        l10n.openingScamCheck,
      ),
      AssistantAction.openProfileSetting => (
        CommandDestination.profile,
        l10n.openingProfile,
      ),
      AssistantAction.openFeedback => (
        CommandDestination.feedback,
        l10n.openingFeedback,
      ),
      _ => (null, l10n.commandNotUnderstood),
    };
    if (destination == CommandDestination.feedback) {
      final said = _lastUtterance ?? '';
      final topic = FeedbackTopic.values
          .where((t) => t.name == request.parameter('topic'))
          .firstOrNull;
      _feedbackDraft = (
        topic:
            topic ??
            (ComplaintDetector.isAboutAi(said)
                ? FeedbackTopic.aiAssistant
                : FeedbackTopic.other),
        message: said,
      );
    }
    _destination = destination;
    final result = ActionResult(
      requestId: request.requestId,
      actionName: request.actionName,
      status: destination == null ? ActionStatus.failure : ActionStatus.success,
      reason: destination == null ? ActionReason.unsupportedAction : null,
      message: message,
    );
    _isBusy = false;
    _lastRequest = request;
    _lastResult = result;
    notifyListeners();
    _voice.speak(result.message);
    return result;
  }

  /// Executes one action request from the AI subsystem.
  Future<ActionResult> execute(ActionRequest request) async {
    _lastRequest = request;
    _isBusy = true;
    _clearChoices();
    notifyListeners();

    final validation = ActionValidator.validate(request);
    ActionResult result;
    if (!validation.isValid) {
      result = _invalid(request, validation);
    } else {
      try {
        result = await _run(request, request.action!);
      } on Exception catch (e) {
        debugPrint('Voice command failed: $e');
        result = _result(
          request,
          ActionStatus.failure,
          _strings().commandFailed,
          reason: ActionReason.executionFailed,
        );
      }
    }
    return _finish(request, result);
  }

  /// "Yes" or "No" to a pending voice emergency request.
  void confirmEmergency(bool confirmed) {
    final answer = _emergencyAnswer;
    if (answer == null || answer.isCompleted) return;
    answer.complete(confirmed);
  }

  /// Picks option [index] of a clarification result.
  Future<ActionResult?> chooseOption(int index) async {
    final request = _choiceRequest;
    if (request == null || _isBusy) return null;
    final l10n = _strings();
    final contacts = _contactChoices;
    final reminders = _reminderChoices;
    final due = _dueChoices;
    final recipients = _recipientChoices;
    _isBusy = true;
    _clearChoices();
    notifyListeners();

    final ActionResult result;
    switch (request.action) {
      case ActionCode.callContact when index < contacts.length:
        result = await _call(request, contacts[index], l10n);
      case ActionCode.readContactName when index < contacts.length:
        result = _readContactName(request, contacts[index], l10n);
      case ActionCode.readReminder when index < reminders.length:
        result = _readReminder(request, reminders[index], l10n);
      case ActionCode.setSpeechRate when index < SpeechRate.values.length:
        result = await _setSpeechRate(request, SpeechRate.values[index], l10n);
      case ActionCode.markReminderDone when index < due.length:
        result = await _markDone(request, due[index], l10n);
      case ActionCode.sendMessage when index < recipients.length:
        result = await _send(request, recipients[index], l10n);
      default:
        _isBusy = false;
        notifyListeners();
        return null;
    }
    return _finish(request, result);
  }

  Future<ActionResult> _finish(
    ActionRequest request,
    ActionResult result,
  ) async {
    _isBusy = false;
    _lastResult = result;
    notifyListeners();
    final silent =
        result.isSuccess && _silentOnSuccess.contains(request.action);
    if (!silent) _voice.speak(result.message);
    await _intents.logIntegration(request, result, userId: _userId());
    return result;
  }

  Future<ActionResult> _run(ActionRequest request, ActionCode action) async {
    final l10n = _strings();
    switch (action) {
      case ActionCode.callContact:
        final name = request.parameter(ActionParameter.contactName)!;
        return _withContact(
          request,
          name,
          l10n,
          (contact) => _call(request, contact, l10n),
        );

      case ActionCode.readContactName:
        final id = request.parameter(ActionParameter.contactId);
        if (id != null) {
          final contact = _contacts.contacts
              .where((c) => c.contactId == id)
              .firstOrNull;
          return contact == null
              ? _notFound(request, l10n.contactIdNotFound)
              : _readContactName(request, contact, l10n);
        }
        final name = request.parameter(ActionParameter.contactName)!;
        return _withContact(
          request,
          name,
          l10n,
          (contact) async => _readContactName(request, contact, l10n),
        );

      case ActionCode.openContacts:
        return _open(
          request,
          CommandDestination.contacts,
          l10n.openingContacts,
        );

      case ActionCode.readMessage:
        return _readText(
          request,
          request.parameter(ActionParameter.selectedMessage) ??
              _messageToRead(request.parameter(ActionParameter.messageId)),
          l10n.messageNotFound,
        );

      case ActionCode.readNotification:
        return _readText(
          request,
          request.parameter(ActionParameter.selectedNotification),
          l10n.notificationNotFound,
        );

      case ActionCode.createReminder:
        _reminderDraft = _draftFrom(request);
        return _open(
          request,
          CommandDestination.newReminder,
          l10n.openingNewReminder,
        );

      case ActionCode.readReminder:
        return _findReminder(request, l10n);

      case ActionCode.openReminders:
        return _open(
          request,
          CommandDestination.reminders,
          l10n.openingReminders,
        );

      case ActionCode.triggerEmergency:
        return _confirmAndTriggerEmergency(request, l10n);

      case ActionCode.checkSafeZone:
        return _checkSafeZone(request, l10n);

      case ActionCode.openSafeZone:
        return _open(
          request,
          CommandDestination.safeZone,
          l10n.openingSafeZone,
        );

      case ActionCode.stopSpeaking:
        await _voice.stop();
        return _result(request, ActionStatus.success, l10n.speechStopped);

      case ActionCode.replaySpeech:
        if (!_voice.canReplay) {
          return _result(
            request,
            ActionStatus.failure,
            l10n.nothingToReplay,
            reason: ActionReason.notAvailable,
          );
        }
        await _voice.replay();
        return _result(request, ActionStatus.success, l10n.replayingSpeech);

      case ActionCode.setSpeechRate:
        final rate = SpeechRate.values.byName(
          request.parameter(ActionParameter.speechRate)!.toLowerCase(),
        );
        return _setSpeechRate(request, rate, l10n);

      case ActionCode.logHealthReading:
        return _logReading(request, l10n);

      case ActionCode.logSleep:
        return _logSleep(request, l10n);

      case ActionCode.readHealthSummary:
        final summary = _hooks.healthSummary;
        if (summary == null) return _notAvailable(request, l10n);
        return _result(request, ActionStatus.success, summary(l10n));

      case ActionCode.openHealth:
        return _open(request, CommandDestination.health, l10n.openingHealth);

      case ActionCode.dailyCheckIn:
        return _checkIn(request, l10n);

      case ActionCode.markReminderDone:
        return _findDue(request, l10n);

      case ActionCode.readDailyPlan:
        final plan = _hooks.dailyPlan;
        if (plan == null) return _notAvailable(request, l10n);
        return _result(request, ActionStatus.success, plan());

      case ActionCode.cancelEmergency:
        return _cancelEmergency(request, l10n);

      case ActionCode.sendMessage:
        return _findRecipient(request, l10n);

      case ActionCode.scamWarning:
        _voice.announceScamWarning(
          request.parameter(ActionParameter.warningText)!,
          suspiciousContent: request.parameter(
            ActionParameter.suspiciousContent,
          ),
        );
        return _result(
          request,
          ActionStatus.success,
          l10n.scamWarningAnnounced,
        );
    }
  }

  Future<ActionResult> _setSpeechRate(
    ActionRequest request,
    SpeechRate rate,
    AppLocalizations l10n,
  ) async {
    await _voice.setSpeechRate(rate);
    return _result(
      request,
      ActionStatus.success,
      l10n.speechRateChanged(switch (rate) {
        SpeechRate.slow => l10n.speechRateSlow,
        SpeechRate.normal => l10n.speechRateNormal,
        SpeechRate.fast => l10n.speechRateFast,
      }),
    );
  }

  // ---- Health & Well-Being ----------------------------------------------

  /// The words for a reading kind, as on the Health page.
  static String readingLabel(AppLocalizations l10n, HealthType type) =>
      switch (type) {
        HealthType.bloodPressure => l10n.healthBloodPressure,
        HealthType.bloodSugar => l10n.healthBloodSugar,
        HealthType.heartRate => l10n.healthHeartRate,
        HealthType.weight => l10n.healthWeight,
        HealthType.bloodOxygen => l10n.healthBloodOxygen,
      };

  /// "130/85 mmHg", "6.5 mmol/L", "72 bpm", "58 kg", "97%".
  static String readingValue(HealthType type, double value, double? value2) {
    final shown = HealthReading(
      readingId: '',
      userId: '',
      type: type,
      value: value,
      value2: value2,
      measuredAt: DateTime(2000),
    ).display;
    return switch (type) {
      HealthType.bloodPressure => '$shown mmHg',
      HealthType.bloodSugar => '$shown mmol/L',
      HealthType.heartRate => '$shown bpm',
      HealthType.weight => '$shown kg',
      HealthType.bloodOxygen => '$shown%',
    };
  }

  Future<ActionResult> _logReading(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    final save = _hooks.logReading;
    if (save == null) return _notAvailable(request, l10n);
    // Checked by the validator.
    final (type, value, value2) = ActionValidator.readingOf(request)!;
    final reading = await save(type, value, value2);
    if (reading == null) return _notAvailable(request, l10n);
    final saved = l10n.readingSavedVoice(
      readingLabel(l10n, type),
      readingValue(type, value, value2),
    );
    final warning = switch (reading.flag) {
      HealthFlag.normal => null,
      HealthFlag.low => l10n.healthFlagLow,
      HealthFlag.high => l10n.healthFlagHigh,
      HealthFlag.urgent => l10n.healthFlagUrgent,
    };
    return _result(
      request,
      ActionStatus.success,
      warning == null ? saved : '$saved $warning',
    );
  }

  /// "I slept 7 hours": a night ending at 7 am today (or now, if earlier).
  Future<ActionResult> _logSleep(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    final save = _hooks.logSleep;
    if (save == null) return _notAvailable(request, l10n);
    final hours = ActionValidator.sleepHoursOf(request)!;
    final now = _clock();
    final morning = DateTime(now.year, now.month, now.day, 7);
    final end = now.isBefore(morning) ? now : morning;
    final start = end.subtract(Duration(minutes: (hours * 60).round()));
    final ok = await save(start, end);
    final shown = hours == hours.roundToDouble()
        ? '${hours.round()}'
        : hours.toStringAsFixed(1);
    return ok
        ? _result(request, ActionStatus.success, l10n.sleepSavedVoice(shown))
        : _result(
            request,
            ActionStatus.failure,
            l10n.sleepNotSavedVoice,
            reason: ActionReason.executionFailed,
          );
  }

  Future<ActionResult> _checkIn(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    final checkIn = _hooks.checkIn;
    if (checkIn == null) return _notAvailable(request, l10n);
    await checkIn();
    return _result(request, ActionStatus.success, l10n.checkInDoneVoice);
  }

  // ---- Medication & Reminders ---------------------------------------------

  /// "I took my medicine": the reminder waiting for an answer (the one
  /// named, when several are waiting).
  Future<ActionResult> _findDue(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    var due = _reminders.dueNow;
    final named = request.parameter(ActionParameter.selectedReminder);
    if (named != null && named.toLowerCase() != 'next') {
      final query = named.toLowerCase();
      final matching = [
        for (final slot in due)
          if (slot.reminder.title.toLowerCase().contains(query)) slot,
      ];
      if (matching.isNotEmpty) due = matching;
    }
    if (due.isEmpty) return _notFound(request, l10n.noReminderDueVoice);
    if (due.length == 1) return _markDone(request, due.single, l10n);
    _choiceRequest = request;
    _dueChoices = due;
    return _result(
      request,
      ActionStatus.clarification,
      l10n.whichReminder,
      reason: ActionReason.multipleMatches,
      options: [for (final slot in due) slot.reminder.title],
    );
  }

  Future<ActionResult> _markDone(
    ActionRequest request,
    ReminderSlot slot,
    AppLocalizations l10n,
  ) async {
    final error = await _reminders.markDone(slot);
    return error == null
        ? _result(
            request,
            ActionStatus.success,
            l10n.reminderDoneVoice(slot.reminder.title),
          )
        : _result(
            request,
            ActionStatus.failure,
            l10n.commandFailed,
            reason: ActionReason.executionFailed,
          );
  }

  // ---- Emergency cancel ----------------------------------------------------

  /// "I am safe": cancels a fall countdown or ends an active SOS. With no
  /// emergency on, "I am OK" is the daily check-in.
  Future<ActionResult> _cancelEmergency(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    switch (_emergency.phase) {
      case EmergencyPhase.confirmingFall:
        _emergency.confirmSafe();
        return _result(
          request,
          ActionStatus.success,
          l10n.emergencyCancelledMessage,
        );
      case EmergencyPhase.active:
        await _emergency.resolve();
        return _result(
          request,
          ActionStatus.success,
          l10n.emergencyResolvedVoice,
        );
      default:
        return _checkIn(request, l10n);
    }
  }

  // ---- Messages to caregivers ----------------------------------------------

  Future<ActionResult> _findRecipient(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    final names = _hooks.messageRecipients?.call() ?? const <String>[];
    if (_hooks.sendMessage == null || names.isEmpty) {
      return _result(
        request,
        ActionStatus.failure,
        l10n.noOneToMessageVoice,
        reason: ActionReason.notAvailable,
      );
    }
    final spoken = request.parameter(ActionParameter.contactName);
    var matching = names;
    final friends = _hooks.messageFriends?.call() ?? const <String>[];
    if (spoken != null && _meansCaregivers(spoken)) {
      // "my caregiver": the caregivers only.
      matching = [for (final n in names) if (!friends.contains(n)) n];
      if (matching.isEmpty) {
        return _notFound(request, l10n.messageRecipientNotFoundVoice(spoken));
      }
    } else if (spoken != null && _meansFriends(spoken)) {
      matching = [for (final n in names) if (friends.contains(n)) n];
      if (matching.isEmpty) {
        return _notFound(request, l10n.messageRecipientNotFoundVoice(spoken));
      }
    } else if (spoken != null && !_meansEveryone(spoken)) {
      final query = spoken.toLowerCase().replaceFirst(RegExp(r'^my '), '');
      matching = [
        for (final n in names)
          if (n.toLowerCase().contains(query) ||
              query.contains(n.toLowerCase()))
            n,
      ];
      if (matching.isEmpty) {
        // "my daughter": a trusted contact with that relationship and the
        // same name as a linked caregiver.
        final match = _contacts.matchForCall(spoken);
        if (match.outcome == MatchOutcome.single) {
          final name = match.candidates.single.name.toLowerCase();
          matching = [
            for (final n in names)
              if (n.toLowerCase().contains(name) ||
                  name.contains(n.toLowerCase()))
                n,
          ];
        }
      }
      if (matching.isEmpty) {
        return _notFound(request, l10n.messageRecipientNotFoundVoice(spoken));
      }
    }
    // Everyone only when the user said so; otherwise ask who.
    if (matching.length == 1 || (spoken != null && _meansEveryone(spoken))) {
      return _sendAll(request, matching, l10n);
    }
    _choiceRequest = request;
    _recipientChoices = matching;
    return _result(
      request,
      ActionStatus.clarification,
      l10n.whoToMessageVoice,
      reason: ActionReason.multipleMatches,
      options: matching,
    );
  }

  static bool _meansEveryone(String spoken) => RegExp(
    r'\b(family|everyone|everybody|all|keluarga|semua)\b',
    caseSensitive: false,
  ).hasMatch(spoken);

  static bool _meansCaregivers(String spoken) => RegExp(
    r'\b(caregivers?|carers?|penjaga)\b',
    caseSensitive: false,
  ).hasMatch(spoken);

  static bool _meansFriends(String spoken) => RegExp(
    r'\b(friends?|kawan|rakan)\b',
    caseSensitive: false,
  ).hasMatch(spoken);

  Future<ActionResult> _send(
    ActionRequest request,
    String name,
    AppLocalizations l10n,
  ) => _sendAll(request, [name], l10n);

  Future<ActionResult> _sendAll(
    ActionRequest request,
    List<String> names,
    AppLocalizations l10n,
  ) async {
    final text = request.parameter(ActionParameter.messageText)!;
    final sent = <String>[];
    for (final name in names) {
      if (await _hooks.sendMessage!(name, text)) sent.add(name);
    }
    if (sent.isEmpty) {
      return _result(
        request,
        ActionStatus.failure,
        l10n.messageNotSentVoice,
        reason: ActionReason.executionFailed,
      );
    }
    return _result(
      request,
      ActionStatus.success,
      l10n.messageSentVoice(sent.join(', ')),
    );
  }

  ActionResult _notAvailable(ActionRequest request, AppLocalizations l10n) =>
      _result(
        request,
        ActionStatus.failure,
        l10n.commandFailed,
        reason: ActionReason.notAvailable,
      );

  // ---- Contacts ----------------------------------------------------------

  Future<ActionResult> _withContact(
    ActionRequest request,
    String name,
    AppLocalizations l10n,
    Future<ActionResult> Function(TrustedContact contact) onSingle,
  ) async {
    final match = _contacts.matchForCall(name);
    switch (match.outcome) {
      case MatchOutcome.single:
        return onSingle(match.candidates.single);
      case MatchOutcome.none:
        return _notFound(request, l10n.contactNotFound(name));
      case MatchOutcome.multiple:
        _choiceRequest = request;
        _contactChoices = match.candidates;
        return _result(
          request,
          ActionStatus.clarification,
          l10n.whichContact(name),
          reason: ActionReason.multipleMatches,
          options: [for (final c in match.candidates) c.name],
        );
    }
  }

  Future<ActionResult> _call(
    ActionRequest request,
    TrustedContact contact,
    AppLocalizations l10n,
  ) async {
    final opened = await _contacts.call(contact);
    return opened
        ? _result(
            request,
            ActionStatus.success,
            l10n.callingContact(contact.name),
          )
        : _result(
            request,
            ActionStatus.failure,
            l10n.callNotInApp(contact.name),
            reason: ActionReason.executionFailed,
          );
  }

  ActionResult _readContactName(
    ActionRequest request,
    TrustedContact contact,
    AppLocalizations l10n,
  ) {
    final text = l10n.contactNameSpeech(
      contact.name,
      contact.relationshipLabel,
    );
    _voice.speak(text, priority: SpeechPriority.message);
    return _result(request, ActionStatus.success, text);
  }

  // ---- Messages, notifications and reminders -----------------------------

  /// Reads the selected text. Look-up by id needs the message store of the
  /// chat feature, so an id alone is reported as not found.
  ActionResult _readText(
    ActionRequest request,
    String? selectedText,
    String notFoundMessage,
  ) {
    if (selectedText == null) return _notFound(request, notFoundMessage);
    _voice.speak(selectedText, priority: SpeechPriority.message);
    return _result(request, ActionStatus.success, selectedText);
  }

  ActionResult _findReminder(ActionRequest request, AppLocalizations l10n) {
    final all = _reminders.reminders.where((r) => r.isActive).toList();
    if (all.isEmpty) return _notFound(request, l10n.noRemindersFound);

    final id = request.parameter(ActionParameter.reminderId);
    final selected = request.parameter(ActionParameter.selectedReminder);
    if (id != null) {
      final reminder = all.where((r) => r.reminderId == id).firstOrNull;
      return reminder == null
          ? _notFound(request, l10n.reminderNamedNotFound(id))
          : _readReminder(request, reminder, l10n);
    }
    if (selected!.toLowerCase() == 'next') {
      final next = _reminders.nextUpcoming;
      return next == null
          ? _notFound(request, l10n.noRemindersFound)
          : _readReminder(request, next.reminder, l10n, at: next.scheduledAt);
    }
    final query = selected.toLowerCase();
    final matches = all
        .where((r) => r.title.toLowerCase().contains(query))
        .toList();
    if (matches.isEmpty) {
      return _notFound(request, l10n.reminderNamedNotFound(selected));
    }
    if (matches.length == 1) {
      return _readReminder(request, matches.single, l10n);
    }
    _choiceRequest = request;
    _reminderChoices = matches;
    return _result(
      request,
      ActionStatus.clarification,
      l10n.whichReminder,
      reason: ActionReason.multipleMatches,
      options: [for (final r in matches) r.title],
    );
  }

  ActionResult _readReminder(
    ActionRequest request,
    Reminder reminder,
    AppLocalizations l10n, {
    DateTime? at,
  }) {
    final time = DateFormat.jm(l10n.localeName)
        .format(at ?? reminder.startDateTime);
    final sentence = l10n.reminderSpeech(
      reminder.category.label(l10n),
      reminder.title,
      time,
    );
    final details = reminder.details?.trim();
    final text = details == null || details.isEmpty
        ? sentence
        : '$sentence $details';
    _voice.speak(text, priority: SpeechPriority.reminder);
    return _result(request, ActionStatus.success, text);
  }

  /// Recognised reminder details; anything invalid is left for the user to
  /// fill in on the form.
  ReminderDraft _draftFrom(ActionRequest request) {
    final time = RegExp(r'^(\d{1,2}):(\d{2})$')
        .firstMatch(request.parameter(ActionParameter.time) ?? '');
    final hour = int.tryParse(time?.group(1) ?? '');
    final minute = int.tryParse(time?.group(2) ?? '');
    final validTime =
        hour != null && minute != null && hour < 24 && minute < 60;
    T? byName<T extends Enum>(List<T> values, String parameter) {
      final name = request.parameter(parameter);
      return values.where((v) => v.name == name).firstOrNull;
    }

    final category = byName(ReminderCategory.values, ActionParameter.category);
    final date = DateTime.tryParse(
      request.parameter(ActionParameter.date) ?? '',
    );
    return ReminderDraft(
      title: request.parameter(ActionParameter.title),
      category: category,
      // Not said: an appointment, or anything on a given day, happens
      // once (not every day, the form's default for routine tasks).
      recurrence:
          byName(ReminderRecurrence.values, ActionParameter.recurrence) ??
          (category == ReminderCategory.appointment || date != null
              ? ReminderRecurrence.once
              : null),
      date: date,
      hour: validTime ? hour : null,
      minute: validTime ? minute : null,
    );
  }

  // ---- Emergency ---------------------------------------------------------

  Future<ActionResult> _confirmAndTriggerEmergency(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    if (_emergency.phase != EmergencyPhase.idle) {
      return _result(
        request,
        ActionStatus.success,
        l10n.emergencyAlreadyActive,
      );
    }
    if (_confirmedInChat) {
      await _emergency.triggerVoiceEmergency();
      return _result(
        request,
        ActionStatus.success,
        l10n.emergencyActivatedMessage,
      );
    }
    final answer = _emergencyAnswer = Completer<bool>();
    _confirmationTimer = Timer(
      emergencyConfirmationTimeout,
      () => confirmEmergency(false),
    );
    _isBusy = false;
    notifyListeners();
    _voice.speak(
      l10n.emergencyConfirmQuestion,
      priority: SpeechPriority.emergency,
    );

    final confirmed = await answer.future;
    _confirmationTimer?.cancel();
    _emergencyAnswer = null;
    if (!confirmed) {
      return _result(
        request,
        ActionStatus.cancelled,
        l10n.emergencyRequestCancelled,
        reason: ActionReason.notConfirmed,
      );
    }
    await _emergency.triggerVoiceEmergency();
    return _result(
      request,
      ActionStatus.success,
      l10n.emergencyActivatedMessage,
    );
  }

  // ---- Safe Zone ---------------------------------------------------------

  Future<ActionResult> _checkSafeZone(
    ActionRequest request,
    AppLocalizations l10n,
  ) async {
    final zone = _safeZone.zone;
    if (zone == null) {
      return _result(
        request,
        ActionStatus.failure,
        l10n.noSafeZoneSetUp,
        reason: ActionReason.notAvailable,
      );
    }
    await _safeZone.checkNow();
    final problem = _safeZone.problem;
    if (problem != null) {
      return _result(
        request,
        ActionStatus.failure,
        problem.message(l10n),
        reason: ActionReason.notAvailable,
      );
    }
    final status = switch (_safeZone.status) {
      SafeZoneStatus.inside => l10n.statusInside(zone.name),
      SafeZoneStatus.leaving => l10n.statusLeaving(zone.name),
      SafeZoneStatus.outsideAlerted => l10n.statusOutside(zone.name),
      SafeZoneStatus.unknown => l10n.statusWaiting,
    };
    return _result(request, ActionStatus.success, status);
  }

  // ---- Helpers -----------------------------------------------------------

  ActionResult _invalid(ActionRequest request, ActionValidation validation) {
    final l10n = _strings();
    switch (validation.issue!) {
      case ValidationIssue.unsupportedAction:
        return _result(
          request,
          ActionStatus.failure,
          l10n.commandUnsupported,
          reason: ActionReason.unsupportedAction,
        );
      case ValidationIssue.missingParameter:
      case ValidationIssue.invalidParameter:
        final question = switch (request.action!) {
          ActionCode.callContact => l10n.askWhoToCall,
          ActionCode.readContactName => l10n.askWhichContactName,
          ActionCode.readMessage => l10n.askWhichMessage,
          ActionCode.readNotification => l10n.askWhichNotification,
          ActionCode.readReminder => l10n.askWhichReminder,
          ActionCode.setSpeechRate => l10n.askSpeechRate,
          ActionCode.logHealthReading => l10n.askHealthReadingVoice,
          ActionCode.logSleep => l10n.askSleepHoursVoice,
          ActionCode.sendMessage => l10n.askMessageTextVoice,
          _ => null,
        };
        if (request.action == ActionCode.setSpeechRate) {
          _choiceRequest = request;
        }
        final reason = validation.issue == ValidationIssue.missingParameter
            ? ActionReason.missingParameter
            : ActionReason.invalidParameter;
        return question == null
            ? _result(
                request,
                ActionStatus.failure,
                l10n.commandIncomplete,
                reason: reason,
              )
            : _result(
                request,
                ActionStatus.clarification,
                question,
                reason: reason,
                options: request.action == ActionCode.setSpeechRate
                    ? [
                        l10n.speechRateSlow,
                        l10n.speechRateNormal,
                        l10n.speechRateFast,
                      ]
                    : const [],
              );
    }
  }

  ActionResult _open(
    ActionRequest request,
    CommandDestination destination,
    String message,
  ) {
    _destination = destination;
    return _result(request, ActionStatus.success, message);
  }

  ActionResult _notFound(ActionRequest request, String message) => _result(
    request,
    ActionStatus.failure,
    message,
    reason: ActionReason.notFound,
  );

  ActionResult _result(
    ActionRequest request,
    ActionStatus status,
    String message, {
    ActionReason? reason,
    List<String> options = const [],
  }) => ActionResult(
    requestId: request.requestId,
    actionName: request.actionName,
    status: status,
    reason: reason,
    message: message,
    options: options,
  );

  void _clearChoices() {
    _choiceRequest = null;
    _contactChoices = const [];
    _reminderChoices = const [];
    _dueChoices = const [];
    _recipientChoices = const [];
  }

  static bool? _yesOrNo(String text) {
    final words = text.toLowerCase().split(RegExp(r'[^a-z]+')).toSet();
    if (words.intersection({'yes', 'ya', 'yeah', 'confirm', 'ok'}).isNotEmpty) {
      return true;
    }
    if (words.intersection({
      'no',
      'tidak',
      'tak',
      'cancel',
      'batal',
    }).isNotEmpty) {
      return false;
    }
    return null;
  }

  @override
  void dispose() {
    _confirmationTimer?.cancel();
    confirmEmergency(false);
    super.dispose();
  }
}
