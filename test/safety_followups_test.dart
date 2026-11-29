import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Daily Health Repository/watch_data.dart';
import 'package:smart_communication_app/Data_layer/repository/Live Location Repository/live_location.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_occurrence.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Alarm Service/alarm.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Motion Sensor Service/motion_sensor.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Check In ViewModel/check_in_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Phone Watch ViewModel/phone_watch_viewmodel.dart';
import 'package:smart_communication_app/Data_layer/service/Battery Service/battery.dart';
import 'package:smart_communication_app/UI_layer/view/Wellbeing View/weekly_report.dart';
import 'package:smart_communication_app/External_services/Report/report_pdf.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Health ViewModel/health_viewmodel.dart';
import 'package:smart_communication_app/Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Medical Card ViewModel/medical_card_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Medicine Stock ViewModel/medicine_stock_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

final _en = lookupAppLocalizations(const Locale('en'));

/// Fails to save the first [failures] events and the first
/// [backupFailures] backup alerts.
class _FlakySos extends SafetyEventRepository {
  _FlakySos(
    super.localDatabaseService, {
    this.failures = 0,
    this.backupFailures = 0,
  });

  int failures;
  int backupFailures;
  int backupCalls = 0;
  int backupsAlerted = 0;

  @override
  Future<SafetyEvent> recordEvent(SafetyEvent event) {
    if (failures > 0) {
      failures--;
      throw Exception('not saved');
    }
    return super.recordEvent(event);
  }

  @override
  Future<bool> alertBackups(SafetyEvent event) async {
    backupCalls++;
    if (backupFailures > 0) {
      backupFailures--;
      return false;
    }
    backupsAlerted++;
    return true;
  }
}

