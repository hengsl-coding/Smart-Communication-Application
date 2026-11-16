import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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

  testWidgets('sits in the status bar, wrapped around the front camera', (
    tester,
  ) async {
    await start(tester);
    // A 40 dp status bar (padding in physical pixels) with a 30 dp
    // punch-hole camera at the top centre (display features in dp).
    tester.view.padding = const FakeViewPadding(top: 105);
    const cameraCentre = Offset(1080 / 2.625 / 2, 20);
    final camera = Rect.fromCenter(center: cameraCentre, width: 30, height: 30);
    tester.view.displayFeatures = [
      DisplayFeature(
        bounds: camera,
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      ),
    ];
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

    final title = tester.getRect(inIsland(find.text('Blood pressure pill')));
    final time = tester.getRect(inIsland(find.textContaining('min')));
    // The name left of the camera, the time right of it, both in the
    // status bar at the camera's height.
    expect(title.right, lessThan(cameraCentre.dx - 15));
    expect(time.left, greaterThan(cameraCentre.dx + 15));
    expect(title.center.dy, closeTo(cameraCentre.dy, 2));
    expect(time.center.dy, closeTo(cameraCentre.dy, 2));

    // Reported the vivo way, as a strip the height of the status bar: the
    // pill stays in the middle of the status bar, around the hole.
    tester.view.displayFeatures = [
      DisplayFeature(
        bounds: Rect.fromLTWH(cameraCentre.dx - 12, 0, 24, 40),
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      ),
    ];
    await tester.pumpAndSettle();
    final title2 = tester.getRect(inIsland(find.text('Blood pressure pill')));
    final time2 = tester.getRect(inIsland(find.textContaining('min')));
    expect(title2.right, lessThan(cameraCentre.dx - 12));
    expect(time2.left, greaterThan(cameraCentre.dx + 12));
    expect(title2.center.dy, closeTo(20, 2));
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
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
