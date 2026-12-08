import '../../../External_services/Call Screening/call_screening.dart';

export '../../../External_services/Call Screening/call_screening.dart'
    show CallScreeningStatus, WarnedCall;

/// Warnings for possible scam calls (Android's call screening role).
class CallScreeningService {
  CallScreeningService(this._external);

  final CallScreeningExternal _external;

  Future<CallScreeningStatus> status() => _external.status();

  Future<bool> requestRole() => _external.requestRole();

  /// Turns the warnings on or off, with the trusted and blocked numbers
  /// and the warning texts.
  Future<void> configure({
    required bool enabled,
    required List<String> trusted,
    required List<String> blocked,
    required Map<String, String> texts,
  }) => _external.configure(
    enabled: enabled,
    trusted: trusted,
    blocked: blocked,
    texts: texts,
  );

  /// Warned calls, newest first.
  Future<List<WarnedCall>> recent() => _external.recent();

  Future<void> clearRecent() => _external.clearRecent();
}
