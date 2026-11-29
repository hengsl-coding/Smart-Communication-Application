import 'dart:async';

import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Check Request Repository/check_request.dart';
import 'package:smart_communication_app/Data_layer/repository/Command Repository/action_request.dart';
import 'package:smart_communication_app/Data_layer/service/Picker Service/picker.dart';
import 'package:smart_communication_app/Data_layer/service/Voice Message Service/voice_message.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/repository/Scam Detection Repository/scam_detection_record.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/External_services/Local Notifications/ln.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/caregiver_alert_view.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/elderly_home_view.dart';
import 'package:smart_communication_app/UI_layer/view/Messaging View/conversation_view.dart';
import 'package:smart_communication_app/UI_layer/view/Scam Check View/scam_check_view.dart';
import 'package:smart_communication_app/External_services/File Picker/fp.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';
import 'package:smart_communication_app/l10n/l10n_extensions.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Messaging ViewModel/conversation_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Call ViewModel/call_viewmodel.dart';
import 'package:smart_communication_app/External_services/Permissions/permissions.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// One phone running the app against a shared (in-memory) Firestore.
class _Phone {
  _Phone(this.firestore);

  final FakeFirebaseFirestore firestore;
  final auth = MockFirebaseAuth();
  final tts = FakeTextToSpeechExternal(autoComplete: true);
  final notifications = FakeLocalNotificationsExternal();
  final mic = FakeSpeechRecognitionExternal();
  final picker = FakeImagePickerExternal();
  final recorder = FakeAudioRecorderExternal();
  final player = FakeAudioPlayerExternal();
  final media = FakeCallMediaExternal();
  final ringtone = FakeRingtoneExternal();
  final permissions = FakePermissionsExternal();
  final dialler = FakePhoneDiallerExternal();
  late final AppDependencies app;

  String get uid => app.authViewModel.currentUser!.userId;

  Future<void> start() async {
    await initializeDateFormatting();
    app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: notifications,
      textToSpeechExternal: tts,
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      speechRecognitionExternal: mic,
      imagePickerExternal: picker,
      audioRecorderExternal: recorder,
      audioPlayerExternal: player,
      callMediaExternal: media,
      ringtoneExternal: ringtone,
      permissionsExternal: permissions,
      phoneDiallerExternal: dialler,
      firebaseExternal: FirebaseExternal(auth: auth, firestore: firestore),
      wellbeingPublishDelay: Duration.zero,
    );
    // As AppDependencies.initialise() does on a real phone.
    await app.notificationService.initialise();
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
}

