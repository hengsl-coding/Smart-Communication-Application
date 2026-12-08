import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_result.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

/// One phone running the app against a shared (in-memory) Firestore.
class _Phone {
  _Phone(this.firestore);

  final FakeFirebaseFirestore firestore;
  final auth = MockFirebaseAuth();
  late final AppDependencies app;

  String get uid => app.authViewModel.currentUser!.userId;

  Future<void> start(String name, String email, String phone) async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal()..current = readingNear(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      phoneDiallerExternal: FakePhoneDiallerExternal(),
      firebaseExternal: FirebaseExternal(auth: auth, firestore: firestore),
      wellbeingPublishDelay: Duration.zero,
    );
    expect(
      await app.authViewModel.register(
        name: name,
        age: 75,
        role: UserRole.elderly,
        email: email,
        password: 'Secret#12',
        phoneNumber: phone,
      ),
      isTrue,
    );
    await settle();
  }

  Future<void> addContact(String name, String phone) async {
    final form =
        app.createContactFormViewModel(elderlyUserId: uid, isInitialSetup: true)
          ..name = name
          ..phone = phone
          ..setRelationship('Friend')
          ..setPrimary(true);
    expect(await form.save(), isTrue);
    await settle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore firestore;
  late _Phone kow;
  late _Phone lan;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    kow = _Phone(firestore);
    await kow.start('Ah Kow', 'ahkow@example.com', '012-777 8888');
    lan = _Phone(firestore);
    await lan.start('Ah Lan', 'ahlan@example.com', '018-354 0668');
  });

  tearDown(() async {
    await kow.app.authViewModel.logout();
    await lan.app.authViewModel.logout();
  });

  /// Ah Kow adds Ah Lan's number and sends her a friend request.
  Future<void> ask() async {
    await kow.addContact('Ah Lan', '018-354 0668');
    final entry = kow.app.contactListViewModel.entries.single;
    expect(entry.account?.isElderly, isTrue);
    expect(
      await kow.app.friendViewModel.request(entry.account!, phone: entry.phone),
      isNull,
    );
    await settle();
  }

  test('a friend request is seen by the other elderly user, who accepts; '
      'both can then chat and call in PulseChat', () async {
    await ask();
    // Sent, not yet friends: no chat yet.
    expect(kow.app.contactListViewModel.entries.single.friend?.isPending, true);
    expect(kow.app.contactListViewModel.entries.single.chatLink, isNull);
    expect(kow.app.messagingViewModel.conversations, isEmpty);

    // Ah Lan sees the request.
    final requests = lan.app.friendViewModel.requests;
    expect(requests, hasLength(1));
    expect(requests.single.caregiverName, 'Ah Kow');
    expect(await lan.app.friendViewModel.accept(requests.single), isNull);
    await settle();
    expect(lan.app.friendViewModel.requests, isEmpty);

    // Both are friends, with a conversation each, under the other's name.
    expect(kow.app.messagingViewModel.conversations.single.otherName, 'Ah Lan');
    expect(lan.app.messagingViewModel.conversations.single.otherName, 'Ah Kow');
    expect(kow.app.contactListViewModel.entries.single.isFriend, isTrue);
    expect(kow.app.contactListViewModel.entries.single.chatLink, isNotNull);
    // Ah Kow was added to Ah Lan's contacts, as a friend.
    final added = lan.app.contactListViewModel.entries.single;
    expect(added.name, 'Ah Kow');
    expect(added.isFriend, isTrue);

    // A message arrives.
    expect(await kow.app.messagingViewModel.sendTo('Ah Lan', 'Hello!'), true);
    await settle();
    expect(
      lan.app.messagingViewModel.conversations.single.lastIncoming?.messageText,
      'Hello!',
    );

    // Friends are not caregivers: no alerts, sharing or "Are you OK?".
    expect(kow.app.caregiverLinkViewModel.links, isEmpty);
    expect(lan.app.caregiverLinkViewModel.links, isEmpty);
    expect(
      await CaregiverLinkRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      ).acceptedLinks(lan.uid),
      isEmpty,
    );
  });

  test('asking someone who already asked you makes you friends', () async {
    await ask();
    await lan.addContact('Ah Kow', '012-777 8888');
    final entry = lan.app.contactListViewModel.entries.single;
    expect(
      await lan.app.friendViewModel.request(entry.account!, phone: entry.phone),
      isNull,
    );
    await settle();
    expect(lan.app.friendViewModel.friends, hasLength(1));
    expect(kow.app.friendViewModel.friends, hasLength(1));
    // One friendship, not two.
    expect(
      (await firestore.collection('caregiver_links').get()).docs,
      hasLength(1),
    );
  });

  test('either one can end it; then there is no chat', () async {
    await ask();
    await lan.app.friendViewModel.accept(
      lan.app.friendViewModel.requests.single,
    );
    await settle();
    expect(kow.app.messagingViewModel.conversations, hasLength(1));

    final friendship = kow.app.friendViewModel.friends.single;
    expect(await kow.app.friendViewModel.remove(friendship), isNull);
    await settle();
    expect(kow.app.messagingViewModel.conversations, isEmpty);
    expect(lan.app.messagingViewModel.conversations, isEmpty);
    expect(kow.app.contactListViewModel.entries.single.isFriend, isFalse);
  });

  test('declined: no friendship, and they can ask again later', () async {
    await ask();
    await lan.app.friendViewModel.decline(
      lan.app.friendViewModel.requests.single,
    );
    await settle();
    expect(kow.app.friendViewModel.friends, isEmpty);
    expect(lan.app.friendViewModel.requests, isEmpty);

    final entry = kow.app.contactListViewModel.entries.single;
    await kow.app.friendViewModel.request(entry.account!, phone: entry.phone);
    await settle();
    expect(lan.app.friendViewModel.requests, hasLength(1));
  });

  test('"send a message": only to who was named; asks when not said; '
      'everyone only when asked', () async {
    // Ah Kow has two friends: Ah Lan and Ah Seng.
    await ask();
    await lan.app.friendViewModel.accept(
      lan.app.friendViewModel.requests.single,
    );
    final seng = _Phone(firestore);
    await seng.start('Ah Seng', 'ahseng@example.com', '019-222 3333');
    await kow.addContact('Ah Seng', '019-222 3333');
    final sengEntry = kow.app.contactListViewModel.entries.firstWhere(
      (e) => e.name == 'Ah Seng',
    );
    await kow.app.friendViewModel.request(
      sengEntry.account!,
      phone: sengEntry.phone,
    );
    await settle();
    await seng.app.friendViewModel.accept(
      seng.app.friendViewModel.requests.single,
    );
    await settle();
    expect(kow.app.messagingViewModel.recipientNames, hasLength(2));

    var n = 0;
    Future<ActionResult> send(Map<String, String> p) =>
        kow.app.voiceCommandViewModel.execute(
          ActionRequest(
            requestId: 'm-${n++}',
            actionName: 'SEND_MESSAGE',
            parameters: {'messageText': 'I am home', ...p},
          ),
        );
    int received(_Phone phone) => phone.app.messagingViewModel.conversations
        .where((c) => c.lastIncoming != null)
        .length;

    // No name: asks who, sends nothing.
    final unsure = await send({});
    expect(unsure.status, ActionStatus.clarification);
    expect(unsure.options, unorderedEquals(['Ah Lan', 'Ah Seng']));
    // Nobody called "my son", and no caregiver: not found, sends nothing.
    expect(
      (await send({'contactName': 'my son'})).status,
      isNot(ActionStatus.success),
    );
    expect(
      (await send({'contactName': 'my caregiver'})).status,
      isNot(ActionStatus.success),
    );
    await settle();
    expect(received(lan) + received(seng), 0);

    // By name: only her.
    expect(
      (await send({'contactName': 'Ah Lan'})).status,
      ActionStatus.success,
    );
    await settle();
    expect(received(lan), 1);
    expect(received(seng), 0);

    // "everyone": both.
    expect(
      (await send({'contactName': 'everyone'})).status,
      ActionStatus.success,
    );
    await settle();
    expect(received(seng), 1);
    await seng.app.authViewModel.logout();
  });
}
