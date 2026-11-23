import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/phone_directory.dart';
import 'package:smart_communication_app/Data_layer/repository/Alert Delivery Repository/alert_delivery.dart';
import 'package:smart_communication_app/Data_layer/repository/Chatbot Repository/chatbot_engine.dart';
import 'package:smart_communication_app/Data_layer/service/Dialler Service/dialler.dart';
import 'package:smart_communication_app/Data_layer/service/Map Service/map.dart';
import 'package:smart_communication_app/Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Check Request ViewModel/check_request_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

/// One phone running the app against a shared (in-memory) Firestore.
class _Phone {
  _Phone(this.firestore, {MockFirebaseAuth? auth})
    : auth = auth ?? MockFirebaseAuth();

  final FakeFirebaseFirestore firestore;
  final MockFirebaseAuth auth;
  final tts = FakeTextToSpeechExternal(autoComplete: true);
  final notifications = FakeLocalNotificationsExternal();
  final dialler = FakePhoneDiallerExternal();
  late final AppDependencies app;

  String get uid => app.authViewModel.currentUser!.userId;

  Future<void> start() async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: notifications,
      textToSpeechExternal: tts,
      locationExternal: FakeLocationExternal()..current = readingNear(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      phoneDiallerExternal: dialler,
      firebaseExternal: FirebaseExternal(auth: auth, firestore: firestore),
      wellbeingPublishDelay: Duration.zero,
    );
  }

  Future<void> register(
    String name,
    String email,
    UserRole role, {
    String phone = '',
  }) async {
    expect(
      await app.authViewModel.register(
        name: name,
        age: role == UserRole.elderly ? 75 : 45,
        role: role,
        email: email,
        password: 'secret1',
        phoneNumber: phone,
      ),
      isTrue,
    );
    await settle();
  }

  Future<void> addContact(
    String name,
    String relationship,
    String phone,
  ) async {
    final form =
        app.createContactFormViewModel(elderlyUserId: uid, isInitialSetup: true)
          ..name = name
          ..phone = phone
          ..setRelationship(relationship)
          ..setPrimary(true);
    expect(await form.save(), isTrue);
    await settle();
  }
}

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() => firestore = FakeFirebaseFirestore());

  caregiverNotificationTests();

  group('accounts (Firebase Authentication)', () {
    test('registration stores users/{uid} and a directory entry', () async {
      final phone = _Phone(firestore);
      await phone.start();
      await phone.register('Ah Kow', 'AhKow@Example.com ', UserRole.elderly);

      final account = (await firestore.doc('users/${phone.uid}').get()).data();
      expect(account!['name'], 'Ah Kow');
      expect(account['email'], 'ahkow@example.com');
      final directory = await firestore
          .doc('user_directory/ahkow@example.com')
          .get();
      expect(directory.data(), {
        'userId': phone.uid,
        'name': 'Ah Kow',
        'role': 'elderly',
      });
      await phone.app.authViewModel.logout();
    });

    test('Firebase errors become the app\'s own errors', () async {
      final mockAuth = MockFirebaseAuth();
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(mockAuth)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(mockAuth)
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));
      final phone = _Phone(firestore, auth: mockAuth);
      await phone.start();
      final auth = phone.app.authViewModel;
      expect(await auth.login(email: 'a@b.com', password: 'wrong1'), isFalse);
      expect(auth.error, AuthError.invalidCredentials);
      expect(
        await auth.register(
          name: 'A',
          age: 70,
          role: UserRole.elderly,
          email: 'a@b.com',
          password: 'secret1',
        ),
        isFalse,
      );
      expect(auth.error, AuthError.emailInUse);
    });
  });

  test('one phone number, one account: a second account with the same '
      'number is refused, at sign-up and in Edit info', () async {
    final first = _Phone(firestore);
    await first.start();
    await first.register(
      'Mei Ling',
      'meiling@example.com',
      UserRole.caregiver,
      phone: '012-345 6789',
    );

    final second = _Phone(firestore);
    await second.start();
    final auth = second.app.authViewModel;
    expect(
      await auth.register(
        name: 'Wihher',
        age: 45,
        role: UserRole.caregiver,
        email: 'wihher@example.com',
        password: 'secret1',
        phoneNumber: '+60 12-345 6789',
      ),
      isFalse,
    );
    expect(auth.error, AuthError.phoneInUse);
    expect(auth.currentUser, isNull);
    // Mei Ling still owns the number.
    final entry = await firestore.doc('phone_directory/+60123456789').get();
    expect(entry.data()!['name'], 'Mei Ling');

    // With another number it works; changing to Mei Ling's is refused.
    expect(
      await auth.register(
        name: 'Wihher',
        age: 45,
        role: UserRole.caregiver,
        email: 'wihher@example.com',
        password: 'secret1',
        phoneNumber: '014-773 8422',
      ),
      isTrue,
    );
    expect(
      await auth.updateDetails(
        name: 'Wihher',
        age: 45,
        phoneNumber: '012-345 6789',
      ),
      isFalse,
    );
    expect(auth.error, AuthError.phoneInUse);
    expect(auth.currentUser!.phoneNumber, '+60147738422');
    await first.app.authViewModel.logout();
    await auth.logout();
  });

  test('records sync to Firestore and come back on a new phone', () async {
    final auth = MockFirebaseAuth();
    // Mei Ling has an account: only PulseChat accounts can be added.
    final carer = _Phone(firestore);
    await carer.start();
    await carer.register(
      'Mei Ling',
      'meiling@example.com',
      UserRole.caregiver,
      phone: '012-345 6789',
    );
    final first = _Phone(firestore, auth: auth);
    await first.start();
    await first.register('Ah Kow', 'ahkow@example.com', UserRole.elderly);
    await first.addContact('Mei Ling', 'Daughter', '0123456789');
    await first.app.userProfileViewModel.setPreferredName('Uncle Kow');
    await first.app.userProfileViewModel.setTextSize(TextSizePreference.large);
    await settle();
    final uid = first.uid;

    final contacts = await firestore
        .collection('users/$uid/trusted_contacts')
        .get();
    expect(contacts.docs.single.data()['name'], 'Mei Ling');

    // Same account, new phone with an empty device database.
    final second = _Phone(firestore, auth: auth);
    await second.start();
    await second.app.authViewModel.restoreSession();
    await settle();
    expect(second.app.contactListViewModel.contacts.single.name, 'Mei Ling');
    expect(second.app.contactListViewModel.hasEmergencyContact, isTrue);
    // The profile is restored from user_profiles/{uid} (a single read).
    expect(second.app.userProfileViewModel.preferredName, 'Uncle Kow');
    expect(
      second.app.userProfileViewModel.textScale,
      TextSizePreference.large.factor,
    );
    await second.app.authViewModel.logout();
  });

  group('caregiver links (UC-04 A10, A11)', () {
    late _Phone elderly;
    late _Phone caregiver;

    setUp(() async {
      elderly = _Phone(firestore);
      await elderly.start();
      await elderly.register(
        'Ah Kow',
        'ahkow@example.com',
        UserRole.elderly,
        phone: '012-777 8888',
      );
      // Mei Ling registers first: only PulseChat accounts can be added.
      caregiver = _Phone(firestore);
      await caregiver.start();
      await caregiver.register(
        'Mei Ling',
        'meiling@example.com',
        UserRole.caregiver,
        phone: '012-345 6789',
      );
      await elderly.addContact('Mei Ling', 'Daughter', '0123456789');
    });

    tearDown(() async {
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    /// Mei Ling asks to link as Ah Kow's daughter; Ah Kow approves.
    Future<void> link() async {
      expect(
        await caregiver.app.caregiverHomeViewModel.requestLink(
          elderlyEmail: 'ahkow@example.com',
          phone: '+60123456789',
          relationship: 'Daughter',
        ),
        isNull,
      );
      await settle();
      final links = elderly.app.caregiverLinkViewModel;
      expect(await links.approve(links.requests.single), isNull);
      await settle();
    }

    test('the elderly user invites a caregiver from their contacts; the '
        'caregiver accepts and they are connected', () async {
      final links = elderly.app.caregiverLinkViewModel;
      final home = caregiver.app.caregiverHomeViewModel;
      final contact = elderly.app.contactListViewModel.contacts.single;
      // Found by the contact's number in the phone directory.
      final account = DirectoryEntry(
        userId: caregiver.uid,
        name: 'Mei Ling',
        role: UserRole.caregiver,
      );

      expect(await links.invite(contact, account), isNull);
      await settle();
      // Waiting for Mei Ling, not a request for Ah Kow to approve.
      expect(links.requests, isEmpty);
      expect(links.invitationFor(contact), isNotNull);
      final entry = elderly.app.contactListViewModel.entries.single;
      expect(entry.invitation, isNotNull);
      expect(entry.isLinked, isFalse);

      // Mei Ling is asked, on her Home.
      expect(home.pendingRequests, isEmpty);
      final invitation = home.invitations.single;
      expect(invitation.elderlyName, 'Ah Kow');
      expect(invitation.relationshipType, 'Daughter');
      expect(invitation.elderlyPhone, '+60127778888');

      expect(await home.answerInvitation(invitation, accept: true), isTrue);
      await settle();
      final linked = home.linkedElderly.single;
      expect(linked.elderlyName, 'Ah Kow');
      expect(linked.caregiverEmail, 'meiling@example.com');
      // Ah Kow's contact is now the linked caregiver: chat, alerts, calls.
      expect(links.linkFor(contact)!.isAccepted, isTrue);
      expect(elderly.app.contactListViewModel.entries.single.isLinked, isTrue);
      expect(elderly.app.messagingViewModel.conversations, hasLength(1));
      expect(
        await links.invite(contact, account),
        CaregiverLinkError.alreadyLinked,
      );
    });

    test('one caregiver looks after several elderly people (by request '
        'and by invitation), each with their own chat and alerts', () async {
      final home = caregiver.app.caregiverHomeViewModel;
      // Ah Kow: Mei Ling asks, he approves.
      await link();

      // Ah Lian (her mother-in-law) invites Mei Ling from her contacts.
      final inLaw = _Phone(firestore);
      await inLaw.start();
      await inLaw.register(
        'Ah Lian',
        'ahlian@example.com',
        UserRole.elderly,
        phone: '013-555 0000',
      );
      await inLaw.addContact('Mei Ling', 'Daughter-in-law', '0123456789');
      final contact = inLaw.app.contactListViewModel.contacts.single;
      expect(
        await inLaw.app.caregiverLinkViewModel.invite(
          contact,
          DirectoryEntry(
            userId: caregiver.uid,
            name: 'Mei Ling',
            role: UserRole.caregiver,
          ),
        ),
        isNull,
      );
      await settle();
      expect(
        await home.answerInvitation(home.invitations.single, accept: true),
        isTrue,
      );
      await settle();

      expect([for (final l in home.linkedElderly) l.elderlyName]..sort(), [
        'Ah Kow',
        'Ah Lian',
      ]);
      expect(caregiver.app.messagingViewModel.conversations, hasLength(2));
      await inLaw.app.authViewModel.logout();
    });

    test('an invitation can be taken back or declined; inviting someone who '
        'already asked approves their request', () async {
      final links = elderly.app.caregiverLinkViewModel;
      final home = caregiver.app.caregiverHomeViewModel;
      final contact = elderly.app.contactListViewModel.contacts.single;
      final account = DirectoryEntry(
        userId: caregiver.uid,
        name: 'Mei Ling',
        role: UserRole.caregiver,
      );

      // Taken back before Mei Ling answers.
      await links.invite(contact, account);
      await settle();
      expect(
        await links.cancelInvitation(links.invitationFor(contact)!),
        isNull,
      );
      await settle();
      expect(home.invitations, isEmpty);

      // Invited again, and declined.
      expect(await links.invite(contact, account), isNull);
      await settle();
      expect(
        await home.answerInvitation(home.invitations.single, accept: false),
        isTrue,
      );
      await settle();
      expect(home.linkedElderly, isEmpty);
      expect(links.invitationFor(contact), isNull);

      // Mei Ling asks herself; Ah Kow's "Invite" just approves it.
      await home.requestLink(
        elderlyEmail: 'ahkow@example.com',
        phone: '+60123456789',
        relationship: 'Daughter',
      );
      await settle();
      expect(links.requests, hasLength(1));
      expect(await links.invite(contact, account), isNull);
      await settle();
      expect(home.linkedElderly, hasLength(1));

      // Only caregiver accounts can be invited.
      expect(
        await links.invite(
          contact,
          const DirectoryEntry(
            userId: 'someone',
            name: 'Ah Lian',
            role: UserRole.elderly,
          ),
        ),
        CaregiverLinkError.notCaregiverAccount,
      );
    });

    test(
      'a shared well-being summary reaches the caregiver, without chat text',
      () async {
        expect(
          await caregiver.app.caregiverHomeViewModel.requestLink(
            elderlyEmail: 'ahkow@example.com',
            phone: '+60123456789',
            relationship: 'Daughter',
          ),
          isNull,
        );
        await settle();
        final links = elderly.app.caregiverLinkViewModel;
        expect(
          await links.approve(links.requests.single, shareWellbeing: true),
          isNull,
        );
        await settle();
        expect(links.isSharingWellbeing, isTrue);

        await elderly.app.chatbotViewModel.send('I feel lonely today');
        await settle();
        await settle();

        final home = caregiver.app.caregiverHomeViewModel;
        final link = home.linkedElderly.single;
        final summary = home.wellbeingOf(link);
        expect(summary, isNotNull);
        expect(summary!.moods.first.emotion, ChatbotEmotion.lonely);
        expect(summary.lastActiveAt, isNotNull);
        final stored = await firestore
            .doc('wellbeing_summaries/${elderly.uid}')
            .get();
        expect(stored.data().toString(), isNot(contains('lonely today')));

        // Switched off: the summary is removed and no longer shown.
        expect(
          await links.setAlertPreferences(
            links.links.single,
            wellbeingSharing: false,
          ),
          isNull,
        );
        await settle();
        await settle();
        expect(
          (await firestore.doc('wellbeing_summaries/${elderly.uid}').get())
              .exists,
          isFalse,
        );
        expect(home.wellbeingOf(home.linkedElderly.single), isNull);
      },
    );

    test(
      'the caregiver can call the elderly user who shared a number',
      () async {
        expect(
          await caregiver.app.caregiverHomeViewModel.requestLink(
            elderlyEmail: 'ahkow@example.com',
            phone: '+60123456789',
            relationship: 'Daughter',
          ),
          isNull,
        );
        await settle();
        final links = elderly.app.caregiverLinkViewModel;
        // The number comes from Ah Kow's account; approving shares it.
        expect(links.myPhone, '+60127778888');
        expect(await links.approve(links.requests.single), isNull);
        await settle();

        final home = caregiver.app.caregiverHomeViewModel;
        final link = home.linkedElderly.single;
        expect(link.elderlyPhone, '+60127778888');
        expect(home.linkById(link.linkId), isNotNull);
        expect(await home.callElderly(link), isTrue);
        expect(caregiver.dialler.dialled, ['+60127778888']);
        // Without a shared number there is nothing to call.
        expect(
          await home.callElderly(link.copyWith(elderlyPhone: '')),
          isFalse,
        );

        // A new number in Ah Kow's profile reaches Mei Ling too.
        await links.updateMyPhone('013-555 0000');
        await settle();
        expect(home.linkedElderly.single.elderlyPhone, '+60135550000');
      },
    );

    test('link request errors are reported, not guessed', () async {
      final home = caregiver.app.caregiverHomeViewModel;
      Future<CaregiverLinkError?> request(String email) => home.requestLink(
        elderlyEmail: email,
        phone: '+60123456789',
        relationship: 'Daughter',
      );
      expect(
        await request('nobody@example.com'),
        CaregiverLinkError.accountNotFound,
      );
      expect(
        await request('meiling@example.com'),
        CaregiverLinkError.ownAccount,
      );
      final other = _Phone(firestore);
      await other.start();
      await other.register('Ali', 'ali@example.com', UserRole.caregiver);
      expect(
        await request('ali@example.com'),
        CaregiverLinkError.notElderlyAccount,
      );
      await other.app.authViewModel.logout();
    });

    test('requested → approved → revoked', () async {
      final home = caregiver.app.caregiverHomeViewModel;
      final links = elderly.app.caregiverLinkViewModel;
      final contact = elderly.app.contactListViewModel.contacts.single;
      expect(
        await home.requestLink(
          elderlyEmail: 'AhKow@example.com',
          phone: '+60123456789',
          relationship: 'Daughter',
        ),
        isNull,
      );
      await settle();
      expect(home.pendingRequests.single.elderlyName, 'Ah Kow');
      expect(
        await home.requestLink(
          elderlyEmail: 'ahkow@example.com',
          phone: '+60123456789',
          relationship: 'Daughter',
        ),
        CaregiverLinkError.alreadyLinked,
      );

      final request = links.requests.single;
      expect(request.caregiverName, 'Mei Ling');
      expect(request.relationshipType, 'Daughter');
      expect(links.linkFor(contact), isNull, reason: 'pending: no contact');
      expect(await links.approve(request), isNull);
      await settle();
      expect(home.linkedElderly.single.elderlyName, 'Ah Kow');
      // Same phone number: the existing contact is reused, not duplicated.
      expect(elderly.app.contactListViewModel.contacts, hasLength(1));
      expect(links.linkFor(contact)!.status, CaregiverLinkStatus.accepted);

      await links.revoke(links.linkFor(contact)!);
      await settle();
      expect(home.linkedElderly, isEmpty);
      expect(links.linkFor(contact)!.status, CaregiverLinkStatus.revoked);
    });

    test('a second caregiver with the same number is listed by their own '
        'name, not under the first one', () async {
      final links = elderly.app.caregiverLinkViewModel;
      final contactList = elderly.app.contactListViewModel;
      await caregiver.app.caregiverHomeViewModel.requestLink(
        elderlyEmail: 'ahkow@example.com',
        phone: '+60123456789',
        relationship: 'Daughter',
      );
      await settle();
      expect(await links.approve(links.requests.single), isNull);
      await settle();
      final contact = contactList.contacts.single;

      // Wihher registered with the same phone number.
      final other = _Phone(firestore);
      await other.start();
      await other.register('Wihher', 'wihher@example.com', UserRole.caregiver);
      await other.app.caregiverHomeViewModel.requestLink(
        elderlyEmail: 'ahkow@example.com',
        phone: '+60123456789',
        relationship: 'Son',
      );
      await settle();
      expect(await links.approve(links.requests.single), isNull);
      await settle();

      // Mei Ling keeps her contact; Wihher is listed from the link.
      expect(contactList.contacts, hasLength(1));
      expect(links.linkFor(contact)!.caregiverName, 'Mei Ling');
      final wihher = contactList.entries.singleWhere(
        (e) => e.link?.caregiverName == 'Wihher',
      );
      expect(wihher.name, 'Wihher');
      expect(wihher.contact, isNull);
      expect([
        for (final e in contactList.entries) e.name,
      ], containsAll([contact.name, 'Wihher']));
      await other.app.authViewModel.logout();
    });

    test('approving a new caregiver adds them as a contact', () async {
      final home = caregiver.app.caregiverHomeViewModel;
      await home.requestLink(
        elderlyEmail: 'ahkow@example.com',
        phone: '+60198765432',
        relationship: 'Son',
      );
      await settle();
      final links = elderly.app.caregiverLinkViewModel;
      expect(await links.approve(links.requests.single), isNull);
      await settle();
      final contacts = elderly.app.contactListViewModel.contacts;
      expect(contacts, hasLength(2));
      final added = contacts.singleWhere(
        (c) => c.phoneNumber == '+60198765432',
      );
      expect(added.name, 'Mei Ling');
      expect(added.relationshipLabel, 'Son');
      expect(added.isEmergencyContact, isTrue);
      expect(links.linkFor(added)!.isAccepted, isTrue);
    });

    test('a declined request can be sent again', () async {
      final home = caregiver.app.caregiverHomeViewModel;
      Future<CaregiverLinkError?> request() => home.requestLink(
        elderlyEmail: 'ahkow@example.com',
        phone: '+60123456789',
        relationship: 'Daughter',
      );
      await request();
      await settle();
      final links = elderly.app.caregiverLinkViewModel;
      expect(await links.decline(links.requests.single), isNull);
      await settle();
      expect(links.requests, isEmpty);
      expect(home.pendingRequests, isEmpty);
      expect(await request(), isNull);
      await settle();
      expect(links.requests, hasLength(1));
    });

    test(
      'deleting the account removes the cloud data and revokes links',
      () async {
        await link();
        final uid = elderly.uid;
        final theLink =
            caregiver.app.caregiverHomeViewModel.linkedElderly.single;
        await elderly.app.emergencyViewModel.triggerManualSos();
        await settle();
        await elderly.app.emergencyViewModel.resolve();
        await settle();
        Future<bool> exists(String path) async =>
            (await firestore.doc(path).get()).exists;
        expect(await exists('users/$uid'), isTrue);
        expect(await exists('user_directory/ahkow@example.com'), isTrue);
        expect(
          (await firestore.collection('safety_events').get()).docs,
          isNotEmpty,
        );

        expect(
          await elderly.app.authViewModel.deleteAccount('secret1'),
          isTrue,
        );
        await settle();
        expect(elderly.app.authViewModel.currentUser, isNull);
        expect(await exists('users/$uid'), isFalse);
        expect(await exists('user_directory/ahkow@example.com'), isFalse);
        expect(
          (await firestore.collection('users/$uid/trusted_contacts').get())
              .docs,
          isEmpty,
        );
        expect(
          (await firestore.collection('safety_events').get()).docs,
          isEmpty,
        );
        final linkDoc = await firestore
            .doc('caregiver_links/${theLink.linkId}')
            .get();
        expect(linkDoc.data()!['status'], 'revoked');
        expect(linkDoc.data()!['accountDeletedBy'], uid);

        // Mei Ling is told, once: Ah Kow is gone from her list, with a
        // notice saying why, until she presses OK.
        final home = caregiver.app.caregiverHomeViewModel;
        expect(home.linkedElderly, isEmpty);
        expect(home.deletedAccounts.single.elderlyName, 'Ah Kow');
        await home.dismissDeleted(home.deletedAccounts.single);
        expect(home.deletedAccounts, isEmpty);
      },
    );

    test('a link left behind by a deleted caregiver account is found: '
        'ended when the email belongs to a new account, otherwise shown as '
        '"Account not found"', () async {
      await link();
      final links = elderly.app.caregiverLinkViewModel;
      final chats = elderly.app.messagingViewModel;
      final theLink = links.links.singleWhere((l) => l.isAccepted);
      expect(links.accountMissing(theLink.linkId), isFalse);
      Future<void> reopen() async {
        // As when the app is opened again.
        links.attachUser(null);
        links.attachUser(elderly.uid);
        await settle();
      }

      // Not in the directory: shown, never ended by guesswork.
      await firestore.doc('user_directory/meiling@example.com').delete();
      await reopen();
      expect(links.accountMissing(theLink.linkId), isTrue);
      expect(chats.conversations, hasLength(1));
      final entry = elderly.app.contactListViewModel.entries.singleWhere(
        (e) => e.isLinked,
      );
      expect(entry.accountMissing, isTrue);

      // The same email registered again by a new account: the old one is
      // certainly gone, so its link ends (and its chat with it).
      await firestore.doc('user_directory/meiling@example.com').set({
        'userId': 'someone-new',
        'name': 'Mei Ling',
        'role': 'caregiver',
      });
      await reopen();
      final ended = links.links.single;
      expect(ended.isRevoked, isTrue);
      expect(ended.caregiverDeletedAccount, isTrue);
      expect(chats.conversations, isEmpty);
    });

    test('a caregiver deleting their account shows in the elderly contacts '
        'contacts', () async {
      await link();
      final contacts = elderly.app.contactListViewModel;
      final before = contacts.entries.singleWhere((e) => e.isLinked);
      expect(before.accountDeleted, isFalse);

      expect(
        await caregiver.app.authViewModel.deleteAccount('secret1'),
        isTrue,
      );
      await settle();

      // The contact stays (the number still works for an emergency call),
      // marked as a deleted account, and no longer linked.
      final after = contacts.entries.singleWhere((e) => e.key == before.key);
      expect(after.isLinked, isFalse);
      expect(after.accountDeleted, isTrue);
      expect(after.deletedLink!.caregiverName, 'Mei Ling');
      expect(elderly.app.messagingViewModel.conversations, isEmpty);
    });

    test('"Are you OK?": the caregiver asks, the elderly user answers; '
        '"I need help" sends an SOS', () async {
      await link();
      final asks = caregiver.app.checkRequestViewModel;
      final answers = elderly.app.checkRequestViewModel;
      final theLink = caregiver.app.caregiverHomeViewModel.linkedElderly.single;
      expect(answers.pending, isEmpty);

      expect(await asks.ask(theLink), isTrue);
      await settle();
      final question = answers.pending.single;
      expect(question.caregiverName, 'Mei Ling');
      expect(
        elderly.notifications.safetyAlerts.last.title,
        'Mei Ling asks: Are you OK?',
      );
      expect(asks.requestFor(theLink.linkId)!.isAnswered, isFalse);

      // "I'm OK": answered, and it counts as today's check-in.
      await answers.answer(question, CheckAnswer.ok);
      await settle();
      expect(answers.pending, isEmpty);
      expect(asks.requestFor(theLink.linkId)!.answer, CheckAnswer.ok);
      expect(elderly.app.checkInViewModel.checkedInToday, isTrue);

      // Asked again: "I need help" starts an SOS.
      await asks.ask(theLink);
      await settle();
      await answers.answer(answers.pending.single, CheckAnswer.help);
      await settle();
      expect(asks.requestFor(theLink.linkId)!.answer, CheckAnswer.help);
      expect(elderly.app.emergencyViewModel.phase, EmergencyPhase.active);
      await elderly.app.emergencyViewModel.resolve();
      await settle();
    });

    test('an SOS reaches the caregiver, who acknowledges it (M1)', () async {
      await link();
      final home = caregiver.app.caregiverHomeViewModel;

      final emergency = elderly.app.emergencyViewModel;
      await emergency.triggerManualSos();
      await settle();

      // Stored for the caregiver, with a delivery record per link.
      final event = emergency.event!;
      final stored = await firestore
          .doc('safety_events/${event.eventId}')
          .get();
      expect(stored.data()!['eventType'], 'manualEmergency');
      expect(
        emergency.deliveries.single.deliveryStatus,
        DeliveryStatus.pending,
      );

      // The caregiver opens the app. (The in-memory Firestore does not push
      // live collection-group updates, so the listener is restarted; real
      // Firestore delivers them while the app is open.)
      final caregiverId = caregiver.uid;
      Future<void> reopen() async {
        home.attachUser(null);
        home.attachUser(caregiverId);
        await settle();
      }

      await reopen();
      expect(home.openAlerts.single.elderlyName, 'Ah Kow');
      expect(
        CaregiverHomeViewModel.alertTitle(
          lookupAppLocalizations(const Locale('en')),
          home.openAlerts.single,
        ),
        'Ah Kow needs help (SOS)',
      );

      // Not acknowledged yet: the caregiver is notified again, and the
      // elderly user is told to call the next contact, then 999.
      final before = caregiver.notifications.safetyAlerts.length;
      await home.remindUnacknowledged();
      expect(caregiver.notifications.safetyAlerts, hasLength(before + 1));
      expect(
        caregiver.notifications.safetyAlerts.last.body,
        'Still not acknowledged. Please check on them now.',
      );
      emergency.escalateNow();
      expect(emergency.escalation, EmergencyEscalation.callNextContact);
      expect(emergency.nextContact, isNotNull);
      emergency.escalateNow();
      expect(emergency.escalation, EmergencyEscalation.callEmergencyServices);
      expect(await emergency.callEmergencyServices(), isTrue);
      expect(elderly.dialler.dialled.last, '999');

      await home.acknowledge(home.openAlerts.single);
      await settle();
      expect(emergency.deliveries.single.isAcknowledged, isTrue);
      // Acknowledged: no more reminders or escalation.
      expect(emergency.escalation, EmergencyEscalation.none);
      await reopen();
      final after = caregiver.notifications.safetyAlerts.length;
      await home.remindUnacknowledged();
      expect(caregiver.notifications.safetyAlerts, hasLength(after));
      expect(
        elderly.tts.spoken,
        contains('Emergency alert acknowledged by Mei Ling.'),
      );
      await reopen();
      expect(home.openAlerts, isEmpty);

      await emergency.resolve();
      await settle();
      await reopen();
      expect(home.alerts.single.eventResolvedAt, isNotNull);
    });

    test(
      'the elderly user can turn off a caregiver\'s emergency alerts (FR4.6)',
      () async {
        final links = elderly.app.caregiverLinkViewModel;
        final contact = elderly.app.contactListViewModel.contacts.single;
        await link();

        expect(
          await links.setAlertPreferences(
            links.linkFor(contact)!,
            emergencyAlerts: false,
          ),
          isNull,
        );
        await settle();
        expect(links.linkFor(contact)!.emergencyAlertEnabled, isFalse);

        final emergency = elderly.app.emergencyViewModel;
        await emergency.triggerManualSos();
        await settle();
        expect(emergency.deliveries, isEmpty);
        await emergency.resolve();
      },
    );

    test('a failed delivery is announced (M4) once', () async {
      await link();
      final home = caregiver.app.caregiverHomeViewModel;

      final emergency = elderly.app.emergencyViewModel;
      await emergency.triggerManualSos();
      await settle();
      final delivery = emergency.deliveries.single;

      // What the Cloud Function records when no device can be reached.
      final path =
          'safety_events/${delivery.eventId}/deliveries/${delivery.deliveryId}';
      await firestore.doc(path).update({
        'deliveryStatus': 'failed',
        'failureReason': 'noActiveDevice',
      });
      await settle();
      const m4 =
          'The alert to Mei Ling could not be delivered. Please call them.';
      expect(elderly.tts.spoken.where((t) => t == m4), hasLength(1));
      await firestore.doc(path).update({'attemptCount': 2});
      await settle();
      expect(elderly.tts.spoken.where((t) => t == m4), hasLength(1));
      await emergency.resolve();
    });

    test(
      'alerts respect the caregiver\'s preferences and are never duplicated',
      () async {
        await link();
        final home = caregiver.app.caregiverHomeViewModel;
        await home.setAlertPreferences(
          home.linkedElderly.single,
          safeZoneAlerts: false,
        );
        await settle();

        final cloud = CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        );
        final repo = AlertDeliveryRepository(
          cloud,
          CaregiverLinkRepository(cloud),
        );
        final exit = SafetyEvent(
          eventId: 'exit-1',
          elderlyUserId: elderly.uid,
          eventType: SafetyEventType.safeZoneExit,
          triggerSource: 'location_monitor',
          triggeredAt: DateTime(2030, 1, 1, 9),
          idempotencyKey: 'exit-1',
        );
        expect(
          await repo.publish(exit, elderlyName: 'Ah Kow'),
          isEmpty,
          reason: 'Safe-Zone alerts off',
        );

        final sos = SafetyEvent(
          eventId: 'sos-1',
          elderlyUserId: elderly.uid,
          eventType: SafetyEventType.manualEmergency,
          triggerSource: 'manual_sos',
          triggeredAt: DateTime(2030, 1, 1, 9),
          idempotencyKey: 'sos-1',
        );
        expect(await repo.publish(sos, elderlyName: 'Ah Kow'), hasLength(1));
        expect(
          await repo.publish(sos, elderlyName: 'Ah Kow'),
          isEmpty,
          reason: 'retry: no duplicate',
        );
        final deliveries = await firestore
            .collection('safety_events/sos-1/deliveries')
            .get();
        expect(deliveries.docs, hasLength(1));
      },
    );

    test('a backup caregiver is alerted only when nobody answers in time, '
        'or when every caregiver is a backup', () async {
      await link();
      final links = elderly.app.caregiverLinkViewModel;
      final meiLing = links.links.single;
      expect(await links.setAlertPreferences(meiLing, backup: true), isNull);
      await settle();
      expect(links.links.single.isBackup, isTrue);
      expect(
        caregiver.app.caregiverHomeViewModel.linkedElderly.single.isBackup,
        isTrue,
      );

      final cloud = CloudDatabaseService(
        FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
      );
      final repo = AlertDeliveryRepository(
        cloud,
        CaregiverLinkRepository(cloud),
      );
      SafetyEvent sos(String id) => SafetyEvent(
        eventId: id,
        elderlyUserId: elderly.uid,
        eventType: SafetyEventType.manualEmergency,
        triggerSource: 'manual_sos',
        triggeredAt: DateTime(2030, 1, 1, 9),
        idempotencyKey: id,
      );
      // Only a backup is linked: they are alerted at once.
      expect(
        await repo.publish(sos('sos-a'), elderlyName: 'Ah Kow'),
        hasLength(1),
      );

      // A second, main caregiver.
      final son = _Phone(firestore);
      await son.start();
      await son.register('Ah Seng', 'ahseng@example.com', UserRole.caregiver);
      expect(
        await son.app.caregiverHomeViewModel.requestLink(
          elderlyEmail: 'ahkow@example.com',
          phone: '+60129998888',
          relationship: 'Son',
        ),
        isNull,
      );
      await settle();
      expect(await links.approve(links.requests.single), isNull);
      await settle();

      final first = await repo.publish(sos('sos-b'), elderlyName: 'Ah Kow');
      expect(first.single.caregiverUserId, son.uid);
      final later = await repo.publish(
        sos('sos-b'),
        elderlyName: 'Ah Kow',
        includeBackups: true,
      );
      expect(later.single.caregiverUserId, caregiver.uid);
      expect(
        await repo.publish(
          sos('sos-b'),
          elderlyName: 'Ah Kow',
          includeBackups: true,
        ),
        isEmpty,
        reason: 'nobody alerted twice',
      );
      await son.app.authViewModel.logout();
    });
  });

  test('without Firebase the emergency still works on the device', () async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting();
    final app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
    );
    expect(app.isCloudEnabled, isFalse);
    expect(app.caregiverLinkViewModel.isAvailable, isFalse);
    await app.authViewModel.register(
      name: 'A',
      age: 70,
      role: UserRole.elderly,
      email: 'a@b.com',
      password: 'secret1',
    );
    await app.emergencyViewModel.triggerManualSos();
    await settle();
    expect(app.emergencyViewModel.phase, EmergencyPhase.active);
    expect(app.emergencyViewModel.cloudAlertsAvailable, isFalse);
    await app.emergencyViewModel.resolve();
    await app.authViewModel.logout();
  });
}