/// Ah Kow (elderly) and Mei Ling (caregiver) with an accepted link.
Future<(_Phone, _Phone)> _linkedPair(FakeFirebaseFirestore firestore) async {
  SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
  final elderly = _Phone(firestore);
  await elderly.start();
  await elderly.register('Ah Kow', 'ahkow@example.com', UserRole.elderly);
  // Mei Ling registers first: only PulseChat accounts can be added.
  final caregiver = _Phone(firestore);
  await caregiver.start();
  await caregiver.register(
    'Mei Ling',
    'meiling@example.com',
    UserRole.caregiver,
    phone: '012-345 6789',
  );
  final form =
      elderly.app.createContactFormViewModel(
          elderlyUserId: elderly.uid,
          isInitialSetup: true,
        )
        ..name = 'Mei Ling'
        ..phone = '0123456789'
        ..setRelationship('Daughter')
        ..setPrimary(true);
  await form.save();
  await elderly.app.safeZoneViewModel.markSetupOffered();
  await settle();

  // Mei Ling asks to link as Ah Kow's daughter; Ah Kow approves.
  await caregiver.app.caregiverHomeViewModel.requestLink(
    elderlyEmail: 'ahkow@example.com',
    phone: '0123456789',
    relationship: 'Daughter',
  );
  await settle();
  final links = elderly.app.caregiverLinkViewModel;
  await links.approve(links.requests.single);
  await settle();
  return (elderly, caregiver);
}

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() => firestore = FakeFirebaseFirestore());

  group('MessagingViewModel', () {
    test('an accepted link becomes a conversation on both sides', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      expect(
        elderly.app.messagingViewModel.conversations.single.otherName,
        'Mei Ling',
      );
      expect(
        caregiver.app.messagingViewModel.conversations.single.otherName,
        'Ah Kow',
      );
    });

    test('send → unread, spoken, stored as a ChatMessage → read', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final mine = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      await settle();
      expect(await mine.send('Pa, I will visit at 6 tonight.'), isTrue);
      await settle();

      // Stored under the link, with the agreed fields.
      final link = elderly.app.messagingViewModel.conversations.single.link;
      final stored = await firestore
          .collection('caregiver_links/${link.linkId}/chat_messages')
          .get();
      final data = stored.docs.single.data();
      expect(data['senderUserId'], caregiver.uid);
      expect(data['receiverUserId'], elderly.uid);
      expect(data['deliveryStatus'], 'sent');
      expect(data['isRead'], isFalse);

      // The elderly user sees it as unread and hears it.
      final messaging = elderly.app.messagingViewModel;
      expect(messaging.unreadCount, 1);
      expect(
        elderly.tts.spoken.last,
        'Message from Mei Ling: Pa, I will visit at 6 tonight.',
      );
      // READ_MESSAGE ("read my messages") reads it.
      final read = await elderly.app.voiceCommandViewModel.execute(
        ActionRequest(
          requestId: 'r1',
          actionName: ActionCode.readMessage.wireName,
        ),
      );
      expect(read.isSuccess, isTrue);
      expect(read.message, contains('I will visit at 6'));

      // Opening the conversation marks it read for both.
      final theirs = ConversationViewModel(
        conversation: messaging.conversations.single,
        messaging: messaging,
        voice: elderly.app.voiceAssistanceViewModel,
      );
      await settle();
      expect(theirs.messages.single.messageText, contains('visit at 6'));
      expect(theirs.isMine(theirs.messages.single), isFalse);
      await settle();
      expect(messaging.unreadCount, 0);
      expect(mine.messages.single.isRead, isTrue);
      mine.dispose();
      theirs.dispose();
    });

    test('the conversation on screen is not announced again', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final open = ConversationViewModel(
        conversation: elderly.app.messagingViewModel.conversations.single,
        messaging: elderly.app.messagingViewModel,
        voice: elderly.app.voiceAssistanceViewModel,
      );
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      await settle();
      elderly.tts.spoken.clear();
      await sender.send('Hello Pa');
      await settle();
      expect(elderly.tts.spoken, isEmpty);
      expect(open.messages.single.messageText, 'Hello Pa');
      open.dispose();
      sender.dispose();
    });

    test('automatic reading off: shown, not spoken', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      await elderly.app.voiceAssistanceViewModel.setAutomaticReading(false);
      elderly.tts.spoken.clear();
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      await settle();
      await sender.send('Hi');
      await settle();
      expect(elderly.app.messagingViewModel.unreadCount, 1);
      expect(elderly.tts.spoken, isEmpty);
      sender.dispose();
    });

    test('a revoked link ends the conversation', () async {
      final (elderly, _) = await _linkedPair(firestore);
      final links = elderly.app.caregiverLinkViewModel;
      await links.revoke(links.links.single);
      await settle();
      expect(elderly.app.messagingViewModel.conversations, isEmpty);
    });
  });

  group('scam protection in messages', () {
    test('received messages are checked as they arrive', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      final open = elderly.app.createConversationViewModel(
        elderly.app.messagingViewModel.conversations.single,
      );
      await settle();
      await sender.send('Dinner at 7?');
      await sender.send(
        'URGENT your bank account is frozen, send me the TAC and pay the fee at bit.ly/x',
      );
      await settle();
      final [dinner, scam] = open.messages;
      expect(open.riskOf(dinner), isNull);
      expect(open.riskOf(scam), isNotNull);
      // Your own messages are not checked.
      expect(sender.riskOf(sender.messages.last), isNull);
      sender.dispose();
      open.dispose();
    });

    test('"Tell my family" sends the check to linked caregivers', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final scam = elderly.app.scamCheckViewModel;
      await scam.check(
        content: 'You won a prize! Pay the fee and send your OTP now.',
        sender: '+60175556666',
      );
      await settle();
      expect(scam.canNotifyCaregivers, isTrue);
      expect(await scam.notifyCaregivers(), 1);
      await settle();
      expect(scam.hasDone(ScamUserAction.caregiverNotified), isTrue);
      final inbox = caregiver.app.messagingViewModel;
      expect(inbox.unreadCount, 1);
      expect(
        inbox.conversations.single.lastIncoming!.messageText,
        allOf(contains('High risk'), contains('+60175556666')),
      );
    });
  });

  group('without Firebase', () {
    test('messaging is unavailable in on-device mode', () async {
      SharedPreferences.setMockInitialValues({});
      final app = AppDependencies(
        await SharedPreferences.getInstance(),
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
      );
      expect(app.messagingViewModel.isAvailable, isFalse);
      expect(app.messagingViewModel.messageToRead(), isNull);
    });
  });

  group('Messages screens', () {
    Future<_Phone> pumpElderly(
      WidgetTester tester,
      FakeFirebaseFirestore firestore,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final (elderly, caregiver) = await tester.runAsync(
        () => _linkedPair(firestore),
      ) as (_Phone, _Phone);
      // Mei Ling has already written.
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      await tester.runAsync(() async {
        await settle();
        await sender.send(
          'Your account is blocked. Send me the OTP now at bit.ly/x',
        );
        await settle();
      });
      sender.dispose();
      // AppDependencies.initialise() normally restores the session.
      await tester.runAsync(elderly.app.authViewModel.restoreSession);
      await tester.pumpWidget(SmartCommunicationApp(dependencies: elderly.app));
      // Lets the fake Firestore's real futures finish.
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      return elderly;
    }

    testWidgets('home tile → conversation → dictate, review, send', (
      tester,
    ) async {
      final elderly = await pumpElderly(tester, firestore);
      // The home chat list shows the conversation with its unread count.
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('1 new message')), findsOneWidget);
      semantics.dispose();
      // The chat tile on the home screen.
      await tester.tap(
        find.descendant(
          of: find.byType(ElderlyHomeView),
          matching: find.text('Mei Ling'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ConversationView), findsOneWidget);
      expect(find.textContaining('Your account is blocked'), findsOneWidget);
      // The day above the messages, and video and voice call buttons.
      expect(
        find.descendant(
          of: find.byType(ConversationView),
          matching: find.text('Today'),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Video call'), findsOneWidget);
      expect(find.byTooltip('Voice call'), findsOneWidget);

      // Long-press a received message: reactions, the scam check, reply,
      // copy and more, next to the message as in WhatsApp.
      await tester.longPress(find.textContaining('Your account is blocked'));
      await tester.pumpAndSettle();
      expect(find.text('👍'), findsOneWidget);
      expect(find.text('Check for scam'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Message info'), findsOneWidget);
      // Not one's own message: no Delete.
      expect(find.text('Delete'), findsNothing);
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsNothing);
      expect(find.textContaining('Replying to'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancel reply'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Replying to'), findsNothing);

      // One round button on the right: the microphone (to Hold to talk)
      // until something is typed, then Send. No microphone on the left
      // and no choice sheet any more.
      expect(find.byTooltip('Switch to hold to talk'), findsOneWidget);
      expect(find.byTooltip('Voice'), findsNothing);
      expect(find.byTooltip('Send'), findsNothing);
      await tester.enterText(find.byType(TextField), 'I am fine thank you');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Switch to hold to talk'), findsNothing);
      await tester.tap(find.byTooltip('Send'));
      await tester.runAsync(settle);
      await tester.pumpAndSettle();
      final conversation = tester
          .element(find.byType(ConversationView))
          .read<ConversationViewModel>();
      final reply = conversation.messages.last;
      expect(reply.messageText, 'I am fine thank you');
      expect(reply.viaVoice, isFalse);
      expect(find.text('I am fine thank you'), findsOneWidget);

      // A received message can be checked for scams.
      await tester.tap(find.byTooltip('Check for scam'));
      await tester.pumpAndSettle();
      expect(find.byType(ScamCheckView), findsOneWidget);
      expect(elderly.app.scamCheckViewModel.result?.riskLevel.name, 'high');
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('Scam check: a chat\'s result opens right under it', (
      tester,
    ) async {
      final elderly = await pumpElderly(tester, firestore);
      openScamCheckView(
        tester.state<NavigatorState>(find.byType(Navigator).first),
      );
      await tester.pumpAndSettle();
      final list = find
          .descendant(
            of: find.byType(ScamCheckView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Mei Ling'),
        200,
        scrollable: list,
      );
      await tester.pumpAndSettle();
      // Nothing at the top before a check.
      expect(find.byTooltip('Close the result'), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Check'));
      await tester.runAsync(settle);
      await tester.pumpAndSettle();
      expect(elderly.app.scamCheckViewModel.result?.riskLevel.name, 'high');
      // The result is just below Mei Ling's chat, not at the top.
      final close = find.byTooltip('Close the result');
      expect(close, findsOneWidget);
      expect(tester.getTopLeft(find.text('Mei Ling').first).dy, greaterThan(0));
      expect(
        tester.getTopLeft(close).dy,
        greaterThan(tester.getBottomLeft(find.text('Mei Ling').first).dy),
      );
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close the result'), findsNothing);
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('a chat\'s shield button checks that whole chat for scams', (
      tester,
    ) async {
      final elderly = await pumpElderly(tester, firestore);
      await tester.tap(
        find.descendant(
          of: find.byType(ElderlyHomeView),
          matching: find.text('Mei Ling'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ConversationView), findsOneWidget);

      await tester.tap(find.byTooltip('Check this chat for scams'));
      await tester.pumpAndSettle();
      await tester.runAsync(settle);
      await tester.pumpAndSettle();
      expect(find.byType(ScamCheckView), findsOneWidget);
      // The whole chat with Mei Ling, checked straight away.
      final result = elderly.app.scamCheckViewModel.result;
      expect(result?.riskLevel.name, 'high');
      expect(result?.senderContact, 'Mei Ling');
      expect(find.byTooltip('Close the result'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ConversationView), findsOneWidget);
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('switch, hold, slide to cancel, a quick tap, back to typing', (
      tester,
    ) async {
      final elderly = await pumpElderly(tester, firestore);
      await tester.tap(
        find.descendant(
          of: find.byType(ElderlyHomeView),
          matching: find.text('Mei Ling'),
        ),
      );
      await tester.pumpAndSettle();

      // The button on the left swaps the text field for "Hold to talk".
      await tester.tap(find.byTooltip('Switch to hold to talk'));
      await tester.pumpAndSettle();
      expect(find.text('Hold to talk'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Holding records at once: the screen dims with Cancel.
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Hold to talk')),
      );
      await tester.pump();
      await tester.pump();
      expect(elderly.recorder.isRecording, isTrue);
      expect(find.text('Release to send'), findsWidgets);
      expect(find.text('Cancel'), findsOneWidget);
      // No Gemini key in tests: no Convert to text.
      expect(find.text('Convert to text'), findsNothing);

      // Slide onto Cancel and let go: nothing is sent.
      await gesture.moveTo(tester.getCenter(find.byIcon(Icons.close_rounded)));
      await tester.pump();
      expect(find.text('Release to cancel'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(elderly.recorder.cancelled, 1);
      expect(find.text('Release to cancel'), findsNothing);
      expect(find.text('Hold to talk'), findsOneWidget);

      // A quick tap is too short to send.
      final tap = await tester.startGesture(
        tester.getCenter(find.text('Hold to talk')),
      );
      await tester.pump();
      await tap.up();
      await tester.pumpAndSettle();
      expect(elderly.recorder.cancelled, 2);
      expect(find.text('Hold the button down while you speak.'), findsOne);

      // Back to the keyboard (once the note has gone).
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to keyboard'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });

  group('Approving a caregiver request', () {
    testWidgets('approve on the card: saved number and sharing, no crash', (
      tester,
    ) async {
      late _Phone elderly;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
        elderly = _Phone(firestore);
        await elderly.start();
        await elderly.register(
          'Ah Kow',
          'ahkow@example.com',
          UserRole.elderly,
          phone: '012-777 8888',
        );
        final caregiver = _Phone(firestore);
        await caregiver.start();
        await caregiver.register(
          'Mei Ling',
          'meiling@example.com',
          UserRole.caregiver,
          phone: '012-345 6789',
        );
        await (elderly.app.createContactFormViewModel(
                elderlyUserId: elderly.uid,
                isInitialSetup: true,
              )
              ..name = 'Mei Ling'
              ..phone = '0123456789'
              ..setRelationship('Daughter')
              ..setPrimary(true))
            .save();
        await elderly.app.safeZoneViewModel.markSetupOffered();
        await caregiver.app.caregiverHomeViewModel.requestLink(
          elderlyEmail: 'ahkow@example.com',
          phone: '0123456789',
          relationship: 'Daughter',
        );
        await settle();
        await elderly.app.authViewModel.restoreSession();
      });
      await tester.pumpWidget(SmartCommunicationApp(dependencies: elderly.app));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // The request card: no typing, the number comes from the account.
      expect(find.textContaining('+60127778888'), findsOneWidget);
      await tester.ensureVisible(find.byType(Switch).first);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Approve'));
      await tester.tap(find.text('Approve'));
      await tester.runAsync(settle);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Mei Ling'), findsWidgets);
      final link = elderly.app.caregiverLinkViewModel.links.single;
      expect(link.isAccepted, isTrue);
      expect(link.elderlyPhone, '+60127778888');
      expect(link.wellbeingSharingEnabled, isTrue);
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });

  group('Caregiver AI Assistant facts', () {
    test('what the caregiver can see goes to the assistant: an open alert, '
        'the "Are you OK?" answer and whether the report is shared; never '
        'phone numbers, emails or chat text', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final home = caregiver.app.caregiverHomeViewModel;
      final link = home.linkedElderly.single;
      // Ah Kow sends a chat message and presses SOS.
      final chat = ConversationViewModel(
        conversation: elderly.app.messagingViewModel.conversations.single,
        messaging: elderly.app.messagingViewModel,
        voice: elderly.app.voiceAssistanceViewModel,
      );
      await settle();
      await chat.send('My secret PIN is 1234');
      await elderly.app.emergencyViewModel.triggerManualSos();
      await settle();
      home.attachUser(null);
      home.attachUser(caregiver.uid);
      // Mei Ling asks "Are you OK?"; Ah Kow answers.
      await caregiver.app.checkRequestViewModel.ask(link);
      await settle();
      final question = elderly.app.checkRequestViewModel.pending.single;
      await elderly.app.checkRequestViewModel.answer(question, CheckAnswer.ok);
      await settle();

      final facts = caregiver.app.caregiverFacts([link.linkId]);
      expect(facts, contains('Ah Kow (the caregiver is their Daughter)'));
      expect(facts, contains('OPEN ALERTS'));
      expect(facts, contains('SOS emergency'));
      expect(facts, contains('"Are you OK?": answered I am OK'));
      // Sharing is the elderly user's choice: here it is off.
      expect(facts, contains('NOT shared their well-being report'));
      // Never: chat text, phone numbers, emails.
      expect(facts, isNot(contains('1234')));
      expect(facts, isNot(contains('PIN')));
      expect(facts, isNot(contains('@')));
      expect(facts, isNot(contains('+60')));
      // Someone else's link: nothing.
      expect(caregiver.app.caregiverFacts(['someone-else']), isEmpty);

      chat.dispose();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Caregiver alert page', () {
    testWidgets('alert card → full alert page → acknowledge (FR1.14)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final (elderly, caregiver) = await tester.runAsync(
        () => _linkedPair(firestore),
      ) as (_Phone, _Phone);
      final home = caregiver.app.caregiverHomeViewModel;
      await tester.runAsync(() async {
        await elderly.app.emergencyViewModel.triggerManualSos();
        await settle();
        // The in-memory Firestore does not push collection-group updates.
        home.attachUser(null);
        home.attachUser(caregiver.uid);
        await settle();
        await caregiver.app.authViewModel.restoreSession();
      });
      await tester.pumpWidget(
        SmartCommunicationApp(dependencies: caregiver.app),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // The card on the caregiver home opens the full page.
      await tester.scrollUntilVisible(
        find.text('Ah Kow needs help (SOS)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // Into the middle, clear of the bottom bar.
      await Scrollable.ensureVisible(
        tester.element(find.text('Ah Kow needs help (SOS)')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ah Kow needs help (SOS)'));
      await tester.pumpAndSettle();
      expect(find.byType(CaregiverAlertView), findsOneWidget);
      expect(find.text('Needs your attention now'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(CaregiverAlertView),
          matching: find.text('Acknowledge'),
        ),
      );
      await tester.runAsync(settle);
      await tester.pumpAndSettle();
      expect(
        elderly.app.emergencyViewModel.deliveries.single.isAcknowledged,
        isTrue,
      );
      await caregiver.app.authViewModel.logout();
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });

  group('Caregiver home', () {
    testWidgets('like the elderly home: status in the header, a short card '
        'per person, reports on the Details page, alerts on their own tab', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final (elderly, caregiver) = await tester.runAsync(
        () => _linkedPair(firestore),
      ) as (_Phone, _Phone);
      final home = caregiver.app.caregiverHomeViewModel;
      await tester.runAsync(() async {
        await elderly.app.emergencyViewModel.triggerManualSos();
        await settle();
        home.attachUser(null);
        home.attachUser(caregiver.uid);
        await settle();
        await caregiver.app.authViewModel.restoreSession();
      });
      await tester.pumpWidget(
        SmartCommunicationApp(dependencies: caregiver.app),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // The header says what needs the caregiver.
      expect(find.text('1 alert needs you'), findsOneWidget);
      expect(find.text('Needs your attention'), findsOneWidget);
      // The person card is short: the reports and switches are not here.
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Reports'), findsNothing);
      expect(find.byType(SwitchListTile), findsNothing);

      // Details: the reports and which alerts are sent.
      await tester.ensureVisible(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Reports'), findsOneWidget);
      // "Call Ah Kow" rings in the app (the elderly user's phone number is
      // offered if they do not answer).
      expect(find.text('Call Ah Kow'), findsOneWidget);
      await tester.tap(find.text('Call Ah Kow'));
      await tester.runAsync(settle);
      await tester.pump();
      expect(caregiver.app.callViewModel.phase, CallPhase.outgoing);
      expect(caregiver.app.callViewModel.isVideo, isFalse);
      expect(caregiver.dialler.dialled, isEmpty, reason: 'not the phone');
      await tester.runAsync(caregiver.app.callViewModel.hangUp);
      caregiver.app.callViewModel.closeEnded();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Safe-Zone alerts'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Which alerts you get'), findsOneWidget);
      expect(
        find.byType(SwitchListTile, skipOffstage: false),
        findsNWidgets(2),
      );
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // The status bar opens the Alerts tab.
      await tester.ensureVisible(
        find.text('1 alert needs you', skipOffstage: false),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 alert needs you'));
      await tester.pumpAndSettle();
      expect(find.text('Safety alerts'), findsOneWidget);
      // The bar matches the elderly home's places: main page, messages,
      // the role's own tab, Profile.
      expect(
        [
          for (final d in tester.widgetList<NavigationDestination>(
            find.byType(NavigationDestination),
          ))
            d.label,
        ],
        ['Home', 'Chats', 'Alerts', 'Profile'],
      );
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(tester.takeException(), isNull);

      await caregiver.app.authViewModel.logout();
      await elderly.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });

  group('Message notifications', () {
    testWidgets('a new message gives a normal notification while the app '
        'is open', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final (elderly, caregiver) = await tester.runAsync(
        () => _linkedPair(firestore),
      ) as (_Phone, _Phone);
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      Future<void> letFirestoreFinish() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump();
        }
      }

      // Waiting before Ah Kow opens the app.
      await tester.runAsync(() async {
        await settle();
        await sender.send('Good morning');
        await settle();
        await elderly.app.authViewModel.restoreSession();
      });
      await tester.pumpWidget(SmartCommunicationApp(dependencies: elderly.app));
      await letFirestoreFinish();
      await tester.pumpAndSettle();
      final before = elderly.notifications.messages.length;

      // Arrives while the app is open (another screen): a normal
      // notification.
      await tester.runAsync(() async {
        await sender.send('Dinner at 7 tonight');
        await settle();
      });
      await letFirestoreFinish();
      expect(elderly.notifications.messages, hasLength(before + 1));
      final notice = elderly.notifications.messages.last;
      expect(notice.title, contains('Mei Ling'));
      expect(notice.body, 'Dinner at 7 tonight');

      sender.dispose();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });

  group('Scam check of chats', () {
    test(
      'check a chat; the scam watch warns about a new scam message',
      () async {
        final (elderly, caregiver) = await _linkedPair(firestore);
        final sender = ConversationViewModel(
          conversation: caregiver.app.messagingViewModel.conversations.single,
          messaging: caregiver.app.messagingViewModel,
          voice: caregiver.app.voiceAssistanceViewModel,
        );
        final scam = elderly.app.scamCheckViewModel;
        await settle();
        for (final text in [
          'Good morning, how are you today?',
          'Did you sleep well last night?',
          'Have you eaten your breakfast yet?',
        ]) {
          await sender.send(text);
          await settle();
        }

        // Checked by hand: an everyday chat is low risk.
        final chat = scam.conversations.single;
        final everyday = await scam.checkConversation(chat);
        expect(everyday!.riskLevel, ScamRiskLevel.low);
        expect(everyday.sourceType, ScamSourceType.chat);
        expect(scam.isWatching, isFalse);

        // With the watch on, a scam message warns straight away.
        await scam.startWatch(const Duration(hours: 1));
        expect(scam.isWatching, isTrue);
        expect(scam.watchingAlways, isFalse);
        await sender.send(
          'Urgent, I lost my phone. Please transfer RM900 to account '
          '1234567890 now and send me the OTP',
        );
        await settle();
        await settle();
        final alert = scam.watchAlerts.single;
        expect(alert.riskLevel, ScamRiskLevel.high);
        expect(alert.sourceType, ScamSourceType.chat);
        expect(alert.indicators, contains(ScamIndicator.trustThenAsk));
        expect(alert.flaggedMessages.single, contains('OTP'));
        expect(
          elderly.notifications.safetyAlerts.last.title,
          'Possible scam from ${chat.otherName}',
        );
        // Opened from the list: the account number can be looked up.
        scam.openAlert(alert);
        expect(scam.result, alert);
        expect(scam.numbersToCheck, contains('1234567890'));

        // Turned off: no more warnings.
        await scam.stopWatch();
        await sender.send('Please send the OTP now, it is urgent');
        await settle();
        await settle();
        expect(scam.watchAlerts, hasLength(1));

        sender.dispose();
        await elderly.app.authViewModel.logout();
        await caregiver.app.authViewModel.logout();
      },
    );
  });

  group('Photos and files', () {
    test('a photo and a file reach the other person and open', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final files = FakeFilesExternal();
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
        pickers: PickerService(images: caregiver.picker, files: files),
      );
      await settle();

      // Cancelling sends nothing.
      caregiver.picker.nextChatPhoto = null;
      expect(await sender.sendPhoto(fromCamera: true), AttachResult.cancelled);
      caregiver.picker.nextChatPhoto = Uint8List.fromList(List.filled(2000, 7));
      expect(await sender.sendPhoto(fromCamera: true), AttachResult.sent);
      expect(caregiver.picker.lastFromCamera, isTrue);
      expect(await sender.sendFile(), AttachResult.sent);
      await settle();

      final received = elderly.app.messagingViewModel;
      final l10n = lookupAppLocalizations(const Locale('en'));
      final open = ConversationViewModel(
        conversation: received.conversations.single,
        messaging: received,
        voice: elderly.app.voiceAssistanceViewModel,
        pickers: PickerService(files: files),
      );
      await settle();
      final photo = open.messages.firstWhere((m) => m.isPhoto);
      expect(photo.attachmentBytes, hasLength(2000));
      expect(photo.preview(l10n), '📷 Photo');
      final file = open.messages.firstWhere((m) => m.isFile);
      expect(file.preview(l10n), '📎 clinic-letter.pdf');
      expect(file.attachmentSize, 3000);
      expect(await open.openFile(file), isTrue);
      expect(files.opened, ['clinic-letter.pdf']);

      // Too large: refused before anything is sent.
      files.nextFile = PickedFile(
        name: 'video.mp4',
        bytes: Uint8List(MessageRepository.maxAttachmentBytes + 1),
      );
      expect(await sender.sendFile(), AttachResult.tooLarge);
      expect(open.messages.where((m) => m.isFile), hasLength(1));

      open.dispose();
      sender.dispose();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Voice messages', () {
    test('recorded, sent, received and played', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final recorder = FakeAudioRecorderExternal();
      final player = FakeAudioPlayerExternal();
      var now = DateTime(2030, 1, 1, 9);
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
        voiceMessages: VoiceMessageService(recorder: recorder, player: player),
        now: () => now,
      );
      await settle();
      expect(sender.canRecordVoice, isTrue);

      // Microphone refused: nothing starts.
      recorder.permission = false;
      expect(await sender.startRecording(), RecordStartResult.permissionDenied);
      expect(sender.isRecording, isFalse);
      recorder.permission = true;

      // A tap by mistake (under a second) is not sent.
      expect(await sender.startRecording(), RecordStartResult.started);
      now = now.add(const Duration(milliseconds: 400));
      expect(await sender.sendRecording(), AttachResult.cancelled);

      // The bin throws a recording away.
      await sender.startRecording();
      now = now.add(const Duration(seconds: 5));
      await sender.cancelRecording();
      expect(recorder.cancelled, 1);
      expect(sender.isRecording, isFalse);

      // Seven seconds, then send.
      await sender.startRecording();
      expect(sender.isRecording, isTrue);
      now = now.add(const Duration(seconds: 7));
      expect(await sender.sendRecording(), AttachResult.sent);
      expect(sender.isRecording, isFalse);
      await settle();

      final received = elderly.app.messagingViewModel;
      final l10n = lookupAppLocalizations(const Locale('en'));
      final open = ConversationViewModel(
        conversation: received.conversations.single,
        messaging: received,
        voice: elderly.app.voiceAssistanceViewModel,
        voiceMessages: VoiceMessageService(player: player),
      );
      await settle();
      expect(open.canRecordVoice, isFalse, reason: 'no recorder given');
      final voice = open.messages.singleWhere((m) => m.isVoice);
      expect(voice.audioDuration, const Duration(seconds: 7));
      expect(voice.attachmentBytes, recorder.recording);
      expect(voice.preview(l10n), '🎤 Voice message (0:07)');
      expect(voice.spokenAttachment(l10n), 'A voice message of 7 seconds');

      // Play, pause, carry on, play to the end.
      expect(await open.togglePlay(voice), isTrue);
      expect(open.isPlaying(voice), isTrue);
      expect(player.played, [recorder.recording]);
      player.report(const Duration(seconds: 3));
      expect(open.playPosition(voice), const Duration(seconds: 3));
      await open.togglePlay(voice);
      expect(open.isPlaying(voice), isFalse);
      expect(player.paused, 1);
      await open.togglePlay(voice);
      expect(player.resumed, 1);
      player.finish();
      expect(open.isPlaying(voice), isFalse);
      expect(open.playPosition(voice), Duration.zero);

      open.dispose();
      sender.dispose();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Check for scam on a message', () {
    test('the elderly user can check any text and a received voice message; '
        'a caregiver, received texts', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final recorder = FakeAudioRecorderExternal();
      var now = DateTime(2030, 1, 1, 9);
      // Mei Ling (caregiver) sends a text and a voice message.
      final fromCaregiver = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
        voiceMessages: VoiceMessageService(recorder: recorder),
        now: () => now,
      );
      await settle();
      expect(await fromCaregiver.send('Send me the OTP now'), isTrue);
      await fromCaregiver.startRecording();
      now = now.add(const Duration(seconds: 3));
      expect(await fromCaregiver.sendRecording(), AttachResult.sent);
      await settle();

      // Ah Kow (elderly) types one out too.
      final heard = <Uint8List>[];
      final elderlyChat = ConversationViewModel(
        conversation: elderly.app.messagingViewModel.conversations.single,
        messaging: elderly.app.messagingViewModel,
        voice: elderly.app.voiceAssistanceViewModel,
        transcribe: (bytes) async {
          heard.add(bytes);
          return 'This is the bank, tell me your PIN';
        },
      );
      await settle();
      expect(await elderlyChat.send('Is this a scam: you won RM5000'), isTrue);
      await settle();
      expect(elderlyChat.iAmElderly, isTrue);
      final messages = elderlyChat.messages;
      final received = messages.firstWhere(
        (m) => m.messageText.contains('OTP'),
      );
      final voice = messages.firstWhere((m) => m.isVoice);
      final own = messages.firstWhere((m) => m.messageText.contains('RM5000'));
      expect(elderlyChat.canCheckForScam(received), isTrue);
      expect(
        elderlyChat.canCheckForScam(own),
        isTrue,
        reason: 'pasted to check',
      );
      expect(elderlyChat.canCheckForScam(voice), isTrue);
      // The voice message in words, for the check.
      expect(
        await elderlyChat.voiceMessageText(voice),
        'This is the bank, tell me your PIN',
      );
      expect(heard.single, voice.attachmentBytes);

      // The caregiver: received texts only.
      await settle();
      final caregiverView = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
      );
      await settle();
      expect(caregiverView.iAmElderly, isFalse);
      final mine = caregiverView.messages.firstWhere(
        (m) => m.messageText.contains('OTP'),
      );
      final theirs = caregiverView.messages.firstWhere(
        (m) => m.messageText.contains('RM5000'),
      );
      expect(caregiverView.canCheckForScam(mine), isFalse);
      expect(caregiverView.canCheckForScam(theirs), isTrue);

      // Without Gemini, a voice message cannot be checked.
      final noAi = ConversationViewModel(
        conversation: elderly.app.messagingViewModel.conversations.single,
        messaging: elderly.app.messagingViewModel,
        voice: elderly.app.voiceAssistanceViewModel,
      );
      await settle();
      expect(noAi.canCheckForScam(voice), isFalse);
      expect(await noAi.voiceMessageText(voice), isNull);

      for (final vm in [fromCaregiver, elderlyChat, caregiverView, noAi]) {
        vm.dispose();
      }
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Convert to text', () {
    test('words for the message bar; kept as voice when it fails', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final recorder = FakeAudioRecorderExternal();
      var now = DateTime(2030, 1, 1, 9);
      String? words = 'Saya sudah makan';
      final heard = <Uint8List>[];
      final sender = ConversationViewModel(
        conversation: caregiver.app.messagingViewModel.conversations.single,
        messaging: caregiver.app.messagingViewModel,
        voice: caregiver.app.voiceAssistanceViewModel,
        voiceMessages: VoiceMessageService(recorder: recorder),
        now: () => now,
        transcribe: (bytes) async {
          heard.add(bytes);
          return words;
        },
      );
      await settle();
      expect(sender.canConvertToText, isTrue);

      // The words come back for the message bar; nothing is sent.
      await sender.startRecording();
      now = now.add(const Duration(seconds: 3));
      final converted = await sender.convertRecordingToText();
      expect(converted.result, ConvertResult.converted);
      expect(converted.text, 'Saya sudah makan');
      expect(heard, [recorder.recording]);
      expect(sender.hasPendingVoice, isFalse);
      expect(sender.isRecording, isFalse);

      // Too short: Gemini is not asked.
      await sender.startRecording();
      now = now.add(const Duration(milliseconds: 300));
      expect(sender.recordingTooShort, isTrue);
      expect(
        (await sender.convertRecordingToText()).result,
        ConvertResult.tooShort,
      );
      expect(heard, hasLength(1));

      // Nothing said.
      words = '';
      await sender.startRecording();
      now = now.add(const Duration(seconds: 2));
      expect(
        (await sender.convertRecordingToText()).result,
        ConvertResult.nothingHeard,
      );

      // Gemini unreachable: the recording is kept and can still be sent.
      words = null;
      await sender.startRecording();
      now = now.add(const Duration(seconds: 4));
      expect(
        (await sender.convertRecordingToText()).result,
        ConvertResult.failed,
      );
      expect(sender.hasPendingVoice, isTrue);
      expect(await sender.sendPendingVoice(), AttachResult.sent);
      expect(sender.hasPendingVoice, isFalse);
      await settle();
      final voice = sender.messages.singleWhere((m) => m.isVoice);
      expect(voice.audioDuration, const Duration(seconds: 4));

      sender.dispose();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Message notifications', () {
    test('in the background: a notification that opens the chat', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      for (final (from, to, text) in [
        (caregiver, elderly, 'Dinner at 7'),
        (elderly, caregiver, 'Can you buy bread?'),
      ]) {
        final sender = ConversationViewModel(
          conversation: from.app.messagingViewModel.conversations.single,
          messaging: from.app.messagingViewModel,
          voice: from.app.voiceAssistanceViewModel,
        );
        await settle();
        await sender.send(text);
        await settle();
        sender.dispose();

        // Shown on the receiver's phone, for that conversation.
        final shown = to.notifications.messages.last;
        expect(shown.body, text);
        final linkId =
            to.app.messagingViewModel.conversations.single.link.linkId;
        expect(shown.payload, MessagingViewModel.payloadFor(linkId));

        // Tapping it asks the app to open that conversation (once).
        to.notifications.tap(NotificationTap(payload: shown.payload));
        await settle();
        expect(
          to.app.messagingViewModel.takeOpenRequest()?.link.linkId,
          linkId,
        );
        expect(to.app.messagingViewModel.takeOpenRequest(), isNull);
      }
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Profile photos', () {
    test('picked, shared with the linked caregiver, and removed', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final mine = elderly.app.profilePhotoViewModel;
      final photo = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9]);

      // Cancelling changes nothing and is not an error.
      elderly.picker.nextPhoto = null;
      expect(await mine.pick(fromCamera: false), isTrue);
      expect(mine.myPhoto, isNull);

      elderly.picker.nextPhoto = photo;
      expect(await mine.pick(fromCamera: true), isTrue);
      expect(elderly.picker.lastFromCamera, isTrue);
      expect(mine.myPhoto, photo);
      final stored = await firestore.doc('profile_photos/${elderly.uid}').get();
      expect(stored.data()!['userId'], elderly.uid);

      // Mei Ling sees Ah Kow's photo.
      final theirs = caregiver.app.profilePhotoViewModel;
      theirs.photoOf(elderly.uid);
      await settle();
      expect(theirs.photoOf(elderly.uid), photo);

      await mine.remove();
      await settle();
      expect(mine.myPhoto, isNull);
      expect(theirs.photoOf(elderly.uid), isNull);
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });
  });

  group('Calls', () {
    test('a video call rings, is answered, connects, ends and shows in the '
        'chat', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      expect(carer.isAvailable, isTrue);

      // Mei Ling video-calls Ah Kow.
      expect(
        await carer.startCall(
          caregiver.app.messagingViewModel.conversations.single,
          video: true,
        ),
        CallStartResult.started,
      );
      await settle();
      expect(carer.phase, CallPhase.outgoing);
      expect(carer.isRinging, isTrue);
      expect(caregiver.media.openedWithVideo, isTrue);
      expect(
        caregiver.permissions.requested,
        containsAll([AppPermission.microphone, AppPermission.camera]),
      );

      // Ah Kow's phone rings with who is calling.
      expect(elder.phase, CallPhase.incoming);
      expect(elder.otherName, 'Mei Ling');
      expect(elder.isVideo, isTrue);
      expect(elderly.ringtone.isRinging, isTrue);

      // He answers: the offer and answer cross, and so do network routes.
      expect(await elder.accept(), CallStartResult.started);
      await settle();
      expect(elderly.ringtone.isRinging, isFalse);
      expect(elderly.media.remoteDescription?['type'], 'offer');
      expect(caregiver.media.remoteDescription?['type'], 'answer');
      expect(elderly.media.receivedCandidates, isNotEmpty);
      expect(caregiver.media.receivedCandidates, isNotEmpty);
      expect(carer.phase, CallPhase.connecting);

      caregiver.media.connect();
      elderly.media.connect();
      expect(carer.phase, CallPhase.connected);
      expect(elder.phase, CallPhase.connected);
      expect(elder.usesMicrophone, isTrue);

      // Mute and camera off.
      elder.toggleMicrophone();
      elder.toggleCamera();
      expect(elderly.media.microphoneOn, isFalse);
      expect(elderly.media.cameraOn, isFalse);

      // Mei Ling hangs up: both phones finish.
      await carer.hangUp();
      await settle();
      expect(carer.phase, CallPhase.ended);
      expect(carer.endReason, CallEndReason.ended);
      expect(elder.phase, CallPhase.ended);
      expect(elderly.media.isOpen, isFalse);
      expect(caregiver.media.isOpen, isFalse);

      // The call is in the conversation's history, answered.
      final chat = elderly.app.createConversationViewModel(
        elderly.app.messagingViewModel.conversations.single,
      );
      await settle();
      final call = chat.callHistory.single;
      expect(call.status, CallStatus.ended);
      expect(call.video, isTrue);
      expect(call.wasAnswered, isTrue);
      expect(call.callerUserId, caregiver.uid);
      chat.dispose();
    });

    test('during a call either person switches voice to video and back; '
        'the other phone follows', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;

      // A voice call: no camera; Ah Kow cannot switch before answering.
      await carer.startCall(
        caregiver.app.messagingViewModel.conversations.single,
        video: false,
      );
      await settle();
      expect(caregiver.media.openedWithVideo, isFalse);
      expect(elder.canSwitchMode, isFalse);
      expect(await elder.accept(), CallStartResult.started);
      await settle();
      caregiver.media.connect();
      elderly.media.connect();
      expect(carer.isVideo, isFalse);
      expect(carer.canSwitchMode, isTrue);
      expect(elder.canSwitchMode, isTrue);

      // Ah Kow turns on video: Mei Ling's phone follows.
      expect(await elder.setVideo(true), isTrue);
      await settle();
      expect(elder.isVideo, isTrue);
      expect(elder.isCameraOn, isTrue);
      expect(elder.isSpeakerOn, isTrue);
      expect(elder.switchedByOther, isFalse);
      expect(elderly.media.videoChanges, [true]);
      expect(carer.isVideo, isTrue);
      expect(carer.switchedByOther, isTrue);
      expect(caregiver.media.videoChanges, [true]);

      // Mei Ling switches back to voice: both cameras go off.
      expect(await carer.setVideo(false), isTrue);
      await settle();
      expect(carer.isVideo, isFalse);
      expect(carer.switchedByOther, isFalse);
      expect(caregiver.media.videoChanges, [true, false]);
      expect(elder.isVideo, isFalse);
      expect(elder.isCameraOn, isFalse);
      expect(elder.switchedByOther, isTrue);
      expect(elderly.media.videoChanges, [true, false]);

      // Without the camera allowed, the switch to video does not happen.
      caregiver.permissions.granted.remove(AppPermission.camera);
      expect(await carer.setVideo(true), isFalse);
      await settle();
      expect(carer.isVideo, isFalse);
      expect(elder.isVideo, isFalse);
      caregiver.permissions.granted.add(AppPermission.camera);

      await carer.hangUp();
      await settle();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    test('a voice/video switch that cannot be saved changes neither '
        'phone', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      final conversation =
          caregiver.app.messagingViewModel.conversations.single;
      await carer.startCall(conversation, video: false);
      await settle();
      expect(await elder.accept(), CallStartResult.started);
      await settle();
      caregiver.media.connect();
      elderly.media.connect();

      // The call record cannot be written (as when the rules refuse it).
      final calls = await firestore
          .collection('caregiver_links/${conversation.link.linkId}/calls')
          .get();
      for (final doc in calls.docs) {
        await doc.reference.delete();
      }
      expect(await elder.setVideo(true), isFalse);
      expect(elder.switchFailed, isTrue);
      await settle();
      expect(elder.isVideo, isFalse);
      expect(elderly.media.videoChanges, isEmpty);
      expect(carer.isVideo, isFalse);

      await carer.hangUp();
      await elder.hangUp();
      await settle();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    test('hanging up right after Accept, before the answer is stored: the '
        'caller stops ringing and the late answer is not sent', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      final conversation =
          caregiver.app.messagingViewModel.conversations.single;
      await carer.startCall(conversation, video: false);
      await settle();
      final hold = Completer<void>();
      elderly.media.holdAnswer = hold;
      final accepting = elder.accept();
      await settle();
      expect(elder.phase, CallPhase.connecting);
      await elder.hangUp();
      await settle();
      expect(carer.phase, CallPhase.ended);
      hold.complete();
      expect(await accepting, CallStartResult.failed);
      await settle();
      final calls = await firestore
          .collection('caregiver_links/${conversation.link.linkId}/calls')
          .get();
      expect(calls.docs.single.data()['status'], 'declined');
      expect(calls.docs.single.data()['answer'], isNull);
      await Future<void>.delayed(const Duration(seconds: 3));
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    test('answering fails while setting up: the caller is told at once, not '
        'after the ring time', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      await carer.startCall(
        caregiver.app.messagingViewModel.conversations.single,
        video: false,
      );
      await settle();
      elderly.media.failAnswer = true;
      expect(await elder.accept(), CallStartResult.failed);
      await settle();
      expect(elder.endReason, CallEndReason.failed);
      expect(carer.phase, CallPhase.ended);
      expect(carer.endReason, CallEndReason.failed);
      await Future<void>.delayed(const Duration(seconds: 3));
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    test('the caller can turn on video while it rings: the other phone '
        'rings as a video call and answers with video', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      await carer.startCall(
        caregiver.app.messagingViewModel.conversations.single,
        video: false,
      );
      await settle();
      expect(carer.isRinging, isTrue);
      expect(elder.isVideo, isFalse);
      expect(carer.canSwitchMode, isTrue);
      expect(elder.canSwitchMode, isFalse, reason: 'not answered yet');

      expect(await carer.setVideo(true), isTrue);
      await settle();
      expect(carer.isVideo, isTrue);
      expect(caregiver.media.videoChanges, [true]);
      expect(elder.phase, CallPhase.incoming);
      expect(elder.isVideo, isTrue);

      expect(await elder.accept(), CallStartResult.started);
      await settle();
      expect(elderly.media.openedWithVideo, isTrue);
      caregiver.media.connect();
      elderly.media.connect();
      await settle();
      expect(elder.isVideo, isTrue);
      expect(carer.isVideo, isTrue);

      await carer.hangUp();
      await settle();
      await elderly.app.authViewModel.logout();
      await caregiver.app.authViewModel.logout();
    });

    test('"Call" on a linked contact rings in the app; a failed call offers '
        'the phone; others and emergencies use the phone', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final contacts = elderly.app.contactListViewModel;
      final elder = elderly.app.callViewModel;
      final meiLing = contacts.contacts.single;

      expect(await contacts.call(meiLing), isTrue);
      await settle();
      expect(elder.phase, CallPhase.outgoing);
      expect(elder.isVideo, isFalse);
      expect(caregiver.app.callViewModel.phase, CallPhase.incoming);
      expect(elderly.dialler.dialled, isEmpty, reason: 'not the phone');

      // She answers, but the connection fails: offer the phone.
      expect(
        await caregiver.app.callViewModel.accept(),
        CallStartResult.started,
      );
      await settle();
      elderly.media.fail();
      await settle();
      expect(elder.phase, CallPhase.ended);
      expect(elder.endReason, CallEndReason.failed);
      expect(elder.offersPhoneCall, isTrue);
      // The phone app does not open: the number and Try again stay.
      elderly.dialler.fail = true;
      await elder.callByPhone();
      expect(elder.phase, CallPhase.ended);
      expect(elder.phoneCallFailed, isTrue);
      expect(elder.fallbackPhone, '+60123456789');
      elderly.dialler.fail = false;
      await elder.callByPhone();
      expect(elder.phase, CallPhase.idle);
      expect(elderly.dialler.dialled, ['+60123456789']);

      // "Call by phone" is always there (the SOS screen's other way).
      await settle();
      await Future<void>.delayed(const Duration(seconds: 2));
      await contacts.callByPhone(meiLing);
      expect(elderly.dialler.dialled, hasLength(2));
      expect(elder.phase, CallPhase.idle);

      // Someone without a linked account: the phone. Only PulseChat users
      // can be added, so Ah Seng has an (elderly) account.
      await firestore.doc('phone_directory/+60129998888').set({
        'userId': 'ah-seng',
        'name': 'Ah Seng',
        'role': 'elderly',
      });
      final form =
          elderly.app.createContactFormViewModel(elderlyUserId: elderly.uid)
            ..name = 'Ah Seng'
            ..phone = '0129998888'
            ..setRelationship('Son');
      await form.save();
      await settle();
      final ahSeng = contacts.contacts.firstWhere((c) => c.name == 'Ah Seng');
      expect(await contacts.call(ahSeng), isTrue);
      expect(elderly.dialler.dialled.last, '+60129998888');
    });

    test('SOS: the call rings in the caregiver\'s app first; declined or not '
        'answered, the phone line opens by itself', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final contacts = elderly.app.contactListViewModel;
      final elder = elderly.app.callViewModel;
      final meiLing = contacts.contacts.single;

      expect(await contacts.call(meiLing, emergency: true), isTrue);
      await settle();
      expect(elder.phase, CallPhase.outgoing);
      expect(caregiver.app.callViewModel.phase, CallPhase.incoming);
      expect(elderly.dialler.dialled, isEmpty, reason: 'in the app first');

      await caregiver.app.callViewModel.decline();
      await settle();
      expect(elder.endReason, CallEndReason.declined);
      expect(elder.switchingToPhone, isTrue);
      await Future<void>.delayed(
        CallViewModel.emergencyPhoneAfter + const Duration(milliseconds: 500),
      );
      await settle();
      expect(elderly.dialler.dialled, ['+60123456789']);
      expect(elder.phase, CallPhase.idle);

      // An ordinary call declined: no phone call by itself.
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(await contacts.call(meiLing), isTrue);
      await settle();
      await caregiver.app.callViewModel.decline();
      await settle();
      expect(elder.offersPhoneCall, isFalse);
      await Future<void>.delayed(const Duration(seconds: 4));
      expect(elderly.dialler.dialled, hasLength(1));
    });

    test('declined, refused permission, and not answered', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carer = caregiver.app.callViewModel;
      final elder = elderly.app.callViewModel;
      final conversation =
          caregiver.app.messagingViewModel.conversations.single;

      // No microphone: no call.
      caregiver.permissions.granted = {};
      expect(
        await carer.startCall(conversation, video: false),
        CallStartResult.permissionDenied,
      );
      expect(carer.phase, CallPhase.idle);
      caregiver.permissions.granted = AppPermission.values.toSet();

      // Ah Kow declines a voice call.
      await carer.startCall(conversation, video: false);
      await settle();
      expect(elder.phase, CallPhase.incoming);
      expect(elder.isVideo, isFalse);
      await elder.decline();
      await settle();
      expect(elder.phase, CallPhase.idle);
      expect(elderly.ringtone.isRinging, isFalse);
      expect(carer.phase, CallPhase.ended);
      expect(carer.endReason, CallEndReason.declined);
      expect(caregiver.media.isOpen, isFalse);

      // Mei Ling gives up before he answers: his phone stops ringing.
      await settle();
      await Future<void>.delayed(const Duration(seconds: 2));
      await settle();
      expect(carer.phase, CallPhase.idle);
      await carer.startCall(conversation, video: true);
      await settle();
      expect(elder.phase, CallPhase.incoming);
      await carer.hangUp();
      await settle();
      expect(elder.phase, CallPhase.ended);
      expect(elder.endReason, CallEndReason.missed);
      expect(elderly.ringtone.isRinging, isFalse);

      // His chat shows both calls; the second one as missed.
      final chat = elderly.app.createConversationViewModel(
        elderly.app.messagingViewModel.conversations.single,
      );
      await settle();
      expect(chat.callHistory.map((c) => c.status), [
        CallStatus.declined,
        CallStatus.missed,
      ]);
      expect(chat.callHistory.last.wasAnswered, isFalse);
      chat.dispose();
    });
  });

  group('Message menu', () {
    test('reply, react and delete for everyone', () async {
      final (elderly, caregiver) = await _linkedPair(firestore);
      final carerChat = caregiver.app.createConversationViewModel(
        caregiver.app.messagingViewModel.conversations.single,
      );
      final elderChat = elderly.app.createConversationViewModel(
        elderly.app.messagingViewModel.conversations.single,
      );
      await settle();
      expect(await carerChat.send('Have you eaten?'), isTrue);
      await settle();

      // Ah Kow answers that message.
      final question = elderChat.messages.single;
      elderChat.startReply(question, preview: question.messageText);
      expect(elderChat.replyingTo, same(question));
      expect(await elderChat.send('Yes, rice'), isTrue);
      await settle();
      expect(elderChat.replyingTo, isNull);
      final answer = carerChat.messages.last;
      expect(answer.replyToId, question.messageId);
      expect(answer.replyToText, 'Have you eaten?');

      // Mei Ling reacts, then taps the same emoji again to take it away.
      expect(await carerChat.react(answer, '❤️'), isTrue);
      await settle();
      expect(elderChat.messages.last.reactions.values, ['❤️']);
      expect(await carerChat.react(carerChat.messages.last, '❤️'), isTrue);
      await settle();
      expect(elderChat.messages.last.reactions, isEmpty);

      // Only the sender deletes for everyone; a note stays.
      expect(await carerChat.deleteForEveryone(answer), isFalse);
      expect(
        await elderChat.deleteForEveryone(elderChat.messages.last),
        isTrue,
      );
      await settle();
      expect(carerChat.messages.last.deleted, isTrue);
      expect(carerChat.messages.last.messageText, isEmpty);

      carerChat.dispose();
      elderChat.dispose();
    });
  });
}