/// Missed medication alerts, the daily check-in, and live location during
/// an emergency: each reaches caregivers as a safety event, like an SOS.
void main() {
  late LocalDatabaseService db;
  late SafetyEventRepository events;
  late DateTime now;

  setUp(() async {
    db = await createTestDatabase();
    events = SafetyEventRepository(db);
  });

  List<SafetyEvent> stored(SafetyEventType type) => [
    for (final map in db.getCollection('safety_events'))
      if (map['eventType'] == type.name) SafetyEvent.fromMap(map),
  ];

  group('Missed medication', () {
    late ReminderViewModel reminders;

    Future<void> start(
      List<Reminder> list, {
      Future<void> Function(Reminder reminder, String occurrenceId)?
      onMedicineTaken,
    }) async {
      final notifications = NotificationService(
        FakeLocalNotificationsExternal(),
      );
      await notifications.initialise();
      final repository = ReminderRepository(db, notifications);
      reminders = ReminderViewModel(
        repository,
        notifications,
        () => _en,
        clock: () => now,
        safetyEvents: events,
        onMedicineTaken: onMedicineTaken,
      );
      for (final r in list) {
        await repository.saveReminder(r, reminders.notificationContentFor(r));
      }
      reminders.attachUser('elder-1');
      await settle();
    }

    tearDown(() => reminders.dispose());

    test('not Taken 30 minutes after it rang: caregivers are told once; '
        'Taken later resolves it', () async {
      now = DateTime(2030, 1, 10, 9, 20);
      await start([
        buildReminder(
          title: 'Blood pressure pill',
          start: DateTime(2030, 1, 10, 9),
        ),
      ]);
      await reminders.checkMissedMedicationNow();
      expect(stored(SafetyEventType.missedMedication), isEmpty);

      now = DateTime(2030, 1, 10, 9, 31);
      await reminders.checkMissedMedicationNow();
      await reminders.checkMissedMedicationNow();
      final missed = stored(SafetyEventType.missedMedication).single;
      expect(missed.detail, 'Blood pressure pill');
      expect(missed.triggerSource, 'medication_reminder');
      expect(missed.eventStatus, SafetyEventStatus.recorded);

      expect(await reminders.markDone(reminders.dueNow.single), isNull);
      expect(
        stored(SafetyEventType.missedMedication).single.eventStatus,
        SafetyEventStatus.resolved,
      );
    });

    test('two medicines missed together get their own alerts; Taking one '
        'resolves only its own', () async {
      now = DateTime(2030, 1, 10, 9, 31);
      await start([
        buildReminder(
          id: 'a',
          title: 'Medicine A',
          start: DateTime(2030, 1, 10, 9),
        ),
        buildReminder(
          id: 'b',
          title: 'Medicine B',
          start: DateTime(2030, 1, 10, 9),
          notificationId: 2,
        ),
      ]);
      await reminders.checkMissedMedicationNow();
      final missed = stored(SafetyEventType.missedMedication);
      expect(missed, hasLength(2));
      expect(missed.map((e) => e.eventId).toSet(), hasLength(2));

      await reminders.markDone(
        reminders.dueNow.firstWhere((s) => s.reminder.reminderId == 'b'),
      );
      final status = {
        for (final e in stored(SafetyEventType.missedMedication))
          e.detail: e.eventStatus,
      };
      expect(status, {
        'Medicine A': SafetyEventStatus.recorded,
        'Medicine B': SafetyEventStatus.resolved,
      });
    });

    test('a dose marked Taken twice takes stock once', () async {
      now = DateTime(2030, 1, 10, 9, 5);
      final taken = <String>[];
      await start([
        buildReminder(
          id: 'p',
          start: DateTime(2030, 1, 10, 9),
          recurrence: ReminderRecurrence.daily,
        ),
      ], onMedicineTaken: (r, _) async => taken.add(r.reminderId));
      final slot = reminders.dueNow.single;
      // A double tap, and Taken again later from the notification.
      await Future.wait([reminders.markDone(slot), reminders.markDone(slot)]);
      await reminders.markDone(slot);
      expect(taken, ['p']);

      // The next day's dose counts again.
      now = DateTime(2030, 1, 11, 9, 5);
      await reminders.markDone(reminders.dueNow.single);
      expect(taken, ['p', 'p']);
    });

    test('stock not updated because the app stopped: Taken again after '
        'reopening takes it once', () async {
      now = DateTime(2030, 1, 10, 9, 5);
      final pill = buildReminder(id: 'p', start: DateTime(2030, 1, 10, 9));
      var taken = 0;
      await start(
        [pill],
        onMedicineTaken: (_, _) async => throw Exception('stock write failed'),
      );
      await reminders.markDone(reminders.dueNow.single);
      expect(reminders.latestSlotOf(pill)!.status, OccurrenceStatus.taken);
      expect(taken, 0);

      // The app is opened again; the dose is shown as Taken, then Taken
      // is pressed once more (e.g. from the notification).
      reminders.dispose();
      await start([pill], onMedicineTaken: (_, _) async => taken++);
      final slot = reminders.latestSlotOf(pill)!;
      await reminders.markDone(slot);
      await reminders.markDone(slot);
      expect(taken, 1);
    });

    test('a snooze moves the deadline; other reminders and old ones are not '
        'alerted', () async {
      now = DateTime(2030, 1, 10, 9, 5);
      await start([
        buildReminder(id: 'pill', start: DateTime(2030, 1, 10, 9)),
        buildReminder(
          id: 'walk',
          title: 'Morning walk',
          category: ReminderCategory.dailyTask,
          start: DateTime(2030, 1, 10, 9),
          notificationId: 2,
        ),
        buildReminder(
          id: 'old',
          title: 'Old pill',
          start: DateTime(2030, 1, 10, 1),
          notificationId: 3,
        ),
      ]);
      await reminders.snooze(
        reminders.dueNow.firstWhere((s) => s.reminder.reminderId == 'pill'),
      );
      await settle();
      // Snoozed until 09:15: not missed at 09:40, missed at 09:46.
      now = DateTime(2030, 1, 10, 9, 40);
      await reminders.checkMissedMedicationNow();
      expect(stored(SafetyEventType.missedMedication), isEmpty);
      now = DateTime(2030, 1, 10, 9, 46);
      await reminders.checkMissedMedicationNow();
      expect(stored(SafetyEventType.missedMedication).map((e) => e.detail), [
        'Blood pressure pill',
      ]);
    });
  });

  group('Daily check-in', () {
    late SettingsRepository settings;
    late FakeLocalNotificationsExternal notifications;
    late CheckInViewModel checkIn;
    final shared = <(DateTime?, int?)>[];

    setUp(() async {
      settings = SettingsRepository(db);
      notifications = FakeLocalNotificationsExternal();
      shared.clear();
      checkIn = CheckInViewModel(
        settings: settings,
        safetyEvents: events,
        shareCheckIn: (at, hour) => shared.add((at, hour)),
        strings: () => _en,
        notifications: NotificationService(notifications),
        clock: () => now,
      );
    });

    tearDown(() => checkIn.dispose());

    test('no sign by 10:00: asked "Are you OK?"; 30 min later caregivers '
        'are told; checking in resolves it', () async {
      // Opened the app late the night before, not since.
      now = DateTime(2030, 1, 10, 23);
      checkIn.attachUser('elder-1');
      await settle();
      expect(checkIn.checkInHour, 10);
      expect(shared.last, (null, 10));

      now = DateTime(2030, 1, 11, 9, 59);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts, isEmpty);

      now = DateTime(2030, 1, 11, 10);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts.single.title, _en.checkInPromptTitle);
      expect(stored(SafetyEventType.noCheckIn), isEmpty);

      now = DateTime(2030, 1, 11, 10, 31);
      await checkIn.evaluateNow();
      await checkIn.evaluateNow();
      // Asked once, and one alert.
      expect(notifications.safetyAlerts, hasLength(1));
      final alert = stored(SafetyEventType.noCheckIn).single;
      expect(alert.detail, '10:00');

      now = DateTime(2030, 1, 11, 10, 40);
      await checkIn.checkIn();
      expect(checkIn.checkedInToday, isTrue);
      expect(shared.last.$1, now);
      expect(
        stored(SafetyEventType.noCheckIn).single.eventStatus,
        SafetyEventStatus.resolved,
      );
      expect(settings.lastCheckIn('elder-1'), now);
    });

    test('missed on Monday, "I am OK" on Tuesday morning resolves '
        "Monday's alert", () async {
      now = DateTime(2030, 1, 10, 23);
      checkIn.attachUser('elder-1');
      await settle();
      // Monday: no sign all day; caregivers are told.
      now = DateTime(2030, 1, 11, 10, 31);
      await checkIn.evaluateNow();
      expect(
        stored(SafetyEventType.noCheckIn).single.eventStatus,
        SafetyEventStatus.recorded,
      );
      // Tuesday after 5 a.m. (a new check-in day): "I'm OK".
      now = DateTime(2030, 1, 12, 7);
      await checkIn.checkIn();
      expect(
        stored(SafetyEventType.noCheckIn).single.eventStatus,
        SafetyEventStatus.resolved,
      );
    });

    test('a check-in question that fails to show is asked again; the '
        'caregiver alert keeps its time', () async {
      now = DateTime(2030, 1, 10, 23);
      checkIn.attachUser('elder-1');
      await settle();
      notifications.failSafetyAlerts = 1;
      now = DateTime(2030, 1, 11, 10);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts, isEmpty);
      now = DateTime(2030, 1, 11, 10, 1);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts.single.title, _en.checkInPromptTitle);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts, hasLength(1), reason: 'asked once');
      now = DateTime(2030, 1, 11, 10, 31);
      await checkIn.evaluateNow();
      expect(stored(SafetyEventType.noCheckIn), hasLength(1));
    });

    test('opening the app that morning counts; switched off, nothing '
        'happens', () async {
      now = DateTime(2030, 1, 11, 8);
      checkIn.attachUser('elder-1');
      now = DateTime(2030, 1, 11, 11);
      await checkIn.evaluateNow();
      expect(checkIn.seenToday, isTrue);
      expect(checkIn.checkedInToday, isFalse);
      expect(notifications.safetyAlerts, isEmpty);

      await checkIn.setEnabled(false);
      expect(shared.last.$2, isNull);
      now = DateTime(2030, 1, 12, 12);
      await checkIn.evaluateNow();
      expect(notifications.safetyAlerts, isEmpty);
      expect(stored(SafetyEventType.noCheckIn), isEmpty);
    });

    test('the card closed with X stays hidden until tomorrow; the check-in '
        'still asks and alerts', () async {
      now = DateTime(2030, 1, 10, 23);
      checkIn.attachUser('elder-1');
      now = DateTime(2030, 1, 11, 7);
      expect(checkIn.cardHiddenToday, isFalse);
      await checkIn.hideCardForToday();
      expect(checkIn.cardHiddenToday, isTrue);
      // Hiding is not checking in.
      expect(checkIn.checkedInToday, isFalse);
      now = DateTime(2030, 1, 11, 10, 31);
      await checkIn.evaluateNow();
      await checkIn.evaluateNow();
      expect(stored(SafetyEventType.noCheckIn), hasLength(1));
      // The next day the card is back.
      now = DateTime(2030, 1, 12, 7);
      expect(checkIn.cardHiddenToday, isFalse);
    });

    test('the check-in time can be changed', () async {
      now = DateTime(2030, 1, 11, 4);
      checkIn.attachUser('elder-1');
      await checkIn.setCheckInHour(8);
      expect(checkIn.checkInHour, 8);
      expect(shared.last.$2, 8);
      // 4 a.m. still belongs to the day before (a day starts at 5).
      now = DateTime(2030, 1, 11, 8, 31);
      await checkIn.evaluateNow();
      expect(stored(SafetyEventType.noCheckIn).single.detail, '08:00');
    });
  });

  group('Medical card', () {
    test('saved per user; medicines come from reminders when none typed; '
        'shown on the lock screen during an SOS and removed after', () async {
      var reminderMedicines = <String>['Amlodipine'];
      final medical = MedicalCardViewModel(
        MedicalCardRepository(db),
        reminderMedicines: () => reminderMedicines,
      )..attachUser('elder-1');
      expect(medical.hasInformation, isTrue);
      expect(medical.medicines, 'Amlodipine');

      await medical.save(
        const MedicalCard(bloodType: 'O+', allergies: 'Penicillin'),
      );
      // Read back on another "start" of the app.
      final again = MedicalCardViewModel(
        MedicalCardRepository(db),
        reminderMedicines: () => reminderMedicines,
      )..attachUser('elder-1');
      expect(again.card.bloodType, 'O+');
      expect(
        again.lockScreenSummary(_en),
        'Blood type: O+\nAllergies: Penicillin\nMedicines: Amlodipine',
      );
      reminderMedicines = [];
      await again.save(const MedicalCard(medicines: 'Metformin 500 mg'));
      expect(again.medicines, 'Metformin 500 mg');

      // During an SOS: on the lock screen, with the primary contact.
      final notifications = FakeLocalNotificationsExternal();
      final contacts = ContactRepository(db);
      await contacts.saveContact(
        buildContact(id: 'a', name: 'Mei Ling', isPrimary: true),
      );
      final emergency = EmergencyViewModel(
        safetyEventRepository: events,
        contactRepository: contacts,
        settingsRepository: SettingsRepository(db),
        locationService: LocationService(FakeLocationExternal()),
        motionSensorService: MotionSensorService(FakeMotionSensorsExternal()),
        alarmService: AlarmService(NotificationService(notifications)),
        voiceAssistanceService: VoiceAssistanceService(
          FakeTextToSpeechExternal(autoComplete: true),
        ),
        strings: () => _en,
        notificationService: NotificationService(notifications),
        medicalSummary: () => again.lockScreenSummary(_en),
      )..attachUser('elder-1');
      await emergency.triggerManualSos();
      await settle();
      final shown =
          notifications.lockScreen[NotificationService.medicalCardId]!;
      expect(shown.title, _en.medicalLockScreenTitle);
      expect(shown.body, contains('Medicines: Metformin 500 mg'));
      expect(shown.body, contains('Emergency contact: Mei Ling'));

      await emergency.resolve();
      expect(notifications.lockScreen, isEmpty);
      emergency.dispose();
    });
  });

  group('Medicine refill', () {
    test('counts down with each Taken; at 5 days left the user and '
        'caregivers are told once; a refill starts again', () async {
      now = DateTime(2030, 1, 10, 9);
      final notifications = FakeLocalNotificationsExternal();
      final stock = MedicineStockViewModel(
        MedicineStockRepository(db),
        safetyEvents: events,
        strings: () => _en,
        notifications: NotificationService(notifications),
        clock: () => now,
      );
      final pill = buildReminder(
        title: 'Amlodipine',
        start: DateTime(2030, 1, 1, 9),
        recurrence: ReminderRecurrence.daily,
      );
      expect(stock.daysLeft(pill), isNull);

      await stock.setStock(pill, left: 8);
      expect(stock.daysLeft(pill), 8);
      expect(stock.isLow(pill), isFalse);
      for (var i = 0; i < 3; i++) {
        await stock.doseTaken(pill);
      }
      expect(stock.stockOf(pill.reminderId)!.left, 5);
      expect(stock.isLow(pill), isTrue);
      expect(
        notifications.safetyAlerts.single.title,
        'Running low: Amlodipine',
      );
      expect(notifications.safetyAlerts.single.body, contains('About 5 days'));
      expect(
        stored(SafetyEventType.medicineRunningLow).single.detail,
        'Amlodipine',
      );
      // Told once per refill.
      await stock.doseTaken(pill);
      expect(notifications.safetyAlerts, hasLength(1));
      expect(stored(SafetyEventType.medicineRunningLow), hasLength(1));

      // Refilled: counting starts again, and it can warn again later.
      now = DateTime(2030, 1, 14, 9);
      await stock.setStock(pill, left: 30, perDose: 2);
      expect(stock.daysLeft(pill), 15);
      expect(stock.isLow(pill), isFalse);
      await stock.setStock(pill, left: 4, perDose: 2);
      expect(stored(SafetyEventType.medicineRunningLow), hasLength(2));
    });
  });

  group('Health readings', () {
    HealthReading reading(HealthType type, double value, [double? value2]) =>
        HealthReading(
          readingId: 'r',
          userId: 'elder-1',
          type: type,
          value: value,
          value2: value2,
          measuredAt: DateTime(2030),
        );

    test('usual ranges give normal, low, high or urgent', () {
      expect(
        reading(HealthType.bloodPressure, 120, 80).flag,
        HealthFlag.normal,
      );
      expect(reading(HealthType.bloodPressure, 145, 85).flag, HealthFlag.high);
      expect(reading(HealthType.bloodPressure, 130, 92).flag, HealthFlag.high);
      expect(
        reading(HealthType.bloodPressure, 185, 100).flag,
        HealthFlag.urgent,
      );
      expect(reading(HealthType.bloodPressure, 85, 55).flag, HealthFlag.low);
      expect(reading(HealthType.bloodSugar, 6.2).flag, HealthFlag.normal);
      expect(reading(HealthType.bloodSugar, 3.5).flag, HealthFlag.low);
      expect(reading(HealthType.bloodSugar, 12).flag, HealthFlag.high);
      expect(reading(HealthType.bloodSugar, 22).flag, HealthFlag.urgent);
      expect(reading(HealthType.heartRate, 72).flag, HealthFlag.normal);
      expect(reading(HealthType.heartRate, 45).flag, HealthFlag.low);
      expect(reading(HealthType.heartRate, 135).flag, HealthFlag.urgent);
      expect(reading(HealthType.weight, 58.5).flag, HealthFlag.normal);
      expect(reading(HealthType.bloodPressure, 130, 85).display, '130/85');
      expect(reading(HealthType.bloodSugar, 6).display, '6');
      expect(reading(HealthType.weight, 58.5).display, '58.5');
    });

    test('saved on the phone, newest first, and the last two weeks are '
        'shared with caregivers', () async {
      now = DateTime(2030, 1, 1, 8);
      var shared = <HealthReading>[];
      final health = HealthViewModel(
        HealthRepository(db),
        share: (recent) => shared = recent,
        clock: () => now,
      )..attachUser('elder-1');
      await health.add(HealthType.bloodPressure, 150, value2: 95);
      now = DateTime(2030, 1, 20, 8);
      await health.add(HealthType.bloodPressure, 128, value2: 82);
      await health.add(HealthType.weight, 60);
      expect(health.latest(HealthType.bloodPressure)!.display, '128/82');
      expect(
        [for (final r in health.trend(HealthType.bloodPressure)) r.display],
        ['150/95', '128/82'],
      );
      // The reading of 1 January is more than two weeks old.
      expect(shared.map((r) => r.display), ['60', '128/82']);

      // Kept on the phone.
      final again = HealthViewModel(HealthRepository(db), share: (_) {})
        ..attachUser('elder-1');
      expect(again.readings, hasLength(3));
      await again.delete(again.readings.first);
      expect(again.readings, hasLength(2));

      // In the caregiver's summary.
      final summary = WellbeingSummary.fromMap(
        WellbeingSummary(
          elderlyUserId: 'elder-1',
          updatedAt: now,
          healthReadings: shared,
        ).toMap(),
      );
      expect(summary.healthReadings.last.flag, HealthFlag.normal);
      expect(summary.healthReadings.first.type, HealthType.weight);
    });
  });

  group('Weekly report', () {
    test('sections from the summary and alerts; a real PDF is made', () async {
      await initializeDateFormatting();
      final now = DateTime(2030, 1, 20, 12);
      final link = CaregiverLink(
        elderlyUserId: 'elder-1',
        elderlyName: 'Ah Kow',
        caregiverUserId: 'c1',
        caregiverName: 'Mei Ling',
        caregiverEmail: 'mei@example.com',
        trustedContactId: 't1',
        relationshipType: 'Daughter',
        status: CaregiverLinkStatus.accepted,
        createdAt: DateTime(2030),
        wellbeingSharingEnabled: true,
      );
      final summary = WellbeingSummary(
        elderlyUserId: 'elder-1',
        updatedAt: now,
        lastActiveAt: now.subtract(const Duration(hours: 1)),
        lastCheckInAt: DateTime(2030, 1, 20, 9, 5),
        checkInHour: 10,
        reminders: [
          ReminderEntry(
            title: 'Amlodipine',
            isMedication: true,
            scheduledAt: DateTime(2030, 1, 19, 9),
            outcome: ReminderOutcome.missed,
          ),
          ReminderEntry(
            title: 'Amlodipine',
            isMedication: true,
            scheduledAt: DateTime(2030, 1, 20, 9),
            outcome: ReminderOutcome.done,
          ),
        ],
        healthReadings: [
          HealthReading(
            readingId: 'h1',
            userId: 'elder-1',
            type: HealthType.bloodPressure,
            value: 150,
            value2: 95,
            measuredAt: DateTime(2030, 1, 20, 8),
          ),
        ],
        watch: SharedWatch(
          syncedAt: DateTime(2030, 1, 20, 17),
          source: 'Mi Fitness',
          heartRate: 76,
          heartRateAt: DateTime(2030, 1, 20, 16, 50),
          restingHeartRate: 62,
          oxygen: 97,
        ),
      );
      final sections = weeklyReportSections(
        l10n: _en,
        locale: 'en',
        link: link,
        summary: summary,
        alerts: const [],
        now: now,
      );
      final text = [
        for (final s in sections) ...[s.heading, ...s.lines],
      ].join('\n');
      expect(text, contains('Done: 1 · Snoozed: 0 · Missed: 1'));
      expect(text, contains('Missed: Amlodipine'));
      expect(text, contains('Last check-in: Jan 20'));
      expect(text, contains('Blood pressure: 150/95 mmHg'));
      expect(text, contains('Higher than usual'));
      expect(text, contains('No alerts this week.'));
      expect(text, contains('Smart watch'));
      expect(text, contains('Heart rate: 76 bpm'));
      expect(text, contains('Resting: 62 bpm'));
      expect(text, contains('Blood oxygen: 97 %'));
      expect(text, contains('From Mi Fitness'));

      final pdf = await const ReportPdfExternal().build(
        title: 'Weekly report: Ah Kow',
        subtitle: 'Jan 13 to Jan 20',
        sections: sections,
        footer: 'Made with PulseChat',
      );
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    });
  });

  group('Phone checks', () {
    late FakeBatteryExternal battery;
    late FakeLocalNotificationsExternal notifications;
    late PhoneWatchViewModel watch;

    setUp(() {
      battery = FakeBatteryExternal();
      notifications = FakeLocalNotificationsExternal();
      watch = PhoneWatchViewModel(
        settings: SettingsRepository(db),
        safetyEvents: events,
        strings: () => _en,
        battery: BatteryService(battery),
        notifications: NotificationService(notifications),
        clock: () => now,
      );
    });

    tearDown(() => watch.dispose());

    test(
      'low battery: told once until charged again; can be switched off',
      () async {
        now = DateTime(2030, 1, 10, 9);
        battery.percent = 40;
        watch.attachUser('elder-1');
        await settle();
        expect(watch.lowBatteryAlertOn, isTrue);
        expect(stored(SafetyEventType.lowBattery), isEmpty);

        battery.percent = 14;
        await watch.checkNow();
        await watch.checkNow();
        expect(notifications.safetyAlerts.single.title, 'Battery low: 14%');
        final alert = stored(SafetyEventType.lowBattery).single;
        expect(alert.detail, '14%');

        // Charging: resolved, and a later low battery warns again.
        battery.charging = true;
        await watch.checkNow();
        expect(
          stored(SafetyEventType.lowBattery).single.eventStatus,
          SafetyEventStatus.resolved,
        );
        battery
          ..charging = false
          ..percent = 12;
        now = DateTime(2030, 1, 11, 9);
        await watch.checkNow();
        expect(stored(SafetyEventType.lowBattery), hasLength(2));

        // Switched off: no more alerts.
        battery.charging = true;
        await watch.checkNow();
        await watch.setLowBatteryAlert(false);
        battery
          ..charging = false
          ..percent = 10;
        await watch.checkNow();
        expect(stored(SafetyEventType.lowBattery), hasLength(2));
      },
    );

    test('no movement: off by default; when on, 6 still waking hours alert, '
        'moving again resolves it, nights are ignored', () async {
      now = DateTime(2030, 1, 10, 8);
      watch.attachUser('elder-1');
      await settle();
      expect(watch.noMovementAlertOn, isFalse);
      now = DateTime(2030, 1, 10, 15);
      await watch.checkNow();
      expect(stored(SafetyEventType.noMovement), isEmpty);

      // Switched on at 10:00 (counts as just moved).
      now = DateTime(2030, 1, 11, 10);
      await watch.setNoMovementAlert(true);
      // Lying still on a table: tiny changes only.
      watch.recordSample([9.80, 9.81, 9.80]);
      now = DateTime(2030, 1, 11, 16, 30);
      // The sensor kept reading (every 10 minutes): still the whole time.
      watch.recordSample([9.80, 9.81, 9.80]);
      await watch.checkNow();
      final alert = stored(SafetyEventType.noMovement).single;
      expect(alert.detail, '6');

      // Picked up: moved, and the alert is resolved.
      watch.recordSample([9.8, 11.5, 8.2]);
      await watch.checkNow();
      expect(
        stored(SafetyEventType.noMovement).single.eventStatus,
        SafetyEventStatus.resolved,
      );
      // Still all night: not alerted at night.
      now = DateTime(2030, 1, 12, 3);
      await watch.checkNow();
      expect(stored(SafetyEventType.noMovement), hasLength(1));
    });

    test('a night\'s sleep is not "still": last moved at 10 pm, nothing at '
        '8 am; and no readings from the sensor means no alert', () async {
      now = DateTime(2030, 1, 10, 21);
      watch.attachUser('elder-1');
      await settle();
      await watch.setNoMovementAlert(true);
      now = DateTime(2030, 1, 10, 22);
      watch.recordSample([9.8, 11.5, 8.2]);
      // 8 a.m.: ten hours, but none of them waking hours.
      now = DateTime(2030, 1, 11, 8, 5);
      watch.recordSample([9.80, 9.81, 9.80]);
      await watch.checkNow();
      expect(stored(SafetyEventType.noMovement), isEmpty);
      // 2 p.m. the next day: six waking hours still, sensor working.
      now = DateTime(2030, 1, 11, 14, 5);
      watch.recordSample([9.80, 9.81, 9.80]);
      await watch.checkNow();
      expect(stored(SafetyEventType.noMovement), hasLength(1));
      expect(
        PhoneWatchViewModel.wakingTimeBetween(
          DateTime(2030, 1, 10, 22),
          DateTime(2030, 1, 11, 8),
        ),
        Duration.zero,
      );
    });

    test('without recent sensor readings nothing is concluded', () async {
      now = DateTime(2030, 1, 11, 8);
      watch.attachUser('elder-1');
      await settle();
      await watch.setNoMovementAlert(true);
      watch.recordSample([9.80, 9.81, 9.80]);
      // Seven waking hours later, but the sensor gave nothing since 8:00.
      now = DateTime(2030, 1, 11, 15);
      await watch.checkNow();
      expect(stored(SafetyEventType.noMovement), isEmpty);
    });
  });

  group('SOS robustness', () {
    EmergencyViewModel sos(SafetyEventRepository repo, ContactRepository c) =>
        EmergencyViewModel(
          safetyEventRepository: repo,
          contactRepository: c,
          settingsRepository: SettingsRepository(db),
          locationService: LocationService(
            FakeLocationExternal()..current = readingNear(),
          ),
          motionSensorService: MotionSensorService(FakeMotionSensorsExternal()),
          alarmService: AlarmService(
            NotificationService(FakeLocalNotificationsExternal()),
          ),
          voiceAssistanceService: VoiceAssistanceService(
            FakeTextToSpeechExternal(autoComplete: true),
          ),
          strings: () => _en,
          openUri: (_) async => true,
        )..attachUser('elder-1');

    setUp(() {
      EmergencyViewModel.eventRetryEvery = const Duration(milliseconds: 20);
      EmergencyViewModel.backupRetryEvery = const Duration(milliseconds: 20);
    });
    tearDown(() {
      EmergencyViewModel.eventRetryEvery = const Duration(seconds: 10);
      EmergencyViewModel.backupRetryEvery = const Duration(seconds: 30);
    });

    test('the SOS event cannot be saved: the contacts, call and SMS still '
        'work, and the event is saved on a retry', () async {
      final contacts = ContactRepository(db);
      await contacts.saveContact(
        buildContact(id: 'a', phone: '+60111111111', isPrimary: true),
      );
      final flaky = _FlakySos(db, failures: 1);
      final emergency = sos(flaky, contacts);
      addTearDown(emergency.dispose);
      await emergency.triggerManualSos();
      await settle();
      expect(emergency.phase, EmergencyPhase.active);
      expect(emergency.primaryContact?.phoneNumber, '+60111111111');
      expect(await emergency.sendSmsToContacts(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      await settle();
      expect(emergency.event, isNotNull);
      expect(stored(SafetyEventType.manualEmergency), hasLength(1));
    });

    test('backup caregivers: a failed first try is retried until it works, '
        'once', () async {
      final repo = _FlakySos(db, backupFailures: 1);
      final emergency = sos(repo, ContactRepository(db));
      addTearDown(emergency.dispose);
      await emergency.triggerManualSos();
      await settle();
      emergency.escalateNow();
      await settle();
      expect(repo.backupCalls, 1);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      await settle();
      expect(repo.backupCalls, 2, reason: 'retried once, then done');
      expect(repo.backupsAlerted, 1);
    });
  });

  test('SOS live location starts once GPS works, even if the first fix '
      'failed', () async {
    EmergencyViewModel.liveInterval = const Duration(milliseconds: 20);
    addTearDown(
      () => EmergencyViewModel.liveInterval = const Duration(seconds: 30),
    );
    final firestore = FakeFirebaseFirestore();
    final live = LiveLocationRepository(
      CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      ),
    );
    final gps = FakeLocationExternal(); // No fix yet.
    final emergency = EmergencyViewModel(
      safetyEventRepository: SafetyEventRepository(db),
      contactRepository: ContactRepository(db),
      settingsRepository: SettingsRepository(db),
      locationService: LocationService(gps),
      motionSensorService: MotionSensorService(FakeMotionSensorsExternal()),
      alarmService: AlarmService(
        NotificationService(FakeLocalNotificationsExternal()),
      ),
      voiceAssistanceService: VoiceAssistanceService(
        FakeTextToSpeechExternal(autoComplete: true),
      ),
      strings: () => _en,
      liveLocations: live,
    )..attachUser('elder-1');
    addTearDown(emergency.dispose);
    await emergency.triggerManualSos();
    await settle();
    expect(
      (await firestore.doc('live_locations/elder-1').get()).exists,
      isFalse,
    );
    gps.current = readingNear();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await settle();
    final shared = (await firestore.doc('live_locations/elder-1').get()).data();
    expect(shared?['isActive'], isTrue);
  });

  test('a resolution and a new event at the same time both survive', () async {
    final repo = SafetyEventRepository(db);
    final sosEvent = await repo.recordEvent(
      SafetyEvent(
        eventId: 'sos',
        elderlyUserId: 'elder-1',
        eventType: SafetyEventType.manualEmergency,
        triggerSource: 'manual',
        triggeredAt: DateTime(2030, 1, 1, 9),
        idempotencyKey: 'sos',
      ),
    );
    await Future.wait([
      repo.resolveEvent(sosEvent.eventId, DateTime(2030, 1, 1, 9, 5)),
      SafetyEventRepository(db).recordEvent(
        SafetyEvent(
          eventId: 'pill',
          elderlyUserId: 'elder-1',
          eventType: SafetyEventType.missedMedication,
          triggerSource: 'medication_reminder',
          triggeredAt: DateTime(2030, 1, 1, 9, 5),
          idempotencyKey: 'pill',
        ),
      ),
    ]);
    final reloaded = SafetyEventRepository(db);
    expect(
      reloaded.eventWithKey('sos')!.eventStatus,
      SafetyEventStatus.resolved,
    );
    expect(reloaded.eventWithKey('pill'), isNotNull);
  });

  group('SOS by SMS', () {
    test(
      'the SMS app opens for every emergency contact, with the map link',
      () async {
        final contacts = ContactRepository(db);
        await contacts.saveContact(
          buildContact(id: 'a', phone: '+60111111111', isPrimary: true),
        );
        await contacts.saveContact(
          buildContact(id: 'b', phone: '+60122222222'),
        );
        final opened = <Uri>[];
        final emergency = EmergencyViewModel(
          safetyEventRepository: SafetyEventRepository(
            db,
            elderlyName: () => 'Ah Kow',
          ),
          contactRepository: contacts,
          settingsRepository: SettingsRepository(db),
          locationService: LocationService(
            FakeLocationExternal()..current = readingNear(),
          ),
          motionSensorService: MotionSensorService(FakeMotionSensorsExternal()),
          alarmService: AlarmService(
            NotificationService(FakeLocalNotificationsExternal()),
          ),
          voiceAssistanceService: VoiceAssistanceService(
            FakeTextToSpeechExternal(autoComplete: true),
          ),
          strings: () => _en,
          openUri: (uri) async {
            opened.add(uri);
            return true;
          },
        )..attachUser('elder-1');
        await emergency.triggerManualSos();
        await settle();
        expect(await emergency.sendSmsToContacts(), isTrue);
        final uri = opened.single;
        expect(uri.scheme, 'sms');
        expect(uri.path, contains('+60111111111'));
        expect(uri.path, contains('+60122222222'));
        final body = Uri.decodeComponent(uri.query.replaceFirst('body=', ''));
        expect(body, startsWith('SOS from Ah Kow (PulseChat): I need help.'));
        expect(body, contains('https://maps.google.com/?q=3.139'));
        emergency.dispose();
      },
    );
  });

  group('Live location during an emergency', () {
    test('shared at once and every 30 s until resolved; the Safe Zone '
        'keeps its own sharing', () async {
      final firestore = FakeFirebaseFirestore();
      final live = LiveLocationRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      );
      final gps = FakeLocationExternal()..current = readingNear();
      final contacts = ContactRepository(db);
      await contacts.saveContact(buildContact(id: 'a', isPrimary: true));
      final emergency = EmergencyViewModel(
        safetyEventRepository: events,
        contactRepository: contacts,
        settingsRepository: SettingsRepository(db),
        locationService: LocationService(gps),
        motionSensorService: MotionSensorService(FakeMotionSensorsExternal()),
        alarmService: AlarmService(
          NotificationService(FakeLocalNotificationsExternal()),
        ),
        voiceAssistanceService: VoiceAssistanceService(
          FakeTextToSpeechExternal(autoComplete: true),
        ),
        strings: () => _en,
        liveLocations: live,
      )..attachUser('elder-1');
      Future<Map<String, dynamic>?> doc() async =>
          (await firestore.doc('live_locations/elder-1').get()).data();

      await emergency.triggerManualSos();
      await settle();
      expect(live.isSharingFor(LiveLocationReason.emergency), isTrue);
      expect((await doc())!['isActive'], isTrue);
      expect((await doc())!['latitude'], closeTo(readingNear().latitude, 1e-9));

      // Moved: the next share has the new place.
      gps.current = readingNear(metresNorth: 300);
      await Future<void>.delayed(
        EmergencyViewModel.liveInterval + const Duration(milliseconds: 200),
      );
      await settle();
      expect(
        (await doc())!['latitude'],
        closeTo(readingNear(metresNorth: 300).latitude, 1e-9),
      );

      // The Safe Zone shares too; ending the SOS leaves its sharing on.
      await live.share(
        LiveLocation(
          elderlyUserId: 'elder-1',
          latitude: 3.2,
          longitude: 101.7,
          updatedAt: DateTime.now(),
        ),
      );
      await emergency.resolve();
      await settle();
      expect(live.isSharingFor(LiveLocationReason.emergency), isFalse);
      expect((await doc())!['isActive'], isTrue);

      // Back inside the zone too: sharing ends.
      await live.stop('elder-1', DateTime.now());
      expect((await doc())!['isActive'], isFalse);
      emergency.dispose();
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  test('a high watch heart rate is a safety event caregivers can read', () {
    final event = SafetyEvent(
      eventId: 'e1',
      elderlyUserId: 'elder-1',
      eventType: SafetyEventType.highHeartRate,
      triggerSource: 'watch',
      triggeredAt: DateTime(2030, 1, 10, 15),
      idempotencyKey: 'elder-1-highHeartRate-1',
      detail: '142 bpm',
    );
    final back = SafetyEvent.fromMap(event.toMap());
    expect(back.eventType, SafetyEventType.highHeartRate);
    expect(back.detail, '142 bpm');
    expect(
      _en.caregiverAlertHighHeartRate('Ah Kow', '142 bpm'),
      "Ah Kow's watch measured a very high heart rate (142 bpm)",
    );
    expect(
      _en.highHeartRateTitle(142),
      'Your heart rate is very high: 142 bpm',
    );
    expect(
      lookupAppLocalizations(const Locale('ms')).highHeartRateTitle(142),
      'Denyutan jantung anda sangat tinggi: 142 dsm',
    );
  });
}
