import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/UI_layer/view/Privacy View/privacy_views.dart';
import 'package:smart_communication_app/UI_layer/view/Settings View/profile_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/UI_layer/view/Smart Reminder View/reminder_list_view.dart';
import 'package:smart_communication_app/UI_layer/view/Smart Reminder View/widgets/reminder_card.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/elderly_home_view.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

void main() {
  late AppDependencies dependencies;
  late FakeLocalNotificationsExternal notifications;
  late FakeTextToSpeechExternal tts;
  late FakeLocationExternal gps;
  late FakeMotionSensorsExternal sensors;
  late FakePhoneDiallerExternal dialler;
  late FakeInAppCalls inApp;

  Future<void> pumpApp(WidgetTester tester) async {
    // A typical phone screen (411 x 914 logical pixels).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    notifications = FakeLocalNotificationsExternal();
    tts = FakeTextToSpeechExternal(autoComplete: true);
    gps = FakeLocationExternal()..current = readingNear(accuracy: 8);
    sensors = FakeMotionSensorsExternal();
    dialler = FakePhoneDiallerExternal();
    dependencies = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: notifications,
      textToSpeechExternal: tts,
      locationExternal: gps,
      motionSensorsExternal: sensors,
      phoneDiallerExternal: dialler,
    );
    inApp = FakeInAppCalls(dependencies);
    await tester.pumpWidget(SmartCommunicationApp(dependencies: dependencies));
    await tester.pumpAndSettle();
  }

  /// Signs out so session timers stop before the test ends.
  Future<void> signOut(WidgetTester tester) async {
    await dependencies.authViewModel.logout();
    await tester.pumpAndSettle();
  }

  /// Scrolls the top-most form until [text] is visible, then taps it.
  Future<void> tapInForm(WidgetTester tester, String text) async {
    // Snackbars from earlier steps would otherwise cover bottom buttons.
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Built is not the same as on screen (the list builds ahead).
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Registers Ah Kow, adds an emergency contact and stops at the optional
  /// Safe-Zone step.
  Future<void> registerUntilSafeZoneStep(WidgetTester tester) async {
    await tester.tap(find.text('English'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ah Kow');
    await tester.enterText(fields.at(1), '75');
    await tester.enterText(fields.at(2), 'ahkow@example.com');
    await tester.enterText(fields.at(3), '012-777 8888');
    await tester.enterText(fields.at(4), 'Secret#12');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.pumpAndSettle();
    // The privacy notice must be agreed to.
    final agree = find.text('I have read and agree to the privacy notice');
    await tester.ensureVisible(agree);
    await tester.pumpAndSettle();
    await tester.tap(agree);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Safety setup'), findsOneWidget);
    await tester.tap(find.text('Add emergency contact'));
    await tester.pumpAndSettle();
    final contactFields = find.byType(TextFormField);
    await tester.enterText(contactFields.at(0), 'Mei Ling');
    await tester.tap(find.text('Daughter'));
    await tester.enterText(contactFields.at(2), '012-345 6789');
    await tapInForm(tester, 'Save');
    expect(find.text('Set up a Safe Zone?'), findsOneWidget);
  }

  Future<void> registerElderlyWithContact(WidgetTester tester) async {
    await registerUntilSafeZoneStep(tester);
    await tapInForm(tester, 'Skip for now');
    // A new account: the tour once (skipped here; see its own test).
    expect(find.text('Welcome to PulseChat'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
  }

  testWidgets('new elderly user: language → register → safety setup → home', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    expect(find.byType(ElderlyHomeView), findsOneWidget);
    // No call button on the home screen: calls start from Contacts or a
    // chat.
    expect(find.text('Call Mei Ling'), findsNothing);
    await signOut(tester);
  });

  testWidgets('swipe left and right between Chats, Contacts, Health and '
      'Profile; the bar follows, and tapping it still works', (tester) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);
    int selected() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    Future<void> swipe(double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1500);
      await tester.pumpAndSettle();
    }

    expect(selected(), 0);
    await swipe(-200);
    expect(selected(), 1, reason: 'Contacts');
    await swipe(-200);
    expect(selected(), 2, reason: 'Health');
    await swipe(-200);
    expect(selected(), 3, reason: 'Profile');
    // The last tab: no further.
    await swipe(-200);
    expect(selected(), 3);
    await swipe(200);
    expect(selected(), 2);

    // Tapping the bar slides there too.
    await tester.tap(find.byIcon(Icons.forum_outlined));
    await tester.pumpAndSettle();
    expect(selected(), 0);
    expect(find.text('Reminders'), findsWidgets, reason: 'the Chats page');

    // The own photo at the top opens Profile.
    await tester.tap(find.byTooltip('Open my profile'));
    await tester.pumpAndSettle();
    expect(selected(), 3);
    await signOut(tester);
  });

  testWidgets('adding a number already saved says which contact has it, '
      'and opens that contact', (tester) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);
    await tester.tap(find.byIcon(Icons.contacts_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add contact').first);
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Son');
    await tester.tap(find.text('Son').last);
    await tester.enterText(fields.at(2), '012-345 6789');
    await tapInForm(tester, 'Save');

    expect(find.text('Already in your contacts'), findsOneWidget);
    expect(find.textContaining('already saved as Mei Ling'), findsOneWidget);
    await tester.tap(find.text('Open contact'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Mei Ling'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await signOut(tester);
  });

  testWidgets('log out and delete account are at the bottom of the Profile', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);
    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    final scrollable = find.descendant(
      of: find.byType(ProfileView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Delete my account and data'),
      300,
      scrollable: scrollable.first,
    );
    await tester.ensureVisible(find.text('Delete my account and data'));
    await tester.pumpAndSettle();
    // Delete opens its own page, where the password is asked for.
    await tester.tap(find.text('Delete my account and data'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountView), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('New here? Create an account'), findsOneWidget);
  });

  testWidgets('creating a daily medication reminder schedules it', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    // No Reminders tab: the reminder bar on the home page opens them.
    expect(
      find.text('No reminders coming up · Tap to add one'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    // Medicine is part of the daily routine, under the appointments
    // calendar; its quick choice fills in the kind and the usual time.
    await tester.scrollUntilVisible(
      find.text('Add to daily routine'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ReminderListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to daily routine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take medicine'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Take medicine'), findsOne);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Blood pressure pill',
    );
    await tapInForm(tester, 'Save');

    // In the daily routine (once: not also on the appointments calendar).
    final list = find.byType(ReminderListView);
    expect(
      find.widgetWithText(ReminderCard, 'Blood pressure pill'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: list, matching: find.text('Blood pressure pill')),
      findsOneWidget,
    );
    final scheduled = notifications.scheduled.values.single;
    expect(scheduled.title, 'Blood pressure pill');
    expect(scheduled.actionLabels, ['Taken', 'Snooze 10 min']);

    // Under the calendar.
    await tester.ensureVisible(find.text('Read aloud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read aloud'));
    await tester.pumpAndSettle();
    expect(tts.spoken.last, startsWith('Medication reminder: Blood pressure'));

    // The + at the top offers a routine task or an appointment; an
    // appointment has no quick choices and goes on the calendar.
    await tester.tap(find.byTooltip('Add reminder'));
    await tester.pumpAndSettle();
    expect(find.text('What would you like to add?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Appointments'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New appointment'), findsOneWidget);
    expect(find.text('What is it?'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'See Dr Lim');
    await tapInForm(tester, 'Save');
    expect(find.text('New appointment'), findsNothing, reason: 'saved');
    // Under the calendar, as today is the chosen day.
    await tester.scrollUntilVisible(
      find.widgetWithText(ReminderCard, 'See Dr Lim'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ReminderListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.widgetWithText(ReminderCard, 'See Dr Lim'), findsOneWidget);

    // Back to the home page: the reminder bar shows it next.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Next reminder ·'), findsOneWidget);
    await signOut(tester);
  });

  testWidgets(
    'voice failure shows the unavailable notice, which can be closed',
    (tester) async {
      await pumpApp(tester);
      await registerElderlyWithContact(tester);

      tts.failNext = true;
      dependencies.voiceAssistanceViewModel.speak('Hello');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      const notice = 'Voice is not available';
      expect(find.text(notice), findsOneWidget);
      // TalkBack reads the full explanation.
      expect(
        find.bySemanticsLabel(
          'Voice Assistance is currently unavailable. '
          'The information remains available on screen.',
        ),
        findsOneWidget,
      );

      // The notice's own X (the check-in card has one too).
      await tester.tap(
        find.descendant(
          of: find
              .ancestor(
                of: find.text('Voice is not available'),
                matching: find.byType(Material),
              )
              .first,
          matching: find.byIcon(Icons.close_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(notice), findsNothing);
      await signOut(tester);
    },
  );

  testWidgets('Safe Zone: set up at home, then walking away is detected', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerUntilSafeZoneStep(tester);

    await tester.tap(find.text('Set up Safe Zone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Set to your location'), findsOneWidget);
    await tapInForm(tester, 'Save');
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Home now shows the Safe Zone tile with its live status.
    expect(find.byType(ElderlyHomeView), findsOneWidget);
    expect(gps.isMonitoring, isTrue);
    gps.emit(readingNear(metresNorth: 30));
    await tester.pumpAndSettle();
    Finder onHome(String text) => find.descendant(
      of: find.byType(ElderlyHomeView),
      matching: find.text(text),
    );
    expect(onHome('You are inside Home'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      gps.emit(
        readingNear(metresNorth: 800, at: DateTime(2030, 1, 1, 9, 1, i * 15)),
      );
      await tester.pumpAndSettle();
    }
    expect(onHome('You are outside Home'), findsOneWidget);
    expect(
      tts.spoken.last,
      'Warning. You have moved outside your configured Safe Zone.',
    );
    expect(notifications.safetyAlerts, hasLength(1));
    await signOut(tester);
  });

  testWidgets('SOS: holding the button for two seconds starts the emergency', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    // A short press does nothing (FR1.2).
    await tester.tap(find.text('SOS'));
    await tester.pumpAndSettle();
    expect(find.text('Emergency'), findsNothing);

    final hold = await tester.startGesture(tester.getCenter(find.text('SOS')));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await hold.up();
    await tester.pumpAndSettle();

    expect(find.text('Emergency response activated.'), findsOneWidget);
    expect(find.textContaining('Emergency recorded at'), findsOneWidget);
    expect(
      find.text('Your location was saved with the emergency.'),
      findsOneWidget,
    );
    expect(find.text('Call Mei Ling'), findsOneWidget);
    expect(find.text('Stop alarm'), findsNothing);
    expect(tts.spoken.last, contains('Tap Call to phone Mei Ling.'));

    await tapInForm(tester, 'I am safe now');
    expect(find.byType(ElderlyHomeView), findsOneWidget);
    await signOut(tester);
  });

  testWidgets('possible fall: countdown, I am OK, then no answer', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);
    expect(sensors.isListening, isFalse, reason: 'off until turned on');

    await tapInForm(tester, 'Fall detection');
    await tester.tap(find.text('Detect possible falls'));
    await tester.pumpAndSettle();
    expect(sensors.isListening, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();

    sensors.simulateFall(DateTime(2030, 1, 1, 9));
    await tester.pumpAndSettle();
    expect(find.text('Possible fall detected'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.text('I am OK'));
    await tester.pumpAndSettle();
    expect(find.byType(ElderlyHomeView), findsOneWidget);
    expect(find.text('Emergency response cancelled.'), findsOneWidget);

    // This time nobody answers.
    sensors.simulateFall(DateTime(2030, 1, 1, 10));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(
      find.text('Possible fall detected. Emergency response activated.'),
      findsOneWidget,
    );
    expect(notifications.isAlarmShowing, isTrue);
    await tapInForm(tester, 'Stop alarm');
    expect(notifications.isAlarmShowing, isFalse);
    await tapInForm(tester, 'I am safe now');
    expect(find.byType(ElderlyHomeView), findsOneWidget);
    await signOut(tester);
  });

  testWidgets('AI Assistant: tasks ask first, then call, remind and SOS', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    // One assistant button on the home screen, its own accessible button.
    expect(find.text('Tap to speak'), findsNothing);
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('AI Assistant')),
      isSemantics(label: 'AI Assistant', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await tester.tap(find.byKey(ElderlyHomeView.assistantButtonKey));
    await tester.pumpAndSettle();

    Future<void> say(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
    }

    // A task waits for Yes; Cancel does nothing.
    await say('Call my daughter');
    expect(onPage(find.text('Call Mei Ling?')), findsOneWidget);
    expect(inApp.called, isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Okay, I did not do it.'), findsOneWidget);
    expect(inApp.called, isEmpty);

    await say('Call my daughter');
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(onPage(find.text('Calling Mei Ling.')), findsOneWidget);
    expect(inApp.called, ['+60123456789']);
    expect(dialler.dialled, isEmpty, reason: 'never the phone');

    // CREATE_REMINDER opens the reminder form prefilled, unsaved.
    await say('Remind me to take my medicine at 8 pm');
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('Take my medicine'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // TRIGGER_EMERGENCY: the chat's Yes is the confirmation.
    await say('Help me');
    expect(
      onPage(find.textContaining('Start an emergency SOS?')),
      findsOneWidget,
    );
    expect(dependencies.emergencyViewModel.event, isNull);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(
      dependencies.emergencyViewModel.event!.triggerSource,
      'voice_command',
    );

    await tapInForm(tester, 'I am safe now');
    await signOut(tester);
  });

  testWidgets('switching to Bahasa Melayu translates the UI', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Bahasa Melayu'));
    await tester.pump();
    await tester.tap(find.text('Teruskan'));
    await tester.pumpAndSettle();

    expect(find.text('Log masuk'), findsWidgets);
    expect(find.text('Pengguna baharu? Daftar akaun'), findsOneWidget);
    expect(tts.language, 'ms-MY');
  });
}
