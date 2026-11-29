import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Alert Delivery Repository/alert_delivery.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder.dart';
import 'package:smart_communication_app/Data_layer/service/Dialler Service/dialler.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Assistance Service/voice_assistance.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/Data_layer/service/Battery Service/battery.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Check Request ViewModel/check_request_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Medical Card ViewModel/medical_card_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Medicine Stock ViewModel/medicine_stock_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Phone Watch ViewModel/phone_watch_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

final _en = lookupAppLocalizations(const Locale('en'));

/// Fails to store the first [failures] events.
class _FlakyEvents extends SafetyEventRepository {
  _FlakyEvents(super.localDatabaseService);

  int failures = 1;

  @override
  Future<SafetyEvent> recordEvent(SafetyEvent event) {
    if (failures > 0) {
      failures--;
      throw Exception('not saved');
    }
    return super.recordEvent(event);
  }
}

/// Clearing a notification throws (e.g. the plugin is not ready).
class _BrokenNotifications extends NotificationService {
  _BrokenNotifications() : super(FakeLocalNotificationsExternal());

  @override
  Future<void> cancel(int id) => throw Exception('plugin not ready');
}

/// An answer write that never finishes (no network).
class _StalledRequests extends CheckRequestRepository {
  _StalledRequests(super.cloudDatabaseService);

  @override
  Future<bool> answer(CheckRequest request, CheckAnswer answer, DateTime at) =>
      Completer<bool>().future;
}

/// The first answer fails (no network), then works.
class _FailingOnceRequests extends CheckRequestRepository {
  _FailingOnceRequests(super.cloudDatabaseService);

  var failed = false;

  @override
  Future<bool> answer(CheckRequest request, CheckAnswer answer, DateTime at) {
    if (!failed) {
      failed = true;
      throw Exception('offline');
    }
    return super.answer(request, answer, at);
  }
}

/// The caregiver asks again just as the link is being revoked.
class _AskWhileRevoking extends CloudDatabaseService {
  _AskWhileRevoking(this.firestore)
    : super(FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore));

  final FakeFirebaseFirestore firestore;
  var asked = false;

  @override
  Future<void> setDocument(
    String path,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    if (path.startsWith('caregiver_links/') && !asked) {
      asked = true;
      await firestore.doc('check_requests/elder-1_carer-1').set({
        'linkId': 'elder-1_carer-1',
        'elderlyUserId': 'elder-1',
        'caregiverUserId': 'carer-1',
        'requestedAt': DateTime(2030, 1, 2).toIso8601String(),
      });
    }
    return super.setDocument(path, data, merge: merge);
  }
}

/// The caregiver asks during the revoke; then deleting fails.
class _AskThenFailDelete extends _AskWhileRevoking {
  _AskThenFailDelete(super.firestore);

  @override
  Future<void> deleteDocument(String path) =>
      throw Exception('permission-denied');
}

/// Deleting a document fails.
class _NoDeleteCloud extends CloudDatabaseService {
  _NoDeleteCloud(FakeFirebaseFirestore firestore)
    : super(FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore));

  @override
  Future<void> deleteDocument(String path) =>
      throw Exception('permission-denied');
}

/// Removing a contact fails.
class _NoRemoveContacts extends ContactRepository {
  _NoRemoveContacts(super.localDatabaseService);

  @override
  Future<void> removeContact(String elderlyUserId, String contactId) =>
      throw const ContactException(ContactError.notFound);
}

/// Saving a card takes a while.
class _SlowCards extends MedicalCardRepository {
  _SlowCards(super.localDatabaseService);

  final gate = Completer<void>();

  @override
  Future<void> save(String userId, MedicalCard card) async {
    await gate.future;
    await super.save(userId, card);
  }
}

