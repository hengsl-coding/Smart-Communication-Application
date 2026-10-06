enum OccurrenceStatus { pending, taken, completed, snoozed }

/// `ReminderOccurrence` entity (Chapter 4): the outcome of one activation of
/// a reminder. Taken / Completed / Snoozed update the occurrence, never the
/// recurring reminder, so medication history is preserved.
class ReminderOccurrence {
  const ReminderOccurrence({
    required this.occurrenceId,
    required this.reminderId,
    required this.elderlyUserId,
    required this.scheduledAt,
    required this.status,
    this.actedAt,
    this.snoozedUntil,
  });

  /// Deterministic id, so the same activation is never recorded twice.
  static String idFor(String reminderId, DateTime scheduledAt) =>
      '$reminderId@${scheduledAt.millisecondsSinceEpoch}';

  final String occurrenceId;
  final String reminderId;
  final String elderlyUserId;
  final DateTime scheduledAt;
  final OccurrenceStatus status;
  final DateTime? actedAt;
  final DateTime? snoozedUntil;

  bool get isDone =>
      status == OccurrenceStatus.taken || status == OccurrenceStatus.completed;

  Map<String, dynamic> toMap() => {
    'occurrenceId': occurrenceId,
    'reminderId': reminderId,
    'elderlyUserId': elderlyUserId,
    'scheduledAt': scheduledAt.toIso8601String(),
    'status': status.name,
    'actedAt': actedAt?.toIso8601String(),
    'snoozedUntil': snoozedUntil?.toIso8601String(),
  };

  factory ReminderOccurrence.fromMap(Map<String, dynamic> map) =>
      ReminderOccurrence(
        occurrenceId: map['occurrenceId'] as String,
        reminderId: map['reminderId'] as String,
        elderlyUserId: map['elderlyUserId'] as String,
        scheduledAt: DateTime.parse(map['scheduledAt'] as String),
        status: OccurrenceStatus.values.byName(map['status'] as String),
        actedAt: _parseOrNull(map['actedAt']),
        snoozedUntil: _parseOrNull(map['snoozedUntil']),
      );

  static DateTime? _parseOrNull(Object? value) =>
      value == null ? null : DateTime.parse(value as String);
}
