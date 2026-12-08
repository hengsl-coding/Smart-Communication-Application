import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/view/Scam Check View/scam_check_view.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Scam Check ViewModel/scam_check_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/elderly_home_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Scam Inbox, Calling and Messaging Detection (Heng Siang Lun, UC-04,
/// FR04_1 – FR04_14).
void main() {
  _callWarningTests();

  const trusted = <TrustedSender>[
    (name: 'Mei Ling', phoneNumber: '+60123456789'),
  ];

  group('ScamDetector', () {
    final detector = ScamDetector();

    // Prepared samples written to resemble real messages in Malaysia:
    // (message, sender, expected level). Labels are what a careful person
    // would advise, not tuned to the rules.
    const samples = <(String, String?, ScamRiskLevel)>[
      // Scams
      (
        'URGENT: Your Maybank account has been blocked. Click http://maybank-verify.xyz to verify your account within 24 hours.',
        '+60178889999',
        ScamRiskLevel.high,
      ),
      (
        'Congratulations! You have won RM5000 in our lucky draw. Pay a processing fee of RM50 to claim your prize.',
        null,
        ScamRiskLevel.high,
      ),
      (
        'This is Pos Laju. Your parcel is held at customs. Pay RM8.50 at bit.ly/poslaju-pay now to release it.',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Pegawai LHDN: Anda ada tunggakan cukai. Bayar segera atau tindakan undang undang akan diambil. Hubungi 03-2711 9999.',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Police here. Your IC number is linked to money laundering. Transfer your savings to a safe account immediately.',
        'Private number',
        ScamRiskLevel.high,
      ),
      (
        'Mak, ni nombor baru saya. Telefon lama rosak. Boleh tolong bank in RM800 sekarang juga? Nanti saya bayar balik.',
        '+60112223344',
        ScamRiskLevel.high,
      ),
      (
        'Please send me the 6 digit OTP you just received, it was sent to you by mistake.',
        '+60198887766',
        ScamRiskLevel.high,
      ),
      (
        'Akaun bank anda dibekukan. Sila sahkan akaun dengan memberikan kata laluan dan TAC di pautan ini: www.bnm-secure.top',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Guaranteed return of 30% monthly! Invest in our crypto plan now. WhatsApp wa.me/601122334455',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Pinjaman segera tanpa dokumen! Bayar yuran pemprosesan RM200 dahulu untuk kelulusan.',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Your Unifi bill is overdue. Your line will be suspended today. Pay now at unifi-bill.online',
        null,
        ScamRiskLevel.high,
      ),
      (
        'Tahniah! Anda menang hadiah cabutan bertuah. Klik pautan untuk tuntut: tinyurl.com/hadiah123',
        null,
        ScamRiskLevel.high,
      ),
      // Suspicious, worth checking with someone
      (
        'Hi, I am from the bank. Can you confirm your full name and address for our records?',
        '+60162223333',
        ScamRiskLevel.medium,
      ),
      (
        'Your parcel could not be delivered. Visit www.track-parcel.info for details.',
        null,
        ScamRiskLevel.medium,
      ),
      (
        'Earn RM300 a day working from home. Contact 012-998 7766 for more details.',
        null,
        ScamRiskLevel.medium,
      ),
      ('', '+85251234567', ScamRiskLevel.low),
      ('', 'Private number', ScamRiskLevel.low),
      (
        'Hello uncle, I am a friend of your son. Can you lend me some money? Please transfer to my account.',
        '+60134445566',
        ScamRiskLevel.high,
      ),
      // Ordinary messages
      (
        'Pa, I will come home for dinner tonight.',
        '+60123456789',
        ScamRiskLevel.low,
      ),
      (
        'Jangan lupa makan ubat pukul 8 malam ya mak.',
        'Mei Ling',
        ScamRiskLevel.low,
      ),
      (
        'Your clinic appointment is on Monday at 10 am. See you.',
        null,
        ScamRiskLevel.low,
      ),
      ('Happy birthday grandpa! We love you.', null, ScamRiskLevel.low),
      ('Selamat Hari Raya, maaf zahir dan batin.', null, ScamRiskLevel.low),
      (
        'The prayer meeting is moved to Thursday evening.',
        null,
        ScamRiskLevel.low,
      ),
      (
        'Can you pick up the grandchildren from school today?',
        '+60123456789',
        ScamRiskLevel.low,
      ),
      ('Weather is hot today, drink more water.', null, ScamRiskLevel.low),
      ('', '+60123456789', ScamRiskLevel.low),
      (
        'Dad, I transferred RM200 to your account for groceries.',
        '+60123456789',
        ScamRiskLevel.low,
      ),
      ('Kedai runcit tutup awal hari ini.', null, ScamRiskLevel.low),
      (
        'Your medicine refill is ready for collection at the pharmacy.',
        null,
        ScamRiskLevel.low,
      ),
    ];

    test('classifies the prepared samples (≥ 80%)', () {
      final misses = <String>[];
      for (final (message, sender, expected) in samples) {
        final level = detector
            .analyse(content: message, sender: sender, trusted: trusted)
            .riskLevel;
        if (level != expected) {
          misses.add(
            '"${message.isEmpty ? sender : message}" → '
            '${level.name} (expected ${expected.name})',
          );
        }
      }
      final accuracy = 1 - misses.length / samples.length;
      // ignore: avoid_print
      print(
        'Scam risk accuracy: ${(accuracy * 100).toStringAsFixed(1)}% '
        '(${samples.length - misses.length}/${samples.length})\n'
        '${misses.join('\n')}',
      );
      expect(accuracy, greaterThanOrEqualTo(0.8));
    });

    test('lists the reasons it found (FR04_5)', () {
      final analysis = detector.analyse(
        content: 'Your account is blocked. Send the OTP and click bit.ly/x1',
      );
      expect(
        analysis.indicators,
        containsAll([
          ScamIndicator.sensitiveDetails,
          ScamIndicator.urgencyOrThreat,
          ScamIndicator.link,
          ScamIndicator.shortOrOddLink,
        ]),
      );
      expect(analysis.mainIndicator, ScamIndicator.sensitiveDetails);
      expect(analysis.matchedWords, contains('otp'));
    });

    test('a trusted sender lowers the risk but an OTP request still warns', () {
      final family = detector.analyse(
        content: 'Please send me the OTP you received',
        sender: '012-345 6789',
        trusted: trusted,
      );
      expect(family.senderIsTrusted, isTrue);
      expect(family.trustedSenderName, 'Mei Ling');
      expect(family.riskLevel, ScamRiskLevel.medium);
    });

    test('the input type is identified (FR04_1)', () {
      expect(
        detector.analyse(content: '', sender: '+60111111111').sourceType,
        ScamSourceType.caller,
      );
      expect(
        detector.analyse(content: 'Hello how are you').sourceType,
        ScamSourceType.message,
      );
    });

    test('too little to analyse is not classified (E3)', () {
      expect(
        () => detector.analyse(content: 'hi'),
        throwsA(isA<InsufficientContentException>()),
      );
      expect(
        () => detector.analyse(content: '  ', sender: ' '),
        throwsA(isA<InsufficientContentException>()),
      );
    });

    group('conversations', () {
      List<ConversationLine> chat(List<String> texts) => [
        for (final (i, t) in texts.indexed)
          (text: t, sentAt: DateTime(2030, 1, 1, 9, i)),
      ];

      test('friendly first, then money: trust-then-ask, kind and messages', () {
        final result = detector.analyseConversation(
          sender: 'Daniel',
          lines: chat([
            'Good morning dear, how are you today?',
            'I miss you so much, I will visit you soon my love',
            'Did you sleep well last night?',
            'Darling my gift for you is stuck at customs, please transfer RM800 fee to 7612345678 urgently',
            'Please bank in today, I need it now',
          ]),
        );
        expect(result.sourceType, ScamSourceType.chat);
        expect(result.indicators, contains(ScamIndicator.trustThenAsk));
        expect(result.indicators, contains(ScamIndicator.repeatedPressure));
        expect(result.riskLevel, ScamRiskLevel.high);
        expect(result.scamType, ScamType.love);
        // Only the messages that raised the risk, oldest first.
        expect(result.flaggedMessages, hasLength(2));
        expect(result.flaggedMessages.first, contains('customs'));
        expect(result.numbersToCheck, ['7612345678']);
      });

      test('an everyday family chat stays low', () {
        final result = detector.analyseConversation(
          sender: 'Mei Ling',
          trusted: trusted,
          lines: chat([
            'Ma, have you eaten lunch?',
            'I will come home on Saturday with the kids',
            'Remember to take your blood pressure pill',
          ]),
        );
        expect(result.riskLevel, ScamRiskLevel.low);
        expect(result.scamType, isNull);
        expect(result.flaggedMessages, isEmpty);
      });

      test('a Macau scam is named as a fake officer', () {
        final result = detector.analyseConversation(
          lines: chat([
            'This is Inspector Lim from Bukit Aman police.',
            'Your IC is linked to a money laundering case and a warrant of arrest.',
            'Transfer your savings to the safe account now or you will be arrested today.',
          ]),
        );
        expect(result.riskLevel, ScamRiskLevel.high);
        expect(result.scamType, ScamType.officerImpersonation);
      });

      test(
        'only the newest messages count, and empty chats are not checked',
        () {
          expect(
            () => detector.analyseConversation(lines: chat(['', '  '])),
            throwsA(isA<InsufficientContentException>()),
          );
          final old = [
            for (var i = 0; i < ScamDetector.recentLimit; i++)
              'See you at dinner tonight at seven',
          ];
          final result = detector.analyseConversation(
            lines: chat(['Send me your OTP number now, urgent', ...old]),
          );
          expect(result.riskLevel, ScamRiskLevel.low);
        },
      );
    });
  });

  group('ScamCheckViewModel', () {
    late AppDependencies app;
    late FakeTextToSpeechExternal tts;
    late FakePhoneDiallerExternal dialler;
    late FakeInAppCalls inApp;
    late ScamCheckViewModel scam;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      tts = FakeTextToSpeechExternal(autoComplete: true);
      dialler = FakePhoneDiallerExternal();
      app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: tts,
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        phoneDiallerExternal: dialler,
      );
      inApp = FakeInAppCalls(app);
      await _registerWithContact(app);
      await settle();
      scam = app.scamCheckViewModel;
    });

    tearDown(() => app.authViewModel.logout());

    const scamText =
        'URGENT: your bank account is frozen. Send your TAC and pay the fee at bit.ly/unfreeze';

    test('high risk: stored, SCAM_WARNING sent to voice assistance', () async {
      final record = await scam.check(
        content: scamText,
        sender: '+60175556666',
      );
      await settle();
      expect(record!.riskLevel, ScamRiskLevel.high);
      expect(record.warningText, startsWith('High scam risk detected.'));
      // FR04_10: stored (and synced) as a ScamDetectionRecord.
      final stored = scam.history.single;
      expect(stored.matchedCategory, 'OTP_OR_PASSWORD');
      expect(stored.senderContact, '+60175556666');
      // FR04_13: handed to Siah's subsystem as a SCAM_WARNING action.
      final request = app.voiceCommandViewModel.lastRequest!;
      expect(request.actionName, 'SCAM_WARNING');
      expect(app.voiceCommandViewModel.lastResult!.isSuccess, isTrue);
      expect(tts.spoken.first, startsWith('High scam risk detected.'));
      final logs = app.intentRepository.integrationLogsFor(
        app.authViewModel.currentUser!.userId,
      );
      expect(logs.first['request']['action'], 'SCAM_WARNING');
      // FR04_14: the primary contact is offered.
      expect(scam.suggestedContact?.name, 'Mei Ling');
      expect(await scam.callSuggestedContact(), isTrue);
      expect(inApp.called, ['+60123456789']);
      expect(dialler.dialled, isEmpty, reason: 'never the phone');
    });

    test('voice warning and caregiver offer follow the profile', () async {
      await app.userProfileViewModel.setScamWarningsAloud(false);
      await app.userProfileViewModel.setScamSuggestCaregiver(false);
      await scam.check(content: scamText);
      await settle();
      expect(tts.spoken, isEmpty);
      expect(app.voiceCommandViewModel.lastRequest, isNull);
      expect(scam.suggestedContact, isNull);
    });

    test('safety actions: explain, block, report (Figure 4.5.8)', () async {
      await scam.check(content: scamText, sender: '+60175556666');
      await settle();
      expect(scam.analysis!.riskPercent, greaterThan(50));

      // Explain: advice per sign, spoken, recorded.
      tts.spoken.clear();
      await scam.explain();
      await settle();
      expect(scam.explanation(), contains(startsWith('Banks, the police')));
      expect(tts.spoken.join(' '), contains('never ask for your OTP'));
      expect(scam.hasDone(ScamUserAction.explained), isTrue);

      // Block: later checks from the same number are High risk.
      expect(scam.canBlockSender, isTrue);
      await scam.blockSender();
      expect(scam.senderBlocked, isTrue);
      expect(scam.blockedSenders, ['+60175556666']);
      final again = await scam.check(
        content: 'Hello, are you free today?',
        sender: '017-555 6666',
      );
      expect(again!.indicators, contains(ScamIndicator.blockedSender));
      expect(again.riskLevel, ScamRiskLevel.high);
      await scam.unblock('+60175556666');
      expect(scam.blockedSenders, isEmpty);

      // Report: recorded, dialler opened at 997 (the user decides).
      await scam.check(content: scamText, sender: '+60175556666');
      expect(await scam.report(), isTrue);
      expect(dialler.dialled.last, '997');
      expect(scam.history.first.userActions, [ScamUserAction.reported]);
    });

    test('a trusted contact cannot be blocked', () async {
      await scam.check(content: 'Send me the OTP please', sender: '0123456789');
      expect(scam.canBlockSender, isFalse);
    });

    test('low risk gives M4 and no warning action', () async {
      final record = await scam.check(
        content: 'I will come home for dinner tonight',
        sender: '0123456789',
      );
      await settle();
      expect(record!.riskLevel, ScamRiskLevel.low);
      expect(record.warningText, startsWith('Low scam risk detected.'));
      expect(app.voiceCommandViewModel.lastRequest, isNull);
      expect(scam.analysis!.trustedSenderName, 'Mei Ling');
    });

    test('insufficient content gives M6 and stores nothing', () async {
      expect(await scam.check(content: 'ok'), isNull);
      expect(scam.problem, ScamCheckProblem.insufficient);
      expect(scam.history, isEmpty);
    });
  });

  group('Scam check screen', () {
    Future<AppDependencies> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      final app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        imagePickerExternal: FakeImagePickerExternal(),
        phoneDiallerExternal: FakePhoneDiallerExternal(),
      );
      await _registerWithContact(app);
      await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('home tile → chats and the watch; a message → high risk', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      // To the end of the home screen, clear of the chat button.
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scam check'));
      await tester.pumpAndSettle();
      expect(find.byType(ScamCheckView), findsOneWidget);
      // Checking a chat and the scam watch; no box to type a message.
      expect(find.text('Check a chat'), findsOneWidget);
      expect(find.text('Automatic scam watch'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // A received message ("Check for scam") is checked straight away.
      openScamCheckView(
        tester.state<NavigatorState>(find.byType(Navigator).first),
        message:
            'Congratulations! You won a prize. Pay the fee and send your OTP.',
      );
      await tester.pumpAndSettle();
      expect(app.scamCheckViewModel.result?.riskLevel, ScamRiskLevel.high);
      final list = find
          .descendant(
            of: find.byType(ScamCheckView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Ask Mei Ling for help'),
        300,
        scrollable: list,
      );
      expect(
        find.textContaining(RegExp('high risk', caseSensitive: false)),
        findsWidgets,
      );
      expect(
        find.text('It asks for an OTP, PIN, password or personal details.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Recent checks'),
        300,
        scrollable: list,
      );
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('a high-risk result fits a small phone at 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await pumpApp(tester);
      openScamCheckView(
        tester.state<NavigatorState>(find.byType(Navigator).first),
        message:
            'URGENT: your bank account is blocked. Click bit.ly/x and send '
            'your OTP now.',
      );
      await tester.pumpAndSettle();
      expect(app.scamCheckViewModel.result?.riskLevel, ScamRiskLevel.high);
      // The result first, with its ring; the protection status below.
      expect(find.text('HIGH RISK'), findsOneWidget);
      final list = find
          .descendant(
            of: find.byType(ScamCheckView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final text in [
        'Explain this to me',
        'Report to the National Scam Response Centre (997)',
        'Automatic scam watch',
      ]) {
        await tester.scrollUntilVisible(find.text(text), 300, scrollable: list);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: text);
      }
      // "Explain" shows the tips; closing the result clears it.
      await tester.scrollUntilVisible(
        find.text('Explain this to me'),
        -300,
        scrollable: list,
      );
      // Let the swipe come to rest first.
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Explain this to me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explain this to me'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.lightbulb_rounded), findsWidgets);
      await tester.scrollUntilVisible(
        find.byTooltip('Close the result'),
        -300,
        scrollable: list,
      );
      await tester.tap(find.byTooltip('Close the result'));
      await tester.pumpAndSettle();
      expect(find.text('HIGH RISK'), findsNothing);
      expect(tester.takeException(), isNull);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });

    testWidgets('"Is this a scam" to the AI Assistant opens the check', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Is this a scam');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(onPage(find.text('Open the scam check?')), findsOneWidget);
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.byType(ScamCheckView), findsOneWidget);
      await app.authViewModel.logout();
      await tester.pumpAndSettle();
    });
  });
}

