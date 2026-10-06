import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

void main() {
  late AppDependencies dependencies;
  late FakeLocalNotificationsExternal notifications;
  late FakeTextToSpeechExternal tts;

  Future<void> pumpApp(WidgetTester tester) async {
    // A typical phone screen (411 x 914 logical pixels).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    notifications = FakeLocalNotificationsExternal();
    tts = FakeTextToSpeechExternal(autoComplete: true);
    dependencies = await AppDependencies.initialise(
      localNotificationsExternal: notifications,
      textToSpeechExternal: tts,
    );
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
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> registerElderlyWithContact(WidgetTester tester) async {
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ah Kow');
    await tester.enterText(fields.at(1), '75');
    await tester.enterText(fields.at(2), 'ahkow@example.com');
    await tester.enterText(fields.at(3), 'secret1');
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
  }

  testWidgets('new elderly user: language → register → safety setup → home', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    expect(find.text('Hello, Ah Kow'), findsOneWidget);
    expect(find.text('Call Mei Ling'), findsOneWidget);
    await signOut(tester);
  });

  testWidgets('creating a daily medication reminder schedules it', (
    tester,
  ) async {
    await pumpApp(tester);
    await registerElderlyWithContact(tester);

    await tester.ensureVisible(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add reminder'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Blood pressure pill',
    );
    await tapInForm(tester, 'Save');

    expect(find.text('Blood pressure pill'), findsOneWidget);
    expect(find.text('Medication'), findsOneWidget);
    final scheduled = notifications.scheduled.values.single;
    expect(scheduled.title, 'Blood pressure pill');
    expect(scheduled.actionLabels, ['Taken', 'Snooze 10 min']);

    await tester.tap(find.text('Read aloud'));
    await tester.pumpAndSettle();
    expect(tts.spoken.last, startsWith('Medication reminder: Blood pressure'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Next reminder'), findsOneWidget);
    await signOut(tester);
  });

  testWidgets(
    'voice failure shows the unavailable notice, which can be closed',
    (tester) async {
      await pumpApp(tester);
      await registerElderlyWithContact(tester);

      tts.failNext = true;
      dependencies.voiceAssistanceViewModel.speak('Hello');
      await tester.pumpAndSettle();
      const notice =
          'Voice Assistance is currently unavailable. '
          'The information remains available on screen.';
      expect(find.text(notice), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text(notice), findsNothing);
      await signOut(tester);
    },
  );

  testWidgets('switching to Bahasa Melayu translates the UI', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Bahasa Melayu'));
    await tester.pumpAndSettle();

    expect(find.text('Log masuk'), findsWidgets);
    expect(find.text('Pengguna baharu? Daftar akaun'), findsOneWidget);
    expect(tts.language, 'ms-MY');
  });
}
