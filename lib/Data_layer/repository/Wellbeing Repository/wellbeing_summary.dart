import '../Health Repository/health_reading.dart';
import '../Daily Health Repository/watch_data.dart';
import '../Daily Health Repository/daily_health_model.dart';
import '../Chatbot Repository/chatbot_record.dart';
import '../Reminder Repository/reminder_model.dart';
import '../Reminder Repository/reminder_occurrence.dart';
import '../Reminder Repository/reminder_schedule.dart';

/// What happened to one reminder time.
enum ReminderOutcome { done, snoozed, missed }

/// One mood the well-being chat detected: the emotion and when, never what
/// was typed.
class MoodEntry {
  const MoodEntry({required this.emotion, required this.at});

  factory MoodEntry.fromMap(Map<String, dynamic> map) => MoodEntry(
    emotion: ChatbotEmotion.values.firstWhere(
      (e) => e.name == map['emotion'],
      orElse: () => ChatbotEmotion.none,
    ),
    at: DateTime.parse(map['at'] as String),
  );

  final ChatbotEmotion emotion;
  final DateTime at;

  bool get isDistress =>
      emotion == ChatbotEmotion.distressed ||
      emotion == ChatbotEmotion.physicalEmergency;

  Map<String, dynamic> toMap() => {
    'emotion': emotion.name,
    'at': at.toIso8601String(),
  };
}

/// One reminder time and whether it was done, snoozed or missed.
class ReminderEntry {
  const ReminderEntry({
    required this.title,
    required this.isMedication,
    required this.scheduledAt,
    required this.outcome,
  });

  factory ReminderEntry.fromMap(Map<String, dynamic> map) => ReminderEntry(
    title: map['title'] as String? ?? '',
    isMedication: map['isMedication'] as bool? ?? false,
    scheduledAt: DateTime.parse(map['scheduledAt'] as String),
    outcome: ReminderOutcome.values.byName(map['outcome'] as String),
  );

  final String title;
  final bool isMedication;
  final DateTime scheduledAt;
  final ReminderOutcome outcome;

  Map<String, dynamic> toMap() => {
    'title': title,
    'isMedication': isMedication,
    'scheduledAt': scheduledAt.toIso8601String(),
    'outcome': outcome.name,
  };
}

/// Screen time on one day (from the Health tab): minutes with the screen
/// on, away from it during the waking hours, and late at night.
class ScreenTimeEntry {
  const ScreenTimeEntry({
    required this.day,
    required this.onMinutes,
    required this.offMinutes,
    this.lateNightMinutes = 0,
  });

  factory ScreenTimeEntry.fromMap(Map<String, dynamic> map) => ScreenTimeEntry(
    day: DateTime.parse(map['day'] as String),
    onMinutes: (map['onMinutes'] as num?)?.toInt() ?? 0,
    offMinutes: (map['offMinutes'] as num?)?.toInt() ?? 0,
    lateNightMinutes: (map['lateNightMinutes'] as num?)?.toInt() ?? 0,
  );

  final DateTime day;
  final int onMinutes;
  final int offMinutes;
  final int lateNightMinutes;

  Map<String, dynamic> toMap() => {
    'day': DateTime(day.year, day.month, day.day).toIso8601String(),
    'onMinutes': onMinutes,
    'offMinutes': offMinutes,
    'lateNightMinutes': lateNightMinutes,
  };
}

/// The well-being summary an elderly user shares with caregivers they
/// allow: the last week's moods (from the well-being chat, without the
/// text), reminders done or missed, and when they last used the app.
/// Stored at `wellbeing_summaries/{elderlyUserId}`.
class WellbeingSummary {
  const WellbeingSummary({
    required this.elderlyUserId,
    required this.updatedAt,
    this.lastActiveAt,
    this.moods = const [],
    this.reminders = const [],
    this.lastCheckInAt,
    this.checkInHour,
    this.healthReadings = const [],
    this.activity = const [],
    this.screenTime = const [],
    this.watch,
  });

  /// How far back the summary looks.
  static const Duration window = Duration(days: 7);

  /// A reminder still not done this long after its time counts as missed.
  static const Duration missedAfter = Duration(hours: 1);

  /// No app use for this long during the week is flagged to caregivers.
  static const Duration inactiveAfter = Duration(hours: 12);

  static const int _maxMoods = 50;
  static const int _maxReminders = 60;

  /// Works out the summary from the records on the elderly user's phone.
  factory WellbeingSummary.build({
    required String elderlyUserId,
    required DateTime now,
    DateTime? lastActiveAt,
    DateTime? lastCheckInAt,
    int? checkInHour,
    List<HealthReading> healthReadings = const [],
    List<DailyActivity> activity = const [],
    List<ScreenTimeEntry> screenTime = const [],
    SharedWatch? watch,
    required List<ChatbotRecord> chatbotRecords,
    required List<Reminder> reminders,
    required List<ReminderOccurrence> occurrences,
  }) {
    final since = now.subtract(window);
    final moods = [
      for (final record in chatbotRecords)
        if (record.createdAt.isAfter(since) &&
            record.reply.emotion != ChatbotEmotion.none)
          MoodEntry(emotion: record.reply.emotion, at: record.createdAt),
    ]..sort((a, b) => b.at.compareTo(a.at));

    final entries = <ReminderEntry>[];
    for (final reminder in reminders.where((r) => r.isActive)) {
      var time = ReminderSchedule.latestAtOrBefore(reminder, now);
      for (var i = 0; time != null && i < 60; i++) {
        if (!time.isAfter(since) ||
            time.isBefore(reminder.startDateTime) ||
            time.isBefore(reminder.createdAt)) {
          break;
        }
        final at = time;
        final occurrence = occurrences
            .where((o) => o.reminderId == reminder.reminderId)
            .where((o) => o.scheduledAt.isAtSameMomentAs(at))
            .firstOrNull;
        final outcome = switch (occurrence?.status) {
          OccurrenceStatus.taken ||
          OccurrenceStatus.completed => ReminderOutcome.done,
          OccurrenceStatus.snoozed => ReminderOutcome.snoozed,
          _ =>
            now.difference(at) >= missedAfter ? ReminderOutcome.missed : null,
        };
        if (outcome != null) {
          entries.add(
            ReminderEntry(
              title: reminder.title,
              isMedication: reminder.isMedication,
              scheduledAt: at,
              outcome: outcome,
            ),
          );
        }
        time = ReminderSchedule.latestAtOrBefore(
          reminder,
          at.subtract(const Duration(minutes: 1)),
        );
      }
    }
    entries.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    return WellbeingSummary(
      elderlyUserId: elderlyUserId,
      updatedAt: now,
      lastActiveAt: lastActiveAt,
      lastCheckInAt: lastCheckInAt,
      checkInHour: checkInHour,
      healthReadings: healthReadings,
      activity: activity,
      screenTime: screenTime,
      watch: watch,
      moods: moods.take(_maxMoods).toList(),
      reminders: entries.take(_maxReminders).toList(),
    );
  }

