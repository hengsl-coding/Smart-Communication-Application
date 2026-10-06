/// The four outcomes returned to the AI subsystem (Chapter 3 §3.1.6).
enum ActionStatus { success, failure, cancelled, clarification }

/// Machine-readable reason, so the AI subsystem can react without parsing
/// the localised [ActionResult.message].
enum ActionReason {
  unsupportedAction,
  missingParameter,
  invalidParameter,
  notFound,
  multipleMatches,
  notAvailable,
  executionFailed,
  notConfirmed,
}

/// Result of one action, returned to the AI subsystem (FR6.5) and shown or
/// spoken to the elderly user (FR6.6).
///
/// Wire format (JSON):
/// ```json
/// {"requestId": "r-1", "action": "CALL_CONTACT", "status": "clarification",
///  "reason": "multipleMatches", "message": "Which contact ...?",
///  "options": ["Mei Ling", "Mei Hua"]}
/// ```
class ActionResult {
  const ActionResult({
    required this.requestId,
    required this.actionName,
    required this.status,
    required this.message,
    this.reason,
    this.options = const [],
  });

  final String requestId;
  final String actionName;
  final ActionStatus status;
  final ActionReason? reason;

  /// Localised text in the user's language.
  final String message;

  /// Choices offered when [status] is [ActionStatus.clarification].
  final List<String> options;

  bool get isSuccess => status == ActionStatus.success;

  Map<String, dynamic> toJson() => {
    'requestId': requestId,
    'action': actionName,
    'status': status.name,
    if (reason != null) 'reason': reason!.name,
    'message': message,
    if (options.isNotEmpty) 'options': options,
  };
}