/// Scam call warnings (Android call screening): asked for, configured with
/// the trusted contacts, blocked senders and texts; calls never blocked.
void _callWarningTests() {
  group('Scam call warnings', () {
    late AppDependencies app;
    late FakeCallScreeningExternal calls;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
      calls = FakeCallScreeningExternal();
      app = await AppDependencies.initialise(
        connectFirebase: false,
        localNotificationsExternal: FakeLocalNotificationsExternal(),
        textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
        locationExternal: FakeLocationExternal(),
        motionSensorsExternal: FakeMotionSensorsExternal(),
        foregroundServiceExternal: FakeForegroundServiceExternal(),
        speechRecognitionExternal: FakeSpeechRecognitionExternal(),
        phoneDiallerExternal: FakePhoneDiallerExternal(),
        callScreeningExternal: calls,
      );
      await _registerWithContact(app);
      await settle();
    });

    test('turning on asks Android once, then sends contacts, blocked '
        'numbers and texts', () async {
      final scam = app.scamCheckViewModel;
      await scam.refreshCallWarnings();
      expect(scam.callWarningsSupported, isTrue);
      expect(scam.callWarningsOn, isFalse);

      await scam.setCallWarnings(true);
      expect(calls.roleRequests, 1);
      expect(scam.callWarningsOn, isTrue);
      final sent = calls.configured!;
      expect(sent.enabled, isTrue);
      expect(sent.trusted.single, contains('123456789'));
      expect(sent.texts['title_overseas'], 'Possible scam call from overseas');
      expect(sent.texts['body'], contains('OTP'));

      // A sender blocked after a check is sent too.
      await scam.check(
        content: 'Congratulations, you won a prize. Pay the fee now.',
        sender: '+60178889999',
      );
      await scam.blockSender();
      expect(calls.configured!.blocked.single, '+60178889999');

      // Off: the phone stops warning, and is not asked again later.
      await scam.setCallWarnings(false);
      expect(calls.configured!.enabled, isFalse);
      await scam.setCallWarnings(true);
      expect(calls.roleRequests, 1);
    });

    test('refused by the user: stays off and says so', () async {
      calls.allow = false;
      final scam = app.scamCheckViewModel;
      await scam.setCallWarnings(true);
      expect(scam.callWarningsOn, isFalse);
      expect(scam.callRoleRefused, isTrue);
      expect(calls.configured, isNull);
    });

    test('warned calls are listed and can be cleared', () async {
      calls.calls = [
        (number: '+447700900123', kind: 'overseas', at: DateTime(2030)),
      ];
      final scam = app.scamCheckViewModel;
      await scam.refreshCallWarnings();
      expect(scam.warnedCalls.single.kind, 'overseas');
      await scam.clearWarnedCalls();
      expect(scam.warnedCalls, isEmpty);
    });
  });
}

Future<void> _registerWithContact(AppDependencies app) async {
  await app.authViewModel.register(
    name: 'Ah Kow',
    age: 75,
    role: UserRole.elderly,
    email: 'ahkow@example.com',
    password: 'secret1',
  );
  final form =
      app.createContactFormViewModel(
          elderlyUserId: app.authViewModel.currentUser!.userId,
          isInitialSetup: true,
        )
        ..name = 'Mei Ling'
        ..phone = '0123456789'
        ..setRelationship('Daughter')
        ..setPrimary(true);
  await form.save();
  await app.safeZoneViewModel.markSetupOffered();
}
