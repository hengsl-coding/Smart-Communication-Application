import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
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
      result?.status == ActionStatus.clarification
          ? result!.options
          : const [];
}

/// The AI Assistant: one chat for both talking and asking for tasks.
///
/// Every message is first checked for a task (intent recognition, as the
/// voice assistant did). A task is shown with Yes / Cancel and runs only
/// after Yes, so a feeling is never acted on as a command; anything else
/// goes to the well-being chatbot (FR3.x) with its safeguards.
class AssistantViewModel extends ChangeNotifier {
  AssistantViewModel({
    required this._chatbot,
    required this._commands,
    required this._voice,
    required this._strings,
    this._clock = DateTime.now,
  }) {
    _chatbot.addListener(notifyListeners);
    _commands.addListener(notifyListeners);
  }

  final ChatbotViewModel _chatbot;
  final VoiceCommandViewModel _commands;
  final VoiceAssistanceViewModel _voice;
  final AppLocalizations Function() _strings;
  final DateTime Function() _clock;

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
    try {
      command = await _commands.recognise(message);
    } finally {
      _recognising = false;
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
      null => switch (command.request.actionName) {
        AssistantAction.checkScamMessage => l10n.confirmScamCheck,
        AssistantAction.openProfileSetting => l10n.confirmProfile,
        AssistantAction.wakeWordOn => l10n.confirmWakeWordOn,
        AssistantAction.wakeWordOff => l10n.confirmWakeWordOff,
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