/// Alert stream the test controls (live updates for the caregiver's app).
class _ControlledDeliveries extends AlertDeliveryRepository {
  _ControlledDeliveries(
    super.cloudDatabaseService,
    super.caregiverLinkRepository,
  );

  final controller = StreamController<List<AlertDelivery>>.broadcast();

  @override
  Stream<List<AlertDelivery>> watchForCaregiver(String caregiverUserId) =>
      controller.stream;
}

void caregiverNotificationTests() {
  test('a caregiver is notified once per new open alert', () async {
    final cloud = CloudDatabaseService(
      FirebaseExternal(
        auth: MockFirebaseAuth(),
        firestore: FakeFirebaseFirestore(),
      ),
    );
    final links = CaregiverLinkRepository(cloud);
    final deliveries = _ControlledDeliveries(cloud, links);
    final notifications = FakeLocalNotificationsExternal();
    final home = CaregiverHomeViewModel(
      linkRepository: links,
      deliveryRepository: deliveries,
      deviceRepository: null,
      notificationService: NotificationService(notifications),
      mapService: const MapService(FakeMapLauncherExternal()),
      diallerService: DiallerService(FakePhoneDiallerExternal()),
      strings: () => lookupAppLocalizations(const Locale('en')),
    )..attachUser('carer-1');
    await settle();

    AlertDelivery alert(
      String id, {
      DeliveryStatus status = DeliveryStatus.pending,
    }) => AlertDelivery(
      eventId: id,
      caregiverLinkId: 'elder-1_carer-1',
      caregiverUserId: 'carer-1',
      caregiverName: 'Mei Ling',
      elderlyUserId: 'elder-1',
      elderlyName: 'Ah Kow',
      eventType: SafetyEventType.fallEmergency,
      triggeredAt: DateTime(2030),
      deliveryStatus: status,
      createdAt: DateTime(2030),
      updatedAt: DateTime(2030),
    );

    // History on opening the app is not announced again.
    deliveries.controller.add([alert('old')]);
    await settle();
    expect(notifications.safetyAlerts, isEmpty);

    deliveries.controller.add([alert('old'), alert('new')]);
    await settle();
    expect(notifications.safetyAlerts.single.title, 'Possible fall: Ah Kow');

    deliveries.controller.add([
      alert('old'),
      alert('new'),
      alert('done', status: DeliveryStatus.acknowledged),
    ]);
    await settle();
    expect(notifications.safetyAlerts, hasLength(1));
    home.dispose();
  });
}
