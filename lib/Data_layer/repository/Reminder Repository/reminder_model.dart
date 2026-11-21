enum ReminderCategory { medication, appointment, dailyTask }

enum ReminderRecurrence { once, daily, weekly }

/// `Reminder` entity (Chapter 4, Table 4.2.2.1): the reusable definition and
/// schedule of a medication, appointment or daily-task reminder. Each time it
/// rings is a separate `ReminderOccurrence`.
class Reminder {
  const Reminder({
    required this.reminderId,
    required this.elderlyUserId,
    required this.title,
    required this.category,
    required this.startDateTime,
    required this.recurrence,
    required this.snoozeMinutes,
    required this.notificationId,
    required this.readAloud,
    required this.createdAt,
    required this.updatedAt,
    this.details,
    this.isActive = true,
    this.leaveMinutesBefore,
    this.mealPhoto = false,
    this.alarm = false,
  });

  /// Rings like a clock alarm: full screen over the lock screen, on the
  /// alarm volume (also on silent), repeating for a minute until answered.
  final bool alarm;

  /// Medicine and appointments ring like an alarm unless turned off.
  static bool alarmByDefault(ReminderCategory category) =>
      category != ReminderCategory.dailyTask;

  /// A meal (breakfast, lunch, dinner): when it rings, the user is asked
  /// for a photo of the food, and Gemini adds its calories to the Health
  /// tab.
  final bool mealPhoto;

  final String reminderId;
  final String elderlyUserId;
  final String title;
  final ReminderCategory category;

  /// Optional extra information, e.g. dosage ("1 tablet after breakfast").
  final String? details;

  /// First (or only) time the reminder rings. Daily and weekly reminders
  /// repeat at this time of day; weekly ones on this weekday.
  final DateTime startDateTime;
  final ReminderRecurrence recurrence;
  final int snoozeMinutes;

  /// Base for the Android notification ids (see [mainNotificationId]).
  final int notificationId;

  /// Speak the reminder automatically when it is opened.
  final bool readAloud;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isMedication => category == ReminderCategory.medication;

  /// Appointments: a "time to leave" notification this many minutes
  /// before; `null`: none.
  final int? leaveMinutesBefore;

  /// Id of the "time to leave" notification, apart from reminder ids.
  int get leaveNotificationId => 1000000 + notificationId;

  /// The same schedule, [leaveMinutesBefore] earlier (`null` without one).
  Reminder? get leaveReminder {
    final minutes = leaveMinutesBefore;
    if (minutes == null || category != ReminderCategory.appointment) {
      return null;
    }
    return copyWith(
      startDateTime: startDateTime.subtract(Duration(minutes: minutes)),
    );
  }

  /// Id of the scheduled (possibly repeating) notification.
  int get mainNotificationId => notificationId * 2;

  /// Id of the one-off notification used when an occurrence is snoozed.
  int get snoozeNotificationId => notificationId * 2 + 1;

  Reminder copyWith({
    String? title,
    ReminderCategory? category,
    String? details,
    bool clearDetails = false,
    DateTime? startDateTime,
    ReminderRecurrence? recurrence,
    int? snoozeMinutes,
    bool? readAloud,
    bool? isActive,
    DateTime? updatedAt,
    int? leaveMinutesBefore,
    bool clearLeave = false,
    bool? mealPhoto,
    bool? alarm,
  }) => Reminder(
    reminderId: reminderId,
    elderlyUserId: elderlyUserId,
    title: title ?? this.title,
    category: category ?? this.category,
    details: clearDetails ? null : (details ?? this.details),
    startDateTime: startDateTime ?? this.startDateTime,
    recurrence: recurrence ?? this.recurrence,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    notificationId: notificationId,
    readAloud: readAloud ?? this.readAloud,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    leaveMinutesBefore: clearLeave
        ? null
        : leaveMinutesBefore ?? this.leaveMinutesBefore,
    mealPhoto: mealPhoto ?? this.mealPhoto,
    alarm: alarm ?? this.alarm,
  );

  Map<String, dynamic> toMap() => {
    'reminderId': reminderId,
    'elderlyUserId': elderlyUserId,
    'title': title,
    'category': category.name,
    'details': details,
    'startDateTime': startDateTime.toIso8601String(),
    'recurrenceRule': recurrence.name,
    'snoozeMinutes': snoozeMinutes,
    'notificationId': notificationId,
    'readAloud': readAloud,
    'isActive': isActive,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'leaveMinutesBefore': ?leaveMinutesBefore,
    if (mealPhoto) 'mealPhoto': true,
    'alarm': alarm,
  };

  factory Reminder.fromMap(Map<String, dynamic> map) => Reminder(
    reminderId: map['reminderId'] as String,
    elderlyUserId: map['elderlyUserId'] as String,
    title: map['title'] as String,
    category: ReminderCategory.values.byName(map['category'] as String),
    details: map['details'] as String?,
    startDateTime: DateTime.parse(map['startDateTime'] as String),
    recurrence: ReminderRecurrence.values.byName(
      map['recurrenceRule'] as String,
    ),
    snoozeMinutes: map['snoozeMinutes'] as int,
    notificationId: map['notificationId'] as int,
    readAloud: map['readAloud'] as bool? ?? true,
    isActive: map['isActive'] as bool? ?? true,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    leaveMinutesBefore: (map['leaveMinutesBefore'] as num?)?.toInt(),
    mealPhoto: map['mealPhoto'] as bool? ?? false,
    // Reminders saved before this setting: by their kind.
    alarm:
        map['alarm'] as bool? ??
        alarmByDefault(
          ReminderCategory.values.byName(map['category'] as String),
        ),
  );
}