  factory WellbeingSummary.fromMap(Map<String, dynamic> map) =>
      WellbeingSummary(
        elderlyUserId: map['elderlyUserId'] as String,
        updatedAt: DateTime.parse(map['updatedAt'] as String),
        lastActiveAt: DateTime.tryParse(map['lastActiveAt'] as String? ?? ''),
        lastCheckInAt: DateTime.tryParse(map['lastCheckInAt'] as String? ?? ''),
        checkInHour: (map['checkInHour'] as num?)?.toInt(),
        healthReadings: [
          for (final h in (map['healthReadings'] as List? ?? const []))
            HealthReading.fromMap(Map<String, dynamic>.from(h as Map)),
        ],
        activity: [
          for (final a in (map['activity'] as List? ?? const []))
            DailyActivity.fromMap(Map<String, dynamic>.from(a as Map)),
        ],
        screenTime: [
          for (final s in (map['screenTime'] as List? ?? const []))
            ScreenTimeEntry.fromMap(Map<String, dynamic>.from(s as Map)),
        ],
        watch: map['watch'] is Map
            ? SharedWatch.fromMap(
                Map<String, dynamic>.from(map['watch'] as Map),
              )
            : null,
        moods: [
          for (final m in (map['moods'] as List? ?? const []))
            MoodEntry.fromMap(Map<String, dynamic>.from(m as Map)),
        ],
        reminders: [
          for (final r in (map['reminders'] as List? ?? const []))
            ReminderEntry.fromMap(Map<String, dynamic>.from(r as Map)),
        ],
      );

  final String elderlyUserId;
  final DateTime updatedAt;
  final DateTime? lastActiveAt;

  /// When they last pressed "I'm OK" (daily check-in), and the hour by
  /// which they check in (`null` when the check-in is off).
  final DateTime? lastCheckInAt;
  final int? checkInHour;

  /// Health readings of the last two weeks, newest first.
  final List<HealthReading> healthReadings;

  /// The latest readings of a linked smart watch, if any.
  final SharedWatch? watch;

  /// Steps, sleep and calories eaten per day for the last week, oldest
  /// first (from the Health tab).
  final List<DailyActivity> activity;

  /// Screen time per day for the last week, oldest first.
  final List<ScreenTimeEntry> screenTime;

  /// Screen time on [day], if shared.
  ScreenTimeEntry? screenTimeOn(DateTime day) => screenTime
      .where(
        (s) =>
            s.day.year == day.year &&
            s.day.month == day.month &&
            s.day.day == day.day,
      )
      .firstOrNull;

  /// Today's activity, if shared.
  DailyActivity? activityOn(DateTime day) => activity
      .where(
        (a) =>
            a.day.year == day.year &&
            a.day.month == day.month &&
            a.day.day == day.day,
      )
      .firstOrNull;

  /// Newest first.
  final List<MoodEntry> moods;

  /// Newest first.
  final List<ReminderEntry> reminders;

  /// How often each emotion was detected, most frequent first.
  List<(ChatbotEmotion, int)> get moodCounts {
    final counts = <ChatbotEmotion, int>{};
    for (final mood in moods) {
      counts[mood.emotion] = (counts[mood.emotion] ?? 0) + 1;
    }
    return [for (final e in counts.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// When distress was last detected this week, if at all.
  DateTime? get lastDistressAt =>
      moods.where((m) => m.isDistress).firstOrNull?.at;

  int countOf(ReminderOutcome outcome) =>
      reminders.where((r) => r.outcome == outcome).length;

  /// How long since the elderly user last used the app, at [now].
  Duration? inactiveFor(DateTime now) =>
      lastActiveAt == null ? null : now.difference(lastActiveAt!);

  bool isInactive(DateTime now) =>
      (inactiveFor(now) ?? Duration.zero) >= inactiveAfter;

  Map<String, dynamic> toMap() => {
    'elderlyUserId': elderlyUserId,
    'updatedAt': updatedAt.toIso8601String(),
    'lastActiveAt': lastActiveAt?.toIso8601String(),
    'lastCheckInAt': lastCheckInAt?.toIso8601String(),
    'checkInHour': checkInHour,
    'healthReadings': [for (final h in healthReadings) h.toMap()],
    'activity': [for (final a in activity) a.toMap()],
    'screenTime': [for (final s in screenTime) s.toMap()],
    'watch': watch?.toMap(),
    'moods': [for (final m in moods) m.toMap()],
    'reminders': [for (final r in reminders) r.toMap()],
  };
}
