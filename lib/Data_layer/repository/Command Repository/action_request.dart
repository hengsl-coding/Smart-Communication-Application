/// Cross-subsystem action codes agreed with the AI-Based Speech and Intent
/// Recognition Subsystem (Chapter 3, Table 3.1.6.1). [wireName] is the exact
/// code exchanged between the subsystems.
enum ActionCode {
  callContact('CALL_CONTACT'),
  openContacts('OPEN_CONTACTS'),
  readMessage('READ_MESSAGE'),
  readNotification('READ_NOTIFICATION'),
  readContactName('READ_CONTACT_NAME'),
  createReminder('CREATE_REMINDER'),
  readReminder('READ_REMINDER'),
  openReminders('OPEN_REMINDERS'),
  triggerEmergency('TRIGGER_EMERGENCY'),
  checkSafeZone('CHECK_SAFE_ZONE'),
  openSafeZone('OPEN_SAFE_ZONE'),
  stopSpeaking('STOP_SPEAKING'),
  replaySpeech('REPLAY_SPEECH'),
  setSpeechRate('SET_SPEECH_RATE'),
  scamWarning('SCAM_WARNING'),

  // Added so the assistant can work in every module (Siah Soon Kang).
  logHealthReading('LOG_HEALTH_READING'),
  logSleep('LOG_SLEEP'),
  readHealthSummary('READ_HEALTH_SUMMARY'),
  openHealth('OPEN_HEALTH'),
  dailyCheckIn('DAILY_CHECK_IN'),
  markReminderDone('MARK_REMINDER_DONE'),
  readDailyPlan('READ_DAILY_PLAN'),
  cancelEmergency('CANCEL_EMERGENCY'),
  sendMessage('SEND_MESSAGE');

  const ActionCode(this.wireName);

  final String wireName;

  static ActionCode? fromWireName(String? name) {
    for (final code in values) {
      if (code.wireName == name) return code;
    }
    return null;
  }
}

/// Parameter names from Table 3.1.6.1.
abstract final class ActionParameter {
  static const contactName = 'contactName';
  static const contactId = 'contactId';
  static const messageId = 'messageId';
  static const selectedMessage = 'selectedMessage';
  static const notificationId = 'notificationId';
  static const selectedNotification = 'selectedNotification';
  static const reminderId = 'reminderId';
  static const selectedReminder = 'selectedReminder';
  static const speechRate = 'speechRate';
  static const warningText = 'warningText';
  static const riskLevel = 'riskLevel';

  /// Optional suspicious content read after a scam warning.
  static const suspiciousContent = 'suspiciousContent';

  /// Optional recognised reminder details for CREATE_REMINDER.
  static const title = 'title';
  static const category = 'category';
  static const date = 'date';
  static const time = 'time';
  static const recurrence = 'recurrence';

  /// LOG_HEALTH_READING: bloodPressure, bloodSugar, heartRate, weight or
  /// bloodOxygen; value (systolic for blood pressure) and value2
  /// (diastolic), as numbers.
  static const readingType = 'readingType';
  static const value = 'value';
  static const value2 = 'value2';

  /// LOG_SLEEP: hours slept last night, e.g. "7" or "6.5".
  static const hours = 'hours';

  /// SEND_MESSAGE: what to send (contactName optional: everyone linked).
  static const messageText = 'messageText';
}

/// One recognised action received from the AI subsystem (FR6.1).
///
/// Wire format (JSON):
/// ```json
/// {"requestId": "r-1", "action": "CALL_CONTACT",
///  "parameters": {"contactName": "daughter"}, "languageCode": "en"}
/// ```
class ActionRequest {
  const ActionRequest({
    required this.requestId,
    required this.actionName,
    this.parameters = const {},
    this.languageCode,
  });

  factory ActionRequest.fromJson(Map<String, dynamic> json) {
    final rawParameters = json['parameters'];
    return ActionRequest(
      requestId: json['requestId']?.toString() ?? '',
      actionName: json['action']?.toString() ?? '',
      parameters: {
        if (rawParameters is Map)
          for (final entry in rawParameters.entries)
            if (entry.value != null)
              entry.key.toString(): entry.value.toString(),
      },
      languageCode: json['languageCode']?.toString(),
    );
  }

  final String requestId;

  /// The code as received, kept so unsupported codes can be reported back.
  final String actionName;
  final Map<String, String> parameters;
  final String? languageCode;

  /// `null` when the action is not supported (FR6.2).
  ActionCode? get action => ActionCode.fromWireName(actionName);

  /// The trimmed parameter, or `null` when missing or blank.
  String? parameter(String name) {
    final value = parameters[name]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Map<String, dynamic> toJson() => {
    'requestId': requestId,
    'action': actionName,
    'parameters': parameters,
    if (languageCode != null) 'languageCode': languageCode,
  };
}