void main() {
  late LocalDatabaseService db;
  late FakeFirebaseFirestore firestore;
  late CloudDatabaseService cloud;

  setUp(() async {
    db = await createTestDatabase();
    firestore = FakeFirebaseFirestore();
    cloud = CloudDatabaseService(
      FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
    );
  });

  CheckRequest question(DateTime at) => CheckRequest(
    linkId: 'elder-1_carer-1',
    elderlyUserId: 'elder-1',
    caregiverUserId: 'carer-1',
    caregiverName: 'Mei Ling',
    requestedAt: at,
  );

  group('"Are you OK?"', () {
    test(
      '"I need help" starts the SOS at once, even if the notification '
      'cannot be cleared and the answer never reaches the caregiver',
      () async {
        var sos = 0;
        final checks = CheckRequestViewModel(
          _StalledRequests(cloud),
          strings: () => _en,
          notifications: _BrokenNotifications(),
          onNeedHelp: () async => sos++,
        );
        addTearDown(checks.dispose);
        await checks.answer(question(DateTime(2030)), CheckAnswer.help);
        expect(sos, 1);
      },
    );

    test('an old card does not answer a newer question', () async {
      final repository = CheckRequestRepository(cloud);
      final first = question(DateTime(2030, 1, 1, 9));
      final second = question(DateTime(2030, 1, 1, 9, 30));
      await firestore.doc('check_requests/${first.linkId}').set({
        'linkId': first.linkId,
        'elderlyUserId': 'elder-1',
        'caregiverUserId': 'carer-1',
        'caregiverName': 'Mei Ling',
        'requestedAt': second.requestedAt.toIso8601String(),
        'answer': null,
        'answeredAt': null,
      });
      // The card still shows the 9:00 question.
      expect(
        await repository.answer(
          first,
          CheckAnswer.ok,
          DateTime(2030, 1, 1, 10),
        ),
        isFalse,
      );
      final stored =
          (await firestore.doc('check_requests/${first.linkId}').get()).data()!;
      expect(stored['answer'], isNull);
      // The current one is answered.
      expect(
        await repository.answer(
          second,
          CheckAnswer.ok,
          DateTime(2030, 1, 1, 10),
        ),
        isTrue,
      );
    });

    test('a question from an unlinked caregiver is not shown, and ending the '
        'link closes it', () async {
      var linked = true;
      final checks = CheckRequestViewModel(
        CheckRequestRepository(cloud),
        strings: () => _en,
        isLinked: (_) => linked,
      )..attachUser('elder-1', isElderly: true);
      addTearDown(checks.dispose);
      await firestore.doc('check_requests/elder-1_carer-1').set({
        'linkId': 'elder-1_carer-1',
        'elderlyUserId': 'elder-1',
        'caregiverUserId': 'carer-1',
        'caregiverName': 'Mei Ling',
        'requestedAt': DateTime(2030).toIso8601String(),
        'answer': null,
      });
      await settle();
      expect(checks.pending, hasLength(1));
      linked = false;
      expect(checks.pending, isEmpty);

      final link = CaregiverLink(
        elderlyUserId: 'elder-1',
        elderlyName: 'Ah Kow',
        caregiverUserId: 'carer-1',
        caregiverName: 'Mei Ling',
        caregiverEmail: 'meiling@example.com',
        trustedContactId: '',
        relationshipType: 'Daughter',
        status: CaregiverLinkStatus.accepted,
        createdAt: DateTime(2030),
      );
      await CaregiverLinkRepository(cloud).revoke(link);
      expect(
        (await firestore.doc('check_requests/elder-1_carer-1').get()).exists,
        isFalse,
      );
    });
  });

  group('"Are you OK?" from two caregivers', () {
    Future<void> ask(String carer, DateTime at) =>
        firestore.doc('check_requests/elder-1_$carer').set({
          'linkId': 'elder-1_$carer',
          'elderlyUserId': 'elder-1',
          'caregiverUserId': carer,
          'caregiverName': carer,
          'requestedAt': at.toIso8601String(),
          'answer': null,
        });

    test('each has its own notification; a question asked while the app '
        'was closed is announced once, also after a restart', () async {
      final notes = FakeLocalNotificationsExternal();
      final store = <String, Set<String>>{};
      CheckRequestViewModel build() => CheckRequestViewModel(
        CheckRequestRepository(cloud),
        strings: () => _en,
        notifications: NotificationService(notes),
        loadAnnounced: (u) => {...?store[u]},
        saveAnnounced: (u, keys) async => store[u] = keys,
      )..attachUser('elder-1', isElderly: true);
      // Asked while the app was closed.
      await ask('carer-1', DateTime(2030, 1, 1, 9));
      final checks = build();
      addTearDown(checks.dispose);
      await settle();
      expect(notes.safetyAlerts, hasLength(1));
      await ask('carer-2', DateTime(2030, 1, 1, 9, 5));
      await settle();
      expect(notes.safetyAlerts, hasLength(2));
      expect(
        notes.safetyAlerts.map((a) => a.id).toSet(),
        hasLength(2),
        reason: 'one notification each',
      );
      // Opened again: nothing announced twice.
      final again = build();
      addTearDown(again.dispose);
      await settle();
      expect(notes.safetyAlerts, hasLength(2));
    });

    test('the elderly user sees when an answer did not reach the caregiver, '
        'and can send it again', () async {
      await ask('carer-1', DateTime(2030, 1, 1, 9));
      final failing = _FailingOnceRequests(cloud);
      final checks = CheckRequestViewModel(failing, strings: () => _en)
        ..attachUser('elder-1', isElderly: true);
      addTearDown(checks.dispose);
      await settle();
      final request = checks.pending.single;
      await checks.answer(request, CheckAnswer.ok);
      await settle();
      expect(checks.deliveryOf(request), CheckAnswerDelivery.failed);
      await checks.retry(request);
      await settle();
      expect(checks.deliveryOf(request), CheckAnswerDelivery.sent);
      final stored =
          (await firestore.doc('check_requests/elder-1_carer-1').get()).data()!;
      expect(stored['answer'], 'ok');
    });
  });

  test('a question that loads before the links is announced once when they '
      'arrive', () async {
    final notes = FakeLocalNotificationsExternal();
    var linked = false;
    final checks = CheckRequestViewModel(
      CheckRequestRepository(cloud),
      strings: () => _en,
      notifications: NotificationService(notes),
      isLinked: (_) => linked,
    )..attachUser('elder-1', isElderly: true);
    addTearDown(checks.dispose);
    await firestore.doc('check_requests/elder-1_carer-1').set({
      'linkId': 'elder-1_carer-1',
      'elderlyUserId': 'elder-1',
      'caregiverUserId': 'carer-1',
      'caregiverName': 'Mei Ling',
      'requestedAt': DateTime(2030).toIso8601String(),
      'answer': null,
    });
    await settle();
    expect(notes.safetyAlerts, isEmpty, reason: 'links not loaded yet');
    linked = true;
    checks.linksChanged();
    checks.linksChanged();
    await settle();
    expect(notes.safetyAlerts, hasLength(1));
  });

  test('unlinking one of two caregivers clears only that one\'s '
      'notification', () async {
    final notes = FakeLocalNotificationsExternal();
    final linked = {'elder-1_carer-1', 'elder-1_carer-2'};
    final checks = CheckRequestViewModel(
      CheckRequestRepository(cloud),
      strings: () => _en,
      notifications: NotificationService(notes),
      isLinked: linked.contains,
    )..attachUser('elder-1', isElderly: true);
    addTearDown(checks.dispose);
    for (final carer in ['carer-1', 'carer-2']) {
      await firestore.doc('check_requests/elder-1_$carer').set({
        'linkId': 'elder-1_$carer',
        'elderlyUserId': 'elder-1',
        'caregiverUserId': carer,
        'caregiverName': carer,
        'requestedAt': DateTime(2030).toIso8601String(),
        'answer': null,
      });
    }
    await settle();
    expect(notes.safetyAlerts, hasLength(2));
    notes.cancelled.clear();
    linked.remove('elder-1_carer-2');
    checks.linksChanged();
    await settle();
    expect(notes.cancelled, [
      NotificationService.checkRequestIdFor('elder-1_carer-2'),
    ]);
  });

  test(
    'a question sent while the link is being revoked is removed too',
    () async {
      final link = CaregiverLink(
        elderlyUserId: 'elder-1',
        elderlyName: 'Ah Kow',
        caregiverUserId: 'carer-1',
        caregiverName: 'Mei Ling',
        caregiverEmail: 'meiling@example.com',
        trustedContactId: '',
        relationshipType: 'Daughter',
        status: CaregiverLinkStatus.accepted,
        createdAt: DateTime(2030),
      );
      await firestore.doc('caregiver_links/${link.linkId}').set(link.toMap());
      final racing = _AskWhileRevoking(firestore);
      await CaregiverLinkRepository(racing).revoke(link);
      // The second clean-up runs on its own after the revoke.
      await settle();
      expect(racing.asked, isTrue);
      expect(
        (await firestore.doc('check_requests/${link.linkId}').get()).exists,
        isFalse,
      );
    },
  );

  test('unlinking succeeds once revoked, even if the later clean-up '
      'fails', () async {
    final link = CaregiverLink(
      elderlyUserId: 'elder-1',
      elderlyName: 'Ah Kow',
      caregiverUserId: 'carer-1',
      caregiverName: 'Mei Ling',
      caregiverEmail: 'meiling@example.com',
      trustedContactId: '',
      relationshipType: 'Daughter',
      status: CaregiverLinkStatus.accepted,
      createdAt: DateTime(2030),
    );
    await firestore.doc('caregiver_links/${link.linkId}').set(link.toMap());
    final cloudy = _AskThenFailDelete(firestore);
    await CaregiverLinkRepository(cloudy).revoke(link);
    final stored = (await firestore.doc('caregiver_links/${link.linkId}').get())
        .data()!;
    expect(stored['status'], 'revoked');
  });

  test('after a restart, an old notification of an unlinked caregiver is '
      'cleared once the links have loaded', () async {
    final notes = FakeLocalNotificationsExternal();
    var ready = false;
    final checks = CheckRequestViewModel(
      CheckRequestRepository(cloud),
      strings: () => _en,
      notifications: NotificationService(notes),
      isLinked: (_) => false,
      // Announced before the app was closed.
      loadAnnounced: (_) => {'elder-1_carer-1/2030-01-01T09:00:00.000'},
      saveAnnounced: (_, _) async {},
      linksReady: () => ready,
    )..attachUser('elder-1', isElderly: true);
    addTearDown(checks.dispose);
    await settle();
    expect(notes.cancelled, isEmpty, reason: 'links not loaded yet');
    ready = true;
    checks.linksChanged();
    await settle();
    expect(notes.cancelled, [
      NotificationService.checkRequestIdFor('elder-1_carer-1'),
    ]);
  });

  test(
    'if the question cannot be closed, the link is not revoked either',
    () async {
      final link = CaregiverLink(
        elderlyUserId: 'elder-1',
        elderlyName: 'Ah Kow',
        caregiverUserId: 'carer-1',
        caregiverName: 'Mei Ling',
        caregiverEmail: 'meiling@example.com',
        trustedContactId: '',
        relationshipType: 'Daughter',
        status: CaregiverLinkStatus.accepted,
        createdAt: DateTime(2030),
      );
      await firestore.doc('caregiver_links/${link.linkId}').set(link.toMap());
      await firestore.doc('check_requests/${link.linkId}').set({
        'linkId': link.linkId,
        'elderlyUserId': 'elder-1',
        'caregiverUserId': 'carer-1',
        'requestedAt': DateTime(2030).toIso8601String(),
      });
      final broken = _NoDeleteCloud(firestore);
      await expectLater(
        CaregiverLinkRepository(broken).revoke(link),
        throwsException,
      );
      final stored =
          (await firestore.doc('caregiver_links/${link.linkId}').get()).data()!;
      expect(stored['status'], 'accepted');
    },
  );

  test('an alert resolved while its delivery update failed is resolved for '
      'the caregiver when the app publishes again', () async {
    final link = CaregiverLink(
      elderlyUserId: 'elder-1',
      elderlyName: 'Ah Kow',
      caregiverUserId: 'carer-1',
      caregiverName: 'Mei Ling',
      caregiverEmail: 'meiling@example.com',
      trustedContactId: '',
      relationshipType: 'Daughter',
      status: CaregiverLinkStatus.accepted,
      createdAt: DateTime(2030),
    );
    await firestore.doc('caregiver_links/${link.linkId}').set(link.toMap());
    final deliveries = AlertDeliveryRepository(
      cloud,
      CaregiverLinkRepository(cloud),
    );
    final event = SafetyEvent(
      eventId: 'e1',
      elderlyUserId: 'elder-1',
      eventType: SafetyEventType.manualEmergency,
      triggerSource: 'test',
      triggeredAt: DateTime(2030, 1, 1, 9),
      idempotencyKey: 'e1',
    );
    await deliveries.publish(event, elderlyName: 'Ah Kow');
    // Resolved on the phone; the caregiver's delivery was not updated.
    final resolved = event.copyWith(
      eventStatus: SafetyEventStatus.resolved,
      resolvedAt: DateTime(2030, 1, 1, 9, 10),
    );
    // Reopened and reconnected: published again.
    await deliveries.publish(resolved, elderlyName: 'Ah Kow');
    final stored = await firestore
        .collection('safety_events/e1/deliveries')
        .get();
    expect(stored.docs, hasLength(1));
    expect(stored.docs.single.data()['eventResolvedAt'], isNotNull);
  });

  test('an edit that cannot be scheduled keeps the old alarm', () async {
    final notes = FakeLocalNotificationsExternal();
    final service = NotificationService(notes);
    await service.initialise();
    final reminders = ReminderRepository(db, service);
    final pill = buildReminder(
      start: DateTime.now().add(const Duration(days: 1)),
      recurrence: ReminderRecurrence.daily,
    );
    const content = NotificationContent(
      title: 'Pill',
      body: 'Medication',
      doneActionLabel: 'Taken',
      snoozeActionLabel: 'Snooze',
    );
    await reminders.saveReminder(pill, content);
    expect(notes.scheduled, contains(pill.mainNotificationId));
    notes.failSchedule = true;
    await expectLater(
      reminders.saveReminder(
        pill.copyWith(
          startDateTime: pill.startDateTime.add(const Duration(hours: 2)),
        ),
        content,
      ),
      throwsA(isA<ReminderException>()),
    );
    expect(notes.cancelled, isNot(contains(pill.mainNotificationId)));
    expect(notes.scheduled, contains(pill.mainNotificationId));
  });

  test(
    'another account cannot replay what was read for the previous one',
    () async {
      final tts = FakeTextToSpeechExternal(autoComplete: true);
      final voice = VoiceAssistanceService(tts);
      voice.speak('Message from Mei Ling: your PIN is 1234');
      await settle();
      expect(voice.canReplay, isTrue);
      await voice.forget();
      expect(voice.canReplay, isFalse);
    },
  );

  test('a contact that cannot be removed stays the primary contact', () async {
    final contacts = _NoRemoveContacts(db);
    await contacts.saveContact(
      buildContact(id: 'a', phone: '+60111111111', isPrimary: true),
    );
    await contacts.saveContact(buildContact(id: 'b', phone: '+60122222222'));
    final list = ContactListViewModel(
      contacts,
      DiallerService(FakePhoneDiallerExternal()),
    );
    final all = await contacts.getActiveContacts('elder-1');
    final a = all.firstWhere((c) => c.contactId == 'a');
    final b = all.firstWhere((c) => c.contactId == 'b');
    expect(await list.remove(a, newPrimary: b), isNotNull);
    final after = await contacts.getActiveContacts('elder-1');
    expect(after.firstWhere((c) => c.contactId == 'a').isPrimary, isTrue);
    expect(after.firstWhere((c) => c.contactId == 'b').isPrimary, isFalse);
  });

  test('two quick changes to a caregiver\'s alerts keep both', () async {
    final links = CaregiverLinkRepository(cloud);
    final link = CaregiverLink(
      elderlyUserId: 'elder-1',
      elderlyName: 'Ah Kow',
      caregiverUserId: 'carer-1',
      caregiverName: 'Mei Ling',
      caregiverEmail: 'meiling@example.com',
      trustedContactId: '',
      relationshipType: 'Daughter',
      status: CaregiverLinkStatus.accepted,
      createdAt: DateTime(2030),
    );
    await firestore.doc('caregiver_links/${link.linkId}').set(link.toMap());
    // Both start from the same (old) copy on screen.
    await links.setAlertPreferences(link, wellbeingSharing: true);
    await links.setAlertPreferences(link, safeZoneAlerts: false);
    final stored = (await firestore.doc('caregiver_links/${link.linkId}').get())
        .data()!;
    expect(stored['wellbeingSharingEnabled'], isTrue);
    expect(stored['safeZoneAlertEnabled'], isFalse);
  });

  test(
    'a card saved while another user signs in is not shown to them',
    () async {
      final cards = _SlowCards(db);
      await MedicalCardRepository(db)
          .save('user-b', const MedicalCard(allergies: 'None'));
      final medical = MedicalCardViewModel(
        cards,
        reminderMedicines: () => const [],
      )..attachUser('user-a');
      final saving = medical.save(const MedicalCard(allergies: 'Penicillin'));
      medical.attachUser('user-b');
      cards.gate.complete();
      await saving;
      expect(medical.card.allergies, 'None');
      expect(
        MedicalCardRepository(db).cardFor('user-a').allergies,
        'Penicillin',
      );
    },
  );

  group('Medicine stock', () {
    final pill = buildReminder(
      title: 'Amlodipine',
      start: DateTime(2030, 1, 1, 9),
      recurrence: ReminderRecurrence.daily,
    );

    test(
      'the same dose is taken off once, even after an interruption',
      () async {
        final stock = MedicineStockViewModel(
          MedicineStockRepository(db),
          safetyEvents: SafetyEventRepository(db),
          strings: () => _en,
        );
        await stock.setStock(pill, left: 10);
        await stock.doseTaken(pill, occurrenceId: 'dose-1');
        // Run again (the pending flag was not cleared in time).
        await stock.doseTaken(pill, occurrenceId: 'dose-1');
        expect(stock.stockOf(pill.reminderId)!.left, 9);
        // Reopened: the record knows the dose too.
        final reopened = MedicineStockViewModel(
          MedicineStockRepository(db),
          safetyEvents: SafetyEventRepository(db),
          strings: () => _en,
        );
        await reopened.doseTaken(pill, occurrenceId: 'dose-1');
        expect(reopened.stockOf(pill.reminderId)!.left, 9);
        await reopened.doseTaken(pill, occurrenceId: 'dose-2');
        expect(reopened.stockOf(pill.reminderId)!.left, 8);
      },
    );

    test('a running-low alert that fails to save is tried again', () async {
      final events = _FlakyEvents(db);
      final stock = MedicineStockViewModel(
        MedicineStockRepository(db),
        safetyEvents: events,
        strings: () => _en,
      );
      await stock.setStock(pill, left: 3);
      expect(stock.stockOf(pill.reminderId)!.lowNotified, isFalse);
      await stock.doseTaken(pill, occurrenceId: 'dose-1');
      final low = [
        for (final map in db.getCollection('safety_events'))
          if (map['eventType'] == SafetyEventType.medicineRunningLow.name) map,
      ];
      expect(low, hasLength(1));
      expect(stock.stockOf(pill.reminderId)!.lowNotified, isTrue);
    });

    test('days left count whole doses only', () async {
      final stock = MedicineStockViewModel(
        MedicineStockRepository(db),
        safetyEvents: SafetyEventRepository(db),
        strings: () => _en,
      );
      final weekly = buildReminder(
        id: 'w',
        title: 'Weekly pill',
        start: DateTime(2030, 1, 1, 9),
        recurrence: ReminderRecurrence.weekly,
      );
      await stock.setStock(weekly, left: 1, perDose: 2);
      expect(stock.daysLeft(weekly), 0);
      await stock.setStock(weekly, left: 5, perDose: 2);
      expect(stock.daysLeft(weekly), 14);
    });
  });

  test(
    'a low-battery alert that fails to save is sent on the next check',
    () async {
      final events = _FlakyEvents(db);
      final battery = FakeBatteryExternal()..percent = 12;
      final watch = PhoneWatchViewModel(
        settings: SettingsRepository(db),
        safetyEvents: events,
        strings: () => _en,
        battery: BatteryService(battery),
        notifications: NotificationService(FakeLocalNotificationsExternal()),
        clock: () => DateTime(2030, 1, 10, 9),
      );
      addTearDown(watch.dispose);
      watch.attachUser('elder-1');
      await settle();
      // The first save fails (on whichever check comes first).
      try {
        await watch.checkNow();
      } catch (_) {}
      expect(events.failures, 0);
      await watch.checkNow();
      await watch.checkNow();
      final low = [
        for (final map in db.getCollection('safety_events'))
          if (map['eventType'] == SafetyEventType.lowBattery.name) map,
      ];
      expect(low, hasLength(1));
    },
  );
}
