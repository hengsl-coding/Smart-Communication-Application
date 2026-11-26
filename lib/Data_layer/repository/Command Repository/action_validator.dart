import '../Health Repository/health_reading.dart';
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
    ActionCode.logHealthReading: [
      [ActionParameter.readingType],
      [ActionParameter.value],
    ],
    ActionCode.logSleep: [
      [ActionParameter.hours],
    ],
    ActionCode.sendMessage: [
      [ActionParameter.messageText],
    ],
  };

  /// The reading in a LOG_HEALTH_READING request, or `null` when its type
  /// is unknown or a number is missing or not humanly possible (a
  /// misheard "1300" is never saved).
  static (HealthType, double, double?)? readingOf(ActionRequest request) {
    final type = HealthType.values
        .where((t) => t.name == request.parameter(ActionParameter.readingType))
        .firstOrNull;
    final value = _number(request.parameter(ActionParameter.value));
    final value2 = _number(request.parameter(ActionParameter.value2));
    if (type == null || value == null) return null;
    final second = type == HealthType.bloodPressure ? value2 : null;
    return isPlausibleReading(type, value, second)
        ? (type, value, second)
        : null;
  }

  /// Hours of sleep in a LOG_SLEEP request (more than 0, at most 16).
  static double? sleepHoursOf(ActionRequest request) {
    final hours = _number(request.parameter(ActionParameter.hours));
    return hours == null || hours <= 0 || hours > 16 ? null : hours;
  }

  /// "130", "6.5" or "6,5".
  static double? _number(String? text) =>
      text == null ? null : double.tryParse(text.replaceAll(',', '.'));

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
    if (action == ActionCode.logHealthReading && readingOf(request) == null) {
      return const ActionValidation._(ValidationIssue.invalidParameter, [
        ActionParameter.readingType,
        ActionParameter.value,
      ]);
    }
    if (action == ActionCode.logSleep && sleepHoursOf(request) == null) {
      return const ActionValidation._(ValidationIssue.invalidParameter, [
        ActionParameter.hours,
      ]);
    }
    return ActionValidation.valid;
  }
}
