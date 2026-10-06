import 'action_request.dart';

/// Why a request cannot be executed as received (FR6.2).
enum ValidationIssue { unsupportedAction, missingParameter, invalidParameter }

class ActionValidation {
  const ActionValidation._(this.issue, [this.parameters = const []]);

  static const ActionValidation valid = ActionValidation._(null);

  final ValidationIssue? issue;

  /// The missing or invalid parameter names; alternatives such as
  /// `contactName` / `contactId` are listed together.
  final List<String> parameters;

  bool get isValid => issue == null;
}

/// Checks a request against the agreed action codes and required
/// parameters of Table 3.1.6.1 before anything is executed.
abstract final class ActionValidator {
  static const Set<String> speechRates = {'slow', 'normal', 'fast'};
  static const Set<String> riskLevels = {'low', 'medium', 'high'};

  /// For each action, groups of parameters where at least one of each
  /// group must be present.
  static const Map<ActionCode, List<List<String>>> requiredParameters = {
    ActionCode.callContact: [
      [ActionParameter.contactName],
    ],
    ActionCode.readMessage: [
      [ActionParameter.messageId, ActionParameter.selectedMessage],
    ],
    ActionCode.readNotification: [
      [ActionParameter.notificationId, ActionParameter.selectedNotification],
    ],
    ActionCode.readContactName: [
      [ActionParameter.contactName, ActionParameter.contactId],
    ],
    ActionCode.readReminder: [
      [ActionParameter.reminderId, ActionParameter.selectedReminder],
    ],
    ActionCode.setSpeechRate: [
      [ActionParameter.speechRate],
    ],
    ActionCode.scamWarning: [
      [ActionParameter.warningText],
      [ActionParameter.riskLevel],
    ],
  };

  static ActionValidation validate(ActionRequest request) {
    final action = request.action;
    if (action == null) {
      return const ActionValidation._(ValidationIssue.unsupportedAction);
    }
    for (final group in requiredParameters[action] ?? const <List<String>>[]) {
      if (group.every((name) => request.parameter(name) == null)) {
        return ActionValidation._(ValidationIssue.missingParameter, group);
      }
    }
    final rate = request.parameter(ActionParameter.speechRate);
    if (action == ActionCode.setSpeechRate &&
        !speechRates.contains(rate!.toLowerCase())) {
      return const ActionValidation._(ValidationIssue.invalidParameter, [
        ActionParameter.speechRate,
      ]);
    }
    final risk = request.parameter(ActionParameter.riskLevel);
    if (action == ActionCode.scamWarning &&
        !riskLevels.contains(risk!.toLowerCase())) {
      return const ActionValidation._(ValidationIssue.invalidParameter, [
        ActionParameter.riskLevel,
      ]);
    }
    return ActionValidation.valid;
  }
}
