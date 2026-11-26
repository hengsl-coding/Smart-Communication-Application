import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/repository/Feedback Repository/complaint_detector.dart';
import '../../../Data_layer/service/AI Assistant Service/ai_assistant.dart';
import '../../../External_services/Gemini/gemini.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
import '../../../Data_layer/repository/Command Repository/action_validator.dart';
import '../../../Data_layer/repository/Intent Repository/intent_rules.dart';
import '../../../l10n/app_localizations.dart';
import '../Chatbot ViewModel/chatbot_viewmodel.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import '../Voice Command ViewModel/voice_command_viewmodel.dart';

enum CommandTurnState { waiting, running, done, cancelled }

/// One task in the AI Assistant chat: what was asked, the confirmation,
/// and the result once it ran.
class CommandTurn {
  CommandTurn({required this.command, required this.at, this.contactName});

  final PendingCommand command;
  final DateTime at;

  /// The matched contact for a call ("Mei Ling" for "my daughter").
  final String? contactName;
  CommandTurnState state = CommandTurnState.waiting;
  ActionResult? result;

  /// Choices to pick from (several matching contacts or reminders).
  List<String> get options =>
      result?.status == ActionStatus.clarification ? result!.options : const [];
}

/// The AI Assistant: one chat for both talking and asking for tasks.
///
/// Every message is first checked for a task. With Gemini (when set up
/// and switched on) free speech is understood, several tasks in one
/// sentence become several tasks, and conversation gets Gemini's reply;
/// without it, or when Gemini cannot be reached, the on-device intent
/// rules and response templates answer as before. An SOS found by the
/// rules never waits for Gemini.
///
/// A task is shown with Yes / Cancel and runs only after Yes, so a feeling
/// is never acted on as a command; anything else goes to the well-being
/// chatbot (FR3.x), whose safeguards come before Gemini's reply.
class AssistantViewModel extends ChangeNotifier {
  AssistantViewModel({
    required this._chatbot,
    required this._commands,
    required this._voice,
    required this._strings,
    this._clock = DateTime.now,
    this._ai,
    this._aiContext,
    this._settings,
    this._userId,
  }) {
    _chatbot.addListener(notifyListeners);
    _commands.addListener(notifyListeners);
  }

  final ChatbotViewModel _chatbot;
  final VoiceCommandViewModel _commands;
  final VoiceAssistanceViewModel _voice;
  final AppLocalizations Function() _strings;
  final DateTime Function() _clock;

  /// Gemini; `null` or not configured: the on-device rules only.
  final AiAssistantService? _ai;

  /// Keeps the user's "Smarter assistant (Gemini)" choice.
  final SettingsRepository? _settings;
  final String? Function()? _userId;

  /// What Gemini is told about the user (names, reminder titles).
  final AiAssistantContext Function()? _aiContext;

  /// Whether the last message was understood by Gemini (for testing).
  bool _lastByAi = false;
  bool get lastByAi => _lastByAi;

  /// Gemini is set up in this build (a key was given).
  bool get aiAvailable => (_ai?.isAvailable ?? false) && _aiContext != null;

  /// The user's choice: on unless switched off.
  bool get aiEnabled {
    final userId = _userId?.call();
    final settings = _settings;
    return userId == null ||
        settings == null ||
        settings.isAiAssistantEnabled(userId);
  }

  Future<void> setAiEnabled(bool on) async {
    final userId = _userId?.call();
    if (userId == null) return;
    await _settings?.setAiAssistantEnabled(userId, on);
    notifyListeners();
  }

  bool get usesAi => aiAvailable && aiEnabled;

  final List<CommandTurn> _turns = [];
  bool _recognising = false;

  /// Tasks asked in this chat (newest last). They are not stored; what ran
  /// is in the command log.
  List<CommandTurn> get turns => List.unmodifiable(_turns);

  bool get isBusy => _recognising || _chatbot.isBusy || _commands.isBusy;

