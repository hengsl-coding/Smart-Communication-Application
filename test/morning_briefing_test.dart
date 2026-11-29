import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Morning Briefing ViewModel/morning_briefing_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'test_helpers.dart';

Reminder _reminder(
  String title,
  ReminderCategory category,
  DateTime start, {
  ReminderRecurrence recurrence = ReminderRecurrence.daily,
  bool active = true,
}) => Reminder(
  reminderId: title,
  elderlyUserId: 'elder-1',
  title: title,
  category: category,
  startDateTime: start,
  recurrence: recurrence,
  snoozeMinutes: 10,
  notificationId: title.hashCode & 0xffff,
  readAloud: true,
  createdAt: DateTime(2030),
  updatedAt: DateTime(2030),
  isActive: active,
);

void main() {
  setUpAll(() => initializeDateFormatting());

  // Tuesday 1 January 2030.
  var now = DateTime(2030, 1, 1, 7, 30);
  late List<Reminder> reminders;
  late List<String> spoken;
  late SettingsRepository settings;
  var locale = const Locale('en');

  MorningBriefingViewModel build({String? name = 'Ah Kow'}) =>
      MorningBriefingViewModel(
        settings: settings,
        strings: () => lookupAppLocalizations(locale),
        reminders: () => reminders,
        speak: spoken.add,
        name: () => name,
        isLow: (r) => r.title == 'Metformin',
        clock: () => now,
        startDelay: Duration.zero,
      );

  setUp(() async {
    now = DateTime(2030, 1, 1, 7, 30);
    locale = const Locale('en');
    spoken = [];
    settings = SettingsRepository(await createTestDatabase());
    reminders = [
      _reminder(
        'Vitamin D',
        ReminderCategory.medication,
        DateTime(2029, 12, 1, 20),
      ),
      _reminder(
        'Metformin',
        ReminderCategory.medication,
        DateTime(2029, 12, 1, 8),
      ),
      _reminder(
        'Clinic',
        ReminderCategory.appointment,
        DateTime(2030, 1, 1, 10, 30),
        recurrence: ReminderRecurrence.once,
      ),
      // Not today.
      _reminder(
        'Dentist',
        ReminderCategory.appointment,
        DateTime(2030, 1, 3, 9),
        recurrence: ReminderRecurrence.once,
      ),
      // Weekly on Wednesdays: not today.
      _reminder(
        'Market',
        ReminderCategory.dailyTask,
        DateTime(2029, 12, 5, 9),
        recurrence: ReminderRecurrence.weekly,
      ),
      _reminder(
        'Old pill',
        ReminderCategory.medication,
        DateTime(2029, 12, 1, 9),
        active: false,
      ),
    ];
  });

  test('the plan: date, medicines by time, appointments, low stock', () {
    final text = build().briefingText();
    expect(
      text,
      'Good morning, Ah Kow. Today is Tuesday, 1 January. '
      'Your medicines today: Metformin at 8:00 AM, '
      'Vitamin D at 8:00 PM. '
      'Appointments: Clinic at 10:30 AM. '
      'Running low: Metformin. Please ask for more soon. '
      'Have a good day.',
    );
  });

  test('nothing planned, no name, in Malay', () {
    reminders = [];
    locale = const Locale('ms');
    final text = build(name: null).briefingText();
    expect(text, startsWith('Selamat pagi. Hari ini '));
    expect(text, contains('Tiada apa-apa dirancang hari ini.'));
  });

  test('read once each morning on opening, not in the afternoon, and not '
      'when switched off', () async {
    final briefing = build()..attachUser('elder-1');
    expect(briefing.showCard, isTrue);
    expect(await briefing.maybeBrief(), isTrue);
    expect(spoken.single, startsWith('Good morning, Ah Kow.'));
    // Opening the app again the same morning: not again.
    expect(await briefing.maybeBrief(), isFalse);
    // Asked for: always read.
    briefing.readNow();
    expect(spoken, hasLength(2));

    // The afternoon: no card, nothing read.
    now = DateTime(2030, 1, 2, 14);
    expect(briefing.showCard, isFalse);
    expect(await briefing.maybeBrief(), isFalse);

    // The next morning, switched off.
    now = DateTime(2030, 1, 3, 8);
    await briefing.setEnabled(false);
    expect(briefing.showCard, isFalse);
    expect(await briefing.maybeBrief(), isFalse);
    await briefing.setEnabled(true);
    expect(await briefing.maybeBrief(), isTrue);
    expect(spoken, hasLength(3));
    briefing.dispose();
  });

  test(
    'the X hides the card until tomorrow; the plan can still be read',
    () async {
      final briefing = build()..attachUser('elder-1');
      expect(briefing.showCard, isTrue);
      await briefing.hideCardForToday();
      expect(briefing.showCard, isFalse);
      briefing.readNow();
      expect(spoken, hasLength(1));

      now = DateTime(2030, 1, 2, 8);
      expect(briefing.showCard, isTrue);
      briefing.dispose();
    },
  );
}
