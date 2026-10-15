import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/live_island.dart';
import 'package:smart_communication_app/UI_layer/view/Voice Assistance View/speaking_banner.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// The Android "Dynamic Island" style live status at the top of the screen.
void main() {
  late AppDependencies app;
  late FakeTextToSpeechExternal tts;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    tts = FakeTextToSpeechExternal();
    app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: tts,
      locationExternal: FakeLocationExternal()..current = readingNear(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
    );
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
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
  }

  Finder inIsland(Finder finder) =>
      find.descendant(of: find.byType(LiveIsland), matching: finder);

  testWidgets('hidden when nothing is happening', (tester) async {
    await start(tester);
    expect(inIsland(find.byType(Text)), findsNothing);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  testWidgets('shows speech, expands, and Stop stops it', (tester) async {
    await start(tester);
    app.voiceAssistanceViewModel.speak('Medication reminder: Blood pressure');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    expect(inIsland(find.text('Speaking…')), findsOneWidget);

    // Tap to open the island: the spoken text and a Stop button.
    await tester.tap(inIsland(find.text('Speaking…')));
    await tester.pumpAndSettle();
    expect(
      inIsland(find.text('Medication reminder: Blood pressure')),
      findsOneWidget,
    );
    await tester.tap(inIsland(find.text('Stop')));
    await tester.pumpAndSettle();
    expect(app.voiceAssistanceViewModel.isSpeaking, isFalse);
    expect(inIsland(find.text('Speaking…')), findsNothing);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  testWidgets('a reminder soon counts down without overflowing the pill', (
    tester,
  ) async {
    await start(tester);
    final soon = DateTime.now().add(const Duration(minutes: 10));
    final form =
        app.createReminderFormViewModel(
            elderlyUserId: app.authViewModel.currentUser!.userId,
          )
          ..title = 'Blood pressure pill'
          ..setDate(soon)
          ..setTime(soon.hour, soon.minute);
    await tester.runAsync(form.save);
    await tester.pumpAndSettle();
    expect(inIsland(find.text('Blood pressure pill')), findsOneWidget);
    expect(inIsland(find.textContaining('min')), findsOneWidget);
    // A long title plus "In 10 min" once overflowed the collapsed pill
    // (the test fails on any layout overflow).
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
    expect(inIsland(find.byType(Text)), findsNothing);
  });

  testWidgets('the speaking panel closes with its X button', (tester) async {
    await start(tester);
    app.voiceAssistanceViewModel.speak('Appointment reminder: Call the clinic');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    final panel = find.byType(SpeakingBanner);
    expect(
      find.descendant(of: panel, matching: find.text('Speaking…')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: panel, matching: find.byIcon(Icons.close_rounded)),
    );
    await tester.pumpAndSettle();
    expect(app.voiceAssistanceViewModel.isSpeaking, isFalse);
    expect(find.text('Speaking…'), findsNothing);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  testWidgets('fall detection on shows the quiet "Protected" island', (
    tester,
  ) async {
    await start(tester);
    await app.emergencyViewModel.setFallDetectionEnabled(true);
    await tester.pumpAndSettle();
    expect(inIsland(find.text('Protected')), findsOneWidget);
    await tester.tap(inIsland(find.text('Protected')));
    await tester.pumpAndSettle();
    expect(inIsland(find.text('Keeping you safe')), findsOneWidget);
    expect(inIsland(find.text('Fall detection is on')), findsOneWidget);
    // It closes by itself after a few seconds.
    await tester.pump(LiveIsland.autoCollapse);
    await tester.pumpAndSettle();
    expect(inIsland(find.text('Keeping you safe')), findsNothing);
    await app.emergencyViewModel.setFallDetectionEnabled(false);
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });
}