  /// Handles a typed or spoken message: a task waits for confirmation,
  /// anything else is answered by the chatbot.
  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || isBusy) return;
    _recognising = true;
    notifyListeners();
    final PendingCommand? command;
    AiAssistantTurn? ai;
    var aiCommands = const <PendingCommand>[];
    try {
      command = await _commands.recognise(message);
      final ruleEmergency = command?.action == ActionCode.triggerEmergency;
      // A short cry for help ("help!", "tolong", "SOS") never waits for
      // the network. A longer sentence the rules took for an emergency
      // ("tolong call anak saya...": "tolong" is also "please") gets a
      // quick second opinion from Gemini, at most [emergencyCheckLimit].
      // Cross-checked on the phone first: one clear task the rules are
      // sure of ("call my daughter") is done at once, without Gemini.
      final clearTask =
          command != null && !ruleEmergency && _isClearTask(message, command);
      final askAi =
          usesAi &&
          !clearTask &&
          (!ruleEmergency || _wordCount(message) > shortCryWords);
      if (askAi) {
        try {
          final asked = _ai!.interpret(message, _contextWith(_aiContext!()));
          // Never a long wait: a possible emergency, then a task the
          // rules also found, then a chat, each with its own limit.
          ai = await asked.timeout(
            ruleEmergency
                ? emergencyCheckLimit
                : command != null
                ? taskCheckLimit
                : chatLimit,
          );
          // Gemini also sees an emergency or distress: the SOS stands.
          if (ruleEmergency &&
              (ai.distress ||
                  ai.actions.isEmpty ||
                  ai.actions.any(
                    (a) => a.action == ActionCode.triggerEmergency.wireName,
                  ))) {
            ai = null;
          } else {
            aiCommands = [
              for (final a in ai.actions)
                ?await _commands.commandFromAi(message, a.action, a.parameters),
            ];
          }
        } on GeminiException catch (e) {
          debugPrint('Assistant falls back to the rules: $e');
          ai = null;
        } on TimeoutException {
          // Too slow: the rules' task (or the SOS question), or the
          // chatbot's own reply.
          debugPrint('Gemini too slow: the assistant answers on the phone');
          ai = null;
        }
      }
    } finally {
      _recognising = false;
    }
    _lastByAi = ai != null;
    if (ai != null) {
      if (aiCommands.isEmpty) {
        notifyListeners();
        await _chatbot.send(
          message,
          aiReply: ai.reply,
          aiDistress: ai.distress,
        );
        return;
      }
      final newTurns = [
        for (final c in aiCommands)
          CommandTurn(
            command: c,
            at: _clock(),
            contactName: _commands.contactNameFor(c),
          ),
      ];
      _turns.addAll(newTurns);
      notifyListeners();
      _voice.speak(newTurns.map(questionFor).join(' '));
      return;
    }
    // A complaint about the app or the assistant ("this app sucks"):
    // offer the feedback form, unless the person sounds in distress.
    if (command?.action != ActionCode.triggerEmergency &&
        ComplaintDetector.isComplaint(message) &&
        !_chatbot.soundsDistressed(message)) {
      final feedback = await _commands.commandFromAi(
        message,
        AssistantAction.openFeedback,
        const {},
        recognisedBy: 'rules',
      );
      if (feedback != null) {
        final turn = CommandTurn(command: feedback, at: _clock());
        _turns.add(turn);
        notifyListeners();
        _voice.speak(questionFor(turn));
        return;
      }
    }
    if (command == null) {
      notifyListeners();
      await _chatbot.send(message);
      return;
    }
    final turn = CommandTurn(
      command: command,
      at: _clock(),
      contactName: _commands.contactNameFor(command),
    );
    _turns.add(turn);
    notifyListeners();
    _voice.speak(questionFor(turn));
  }

  /// A message of at most this many words that the rules take for an
  /// emergency shows the SOS question at once.
  static const int shortCryWords = 4;

  /// Longest wait for Gemini's second opinion on a possible emergency.
  static const Duration emergencyCheckLimit = Duration(seconds: 4);

  /// Longest wait for Gemini when the rules also found a task (several
  /// tasks in one sentence): the rules' task is used after that.
  static const Duration taskCheckLimit = Duration(seconds: 6);

  /// Longest wait for Gemini's chat reply: the chatbot answers after that.
  static const Duration chatLimit = Duration(seconds: 15);

  /// How sure the rules must be to do a task without asking Gemini.
  static const double clearTaskConfidence = 0.75;

  /// Words that join two tasks ("call Mei Ling and remind me..."):
  /// Gemini reads those, as the rules find only one.
  static final RegExp _joiner = RegExp(
    r'\b(and|then|also|after that|dan|lepas tu|kemudian|selepas itu)\b|,',
    caseSensitive: false,
  );

  /// Words that ask for something to be done (English and Malay).
  static final RegExp _asksForTask = RegExp(
    r'\b(call|phone|ring|remind|set|add|open|show|read|tell|turn|switch|start|stop|check|send|message|please|can you|could you|help me|i want|telefon|panggil|hubungi|ingatkan|tetapkan|tambah|buka|tunjuk|baca|beritahu|hidupkan|matikan|tolong|boleh|nak|mahu)\b',
    caseSensitive: false,
  );

  /// A statement about something going wrong, not a request ("it never
  /// rings", "tak bunyi").
  static final RegExp _negative = RegExp(
    r"\b(never|not|don't|doesn't|didn't|won't|can't|cannot|isn't|wasn't|no longer|tak|tidak|takde|tiada|bukan)\b",
    caseSensitive: false,
  );

  /// One task the rules are sure of, said on its own; a call names exactly
  /// one contact ("call her" needs the conversation, so Gemini).
  /// A complaint ("the reminder never rings") or an upset message is
  /// never one: Gemini reads those (the feedback form, or comfort).
  bool _isClearTask(String message, PendingCommand command) =>
      command.intent.confidence >= clearTaskConfidence &&
      !_joiner.hasMatch(message) &&
      _asksForTask.hasMatch(message) &&
      !_negative.hasMatch(message) &&
      !ComplaintDetector.isComplaint(message) &&
      !_chatbot.soundsDistressed(message) &&
      (command.action != ActionCode.callContact ||
          _commands.namesOneContact(command));

  static int _wordCount(String text) =>
      text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  /// [base] with the latest chat turns added, so Gemini can follow the
  /// conversation ("call her" after talking about Mei Ling).
  AiAssistantContext _contextWith(AiAssistantContext base) {
    final recent = _chatbot.messages.reversed.take(3).toList().reversed;
    return AiAssistantContext(
      now: base.now,
      languageCode: base.languageCode,
      name: base.name,
      contacts: base.contacts,
      reminders: base.reminders,
      history: [
        ...base.history,
        for (final r in recent) ...[
          ('user', r.userMessage),
          ('assistant', r.reply.text),
        ],
      ],
    );
  }

  /// Runs a task after Yes. Returns the screen to open, if any.
  Future<CommandDestination?> confirm(CommandTurn turn) async {
    if (turn.state != CommandTurnState.waiting) return null;
    turn.state = CommandTurnState.running;
    notifyListeners();
    turn.result = await _commands.runConfirmed(turn.command);
    turn.state = CommandTurnState.done;
    notifyListeners();
    return _commands.takeDestination();
  }

  void cancel(CommandTurn turn) {
    if (turn.state != CommandTurnState.waiting) return;
    turn.state = CommandTurnState.cancelled;
    notifyListeners();
  }

  /// Picks option [index] of a task that needed a choice.
  Future<CommandDestination?> choose(CommandTurn turn, int index) async {
    if (turn.options.isEmpty || _commands.isBusy) return null;
    final result = await _commands.chooseOption(index);
    if (result != null) turn.result = result;
    notifyListeners();
    return _commands.takeDestination();
  }

  /// Clears this chat's tasks (with "Clear conversation").
  void clearTurns() {
    _turns.clear();
    notifyListeners();
  }

  /// The confirmation question for [turn], e.g. "Call Mei Ling?".
  String questionFor(CommandTurn turn) =>
      confirmQuestion(_strings(), turn.command, contactName: turn.contactName);

  /// The confirmation question for [command]; [contactName] is the matched
  /// contact, when known.
  static String confirmQuestion(
    AppLocalizations l10n,
    PendingCommand command, {
    String? contactName,
  }) {
    String? param(String name) {
      final value = command.request.parameter(name)?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    final name = contactName ?? param(ActionParameter.contactName);
    final title = param(ActionParameter.title);
    final reading = ActionValidator.readingOf(command.request);
    final hours = ActionValidator.sleepHoursOf(command.request);
    final text = param(ActionParameter.messageText);
    return switch (command.action) {
      ActionCode.callContact =>
        name == null ? l10n.confirmCallSomeone : l10n.confirmCall(name),
      ActionCode.createReminder =>
        title == null
            ? l10n.confirmCreateReminder
            : l10n.confirmCreateReminderTitled(title),
      ActionCode.readReminder => l10n.confirmReadReminder,
      ActionCode.openReminders => l10n.confirmOpenReminders,
      ActionCode.openContacts => l10n.confirmOpenContacts,
      ActionCode.readContactName => l10n.confirmReadContactName,
      ActionCode.triggerEmergency => l10n.confirmEmergency,
      ActionCode.checkSafeZone => l10n.confirmCheckSafeZone,
      ActionCode.openSafeZone => l10n.confirmOpenSafeZone,
      ActionCode.setSpeechRate => l10n.confirmSpeechRate,
      ActionCode.readMessage => l10n.confirmReadMessage,
      ActionCode.readNotification => l10n.confirmReadNotification,
      ActionCode.stopSpeaking => l10n.confirmStopSpeaking,
      ActionCode.replaySpeech => l10n.confirmReplay,
      ActionCode.scamWarning => l10n.confirmDoIt,
      ActionCode.logHealthReading => switch (reading) {
        (final type, final value, final value2) => l10n.confirmLogReading(
          VoiceCommandViewModel.readingLabel(l10n, type),
          VoiceCommandViewModel.readingValue(type, value, value2),
        ),
        null => l10n.confirmLogReadingPlain,
      },
      ActionCode.logSleep =>
        hours == null
            ? l10n.confirmLogSleepPlain
            : l10n.confirmLogSleep(
                hours == hours.roundToDouble()
                    ? '${hours.round()}'
                    : hours.toStringAsFixed(1),
              ),
      ActionCode.readHealthSummary => l10n.confirmHealthSummary,
      ActionCode.openHealth => l10n.confirmOpenHealth,
      ActionCode.dailyCheckIn => l10n.confirmCheckIn,
      ActionCode.markReminderDone => l10n.confirmReminderDone,
      ActionCode.readDailyPlan => l10n.confirmDailyPlan,
      ActionCode.cancelEmergency => l10n.confirmCancelEmergency,
      ActionCode.sendMessage =>
        text == null
            ? l10n.confirmSendMessagePlain
            : name == null
            ? l10n.confirmSendMessage(text)
            : l10n.confirmSendMessageTo(text, name),
      null => switch (command.request.actionName) {
        AssistantAction.checkScamMessage => l10n.confirmScamCheck,
        AssistantAction.openProfileSetting => l10n.confirmProfile,
        AssistantAction.wakeWordOn => l10n.confirmWakeWordOn,
        AssistantAction.wakeWordOff => l10n.confirmWakeWordOff,
        AssistantAction.openFeedback => l10n.confirmFeedback,
        _ => l10n.confirmDoIt,
      },
    };
  }

  @override
  void dispose() {
    _chatbot.removeListener(notifyListeners);
    _commands.removeListener(notifyListeners);
    super.dispose();
  }
}
