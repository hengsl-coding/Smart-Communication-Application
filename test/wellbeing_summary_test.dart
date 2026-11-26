import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Daily Health Repository/watch_data.dart';
import 'package:smart_communication_app/UI_layer/view/Wellbeing View/wellbeing_summary_view.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';
import 'package:smart_communication_app/Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import 'package:smart_communication_app/Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';

/// Wednesday 1 January 2030, 9 pm.
final _now = DateTime(2030, 1, 1, 21);

ChatbotRecord _chat(ChatbotEmotion emotion, DateTime at, {String text = ''}) =>
    ChatbotRecord(
      recordId: 'r${at.millisecondsSinceEpoch}',
      userId: 'elder',
      userMessage: text,
      reply: ChatbotReply(
        category: ChatbotCategory.normalConversation,
        emotion: emotion,
        text: 'reply',
      ),
      languageCode: 'en',
      createdAt: at,
    );

/// Daily 8 am medicine, set up three days ago.
final _medicine = Reminder(
  reminderId: 'med',
  elderlyUserId: 'elder',
  title: 'Blood pressure pill',
  category: ReminderCategory.medication,
  startDateTime: DateTime(2029, 12, 29, 8),
  recurrence: ReminderRecurrence.daily,
  snoozeMinutes: 10,
  notificationId: 1,
  readAloud: true,
  createdAt: DateTime(2029, 12, 29, 7),
  updatedAt: DateTime(2029, 12, 29, 7),
);

ReminderOccurrence _done(DateTime at) => ReminderOccurrence(
  occurrenceId: ReminderOccurrence.idFor('med', at),
  reminderId: 'med',
  elderlyUserId: 'elder',
  scheduledAt: at,
  status: OccurrenceStatus.taken,
  actedAt: at,
);

void main() {
  test('moods of the week, newest first, without what was typed', () {
    final summary = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      chatbotRecords: [
        _chat(ChatbotEmotion.lonely, DateTime(2030, 1, 1, 10), text: 'secret'),
        _chat(ChatbotEmotion.lonely, DateTime(2029, 12, 31, 10)),
        _chat(ChatbotEmotion.happy, DateTime(2029, 12, 30, 10)),
        _chat(ChatbotEmotion.distressed, DateTime(2029, 12, 31, 22)),
        // No emotion, and older than a week: left out.
        _chat(ChatbotEmotion.none, DateTime(2030, 1, 1, 11)),
        _chat(ChatbotEmotion.sad, DateTime(2029, 12, 20)),
      ],
      reminders: const [],
      occurrences: const [],
    );
    expect(summary.moods.map((m) => m.emotion), [
      ChatbotEmotion.lonely,
      ChatbotEmotion.distressed,
      ChatbotEmotion.lonely,
      ChatbotEmotion.happy,
    ]);
    expect(summary.moodCounts.first, (ChatbotEmotion.lonely, 2));
    expect(summary.lastDistressAt, DateTime(2029, 12, 31, 22));
    expect(summary.toMap().toString(), isNot(contains('secret')));
  });

  test('medicine taken, missed, and not yet counted', () {
    final summary = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      chatbotRecords: const [],
      reminders: [_medicine],
      occurrences: [
        _done(DateTime(2029, 12, 29, 8)),
        _done(DateTime(2030, 1, 1, 8)),
      ],
    );
    // 29th taken, 30th and 31st missed, today taken.
    expect(summary.countOf(ReminderOutcome.done), 2);
    expect(summary.countOf(ReminderOutcome.missed), 2);
    expect(
      summary.reminders
          .where((r) => r.outcome == ReminderOutcome.missed)
          .map((r) => r.scheduledAt),
      [DateTime(2029, 12, 31, 8), DateTime(2029, 12, 30, 8)],
    );
    // Within the hour after its time a reminder is not missed yet.
    final early = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: DateTime(2029, 12, 29, 8, 30),
      chatbotRecords: const [],
      reminders: [_medicine],
      occurrences: const [],
    );
    expect(early.reminders, isEmpty);
  });

  test('a long gap in app use is flagged', () {
    final summary = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      lastActiveAt: DateTime(2030, 1, 1, 7),
      chatbotRecords: const [],
      reminders: const [],
      occurrences: const [],
    );
    expect(summary.inactiveFor(_now), const Duration(hours: 14));
    expect(summary.isInactive(_now), isTrue);
    expect(summary.isInactive(DateTime(2030, 1, 1, 12)), isFalse);
  });

  test('saved and read back unchanged', () {
    final summary = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      lastActiveAt: DateTime(2030, 1, 1, 20),
      chatbotRecords: [_chat(ChatbotEmotion.worried, DateTime(2030, 1, 1, 9))],
      reminders: [_medicine],
      occurrences: [_done(DateTime(2030, 1, 1, 8))],
    );
    final copy = WellbeingSummary.fromMap(summary.toMap());
    expect(copy.toMap(), summary.toMap());
    expect(copy.moods.single.emotion, ChatbotEmotion.worried);
  });

  test('the smart watch readings travel with the summary', () {
    final watch = SharedWatch(
      syncedAt: DateTime(2030, 1, 1, 20, 30),
      source: 'Mi Fitness',
      heartRate: 118,
      heartRateAt: DateTime(2030, 1, 1, 20, 25),
      restingHeartRate: 64,
      lowestToday: 58,
      highestToday: 121,
      oxygen: 96,
      oxygenAt: DateTime(2030, 1, 1, 6),
      sleepMinutes: 410,
    );
    final summary = WellbeingSummary.build(
      elderlyUserId: 'elder',
      now: _now,
      watch: watch,
      chatbotRecords: const [],
      reminders: const [],
      occurrences: const [],
    );
    final copy = WellbeingSummary.fromMap(summary.toMap());
    expect(copy.toMap(), summary.toMap());
    expect(copy.watch!.heartRate, 118);
    expect(copy.watch!.source, 'Mi Fitness');
    expect(copy.watch!.sleepMinutes, 410);
    // Older summaries without a watch still read.
    final old = summary.toMap()..remove('watch');
    expect(WellbeingSummary.fromMap(old).watch, isNull);
  });

  testWidgets('the caregiver sees the watch heart rate with its label', (
    tester,
  ) async {
    final now = DateTime(2030, 1, 1, 21);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: WatchSection(
              now: now,
              watch: SharedWatch(
                syncedAt: DateTime(2030, 1, 1, 20, 30),
                source: 'Mi Fitness',
                heartRate: 118,
                heartRateAt: DateTime(2030, 1, 1, 20, 25),
                restingHeartRate: 64,
                lowestToday: 58,
                highestToday: 121,
                oxygen: 92,
                sleepMinutes: 410,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Smart watch'), findsOneWidget);
    expect(find.textContaining('Heart rate: 118 bpm'), findsOneWidget);
    expect(find.textContaining('Resting 64 bpm'), findsOneWidget);
    expect(find.textContaining('Today 58–121 bpm'), findsOneWidget);
    expect(find.textContaining('Blood oxygen: 92 %'), findsOneWidget);
    expect(find.textContaining('Last night: 6 h 50 min'), findsOneWidget);
    expect(find.textContaining('From Mi Fitness'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
