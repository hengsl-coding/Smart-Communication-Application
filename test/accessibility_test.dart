import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/view/Contact Management View/contact_list_view.dart';
import 'package:smart_communication_app/UI_layer/view/Emergency View/calibration_trials_view.dart';
import 'package:smart_communication_app/UI_layer/view/Emergency View/emergency_view.dart';
import 'package:smart_communication_app/UI_layer/view/Emergency View/fall_detection_view.dart';
import 'package:smart_communication_app/UI_layer/view/Safe Zone View/safe_zone_view.dart';
import 'package:smart_communication_app/UI_layer/view/Settings View/settings_view.dart';
import 'package:smart_communication_app/UI_layer/view/Settings View/profile_view.dart';
import 'package:smart_communication_app/UI_layer/view/Smart Reminder View/reminder_form_view.dart';
import 'package:smart_communication_app/UI_layer/view/Smart Reminder View/reminder_list_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/UI_layer/view/Chatbot View/chatbot_view.dart';
import 'package:smart_communication_app/UI_layer/view/Scam Check View/scam_check_view.dart';
import 'package:smart_communication_app/UI_layer/view/Messaging View/messages_view.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Accessibility and large-text checks for every main screen (Chapter 3
/// usability / accessibility NFRs): no clipped or overflowing layouts at up
/// to 200% text, touch targets of at least 48 dp, a label on every tappable
/// control (TalkBack), and readable text contrast.
void main() {
  late AppDependencies dependencies;
  late FakeMotionSensorsExternal sensors;

  Future<void> start(WidgetTester tester, double textScale) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    sensors = FakeMotionSensorsExternal();
    dependencies = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal()..current = readingNear(),
      motionSensorsExternal: sensors,
      foregroundServiceExternal: FakeForegroundServiceExternal(),
    );
  }

  Future<void> signInElderly(WidgetTester tester) async {
    await dependencies.authViewModel.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    final form =
        dependencies.createContactFormViewModel(
            elderlyUserId: dependencies.authViewModel.currentUser!.userId,
            isInitialSetup: true,
          )
          ..name = 'Mei Ling'
          ..phone = '0123456789'
          ..setRelationship('Daughter')
          ..setPrimary(true);
    await form.save();
    await dependencies.safeZoneViewModel.markSetupOffered();
    await tester.pumpWidget(SmartCommunicationApp(dependencies: dependencies));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await tester.pumpAndSettle();
  }

  /// Checks the screen currently on top.
  Future<void> expectAccessible(WidgetTester tester, String screen) async {
    final error = tester.takeException();
    if (error is FlutterError) debugPrint(error.toStringDeep());
    expect(error, isNull, reason: '$screen: layout error');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  Future<void> signOut(WidgetTester tester) async {
    await dependencies.authViewModel.logout();
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('elderly screens at ${(scale * 100).round()}% text', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await start(tester, scale);
      await signInElderly(tester);
      final uid = dependencies.authViewModel.currentUser!.userId;

      await expectAccessible(tester, 'home');
      for (final (name, screen) in [
        ('contacts', const ContactListView()),
        ('reminders', const ReminderListView()),
        ('safe zone', SafeZoneView(elderlyUserId: uid)),
        ('fall detection', const FallDetectionView()),
        ('AI assistant', const ChatbotView()),
        ('profile', const ProfileView()),
        ('settings', const SettingsView()),
        ('messages', const MessagesView()),
      ]) {
        await open(tester, screen);
        await expectAccessible(tester, name);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
      }

      // Scam check with a High-risk result, its reasons and the call.
      await open(tester, const ScamCheckView());
      await expectAccessible(tester, 'scam check');
      await dependencies.scamCheckViewModel.check(
        content:
            'URGENT: account frozen. Send your OTP and pay the fee at bit.ly/x',
        sender: '+60175556666',
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'scam result');
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      // Chat with every safeguard showing (call, support lines, SOS).
      await open(tester, const ChatbotView());
      await expectAccessible(tester, 'chat (empty)');
      await dependencies.chatbotViewModel.send('I want to die');
      await tester.pumpAndSettle();
      await dependencies.chatbotViewModel.send('I have chest pain');
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'chat (safeguards)');
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(openReminderForm(navigator.context, elderlyUserId: uid));
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'reminder form');
      navigator.pop();
      await tester.pumpAndSettle();

      unawaited(openCalibrationTrials(navigator.context));
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'calibration trials');
      navigator.pop();
      await tester.pumpAndSettle();

      // Possible-fall countdown, then the emergency status screen.
      await dependencies.emergencyViewModel.setFallDetectionEnabled(true);
      sensors.simulateFall(DateTime(2030, 1, 1, 9));
      await tester.pumpAndSettle();
      expect(find.byType(EmergencyView), findsOneWidget);
      await expectAccessible(tester, 'possible fall');
      await tester.tap(find.text('Send Help Now'));
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'emergency status');
      await dependencies.emergencyViewModel.resolve();
      await tester.pumpAndSettle();

      await signOut(tester);
      semantics.dispose();
    });

    testWidgets(
      'sign-in and caregiver screens at ${(scale * 100).round()}% text',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await start(tester, scale);
        await tester.pumpWidget(
          SmartCommunicationApp(dependencies: dependencies),
        );
        await tester.pumpAndSettle();
        await expectAccessible(tester, 'sign in');
        await tester.tap(find.text('New here? Create an account'));
        await tester.pumpAndSettle();
        await expectAccessible(tester, 'register');

        await dependencies.authViewModel.register(
          name: 'Mei Ling',
          age: 45,
          role: UserRole.caregiver,
          email: 'meiling@example.com',
          password: 'secret1',
        );
        await tester.pumpAndSettle();
        await expectAccessible(tester, 'caregiver home');
        await signOut(tester);
        semantics.dispose();
      },
    );
  }

  testWidgets('home cards are separate TalkBack items', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(tester, 1.0);
    await signInElderly(tester);

    // The Safe Zone card is read on its own, not merged with the heading
    // or the chat list below it.
    final node = tester.getSemantics(
      find.bySemanticsLabel('Set up your Safe Zone'),
    );
    expect(node.label, 'Set up your Safe Zone');
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    // SOS is its own button, not part of the greeting.
    final sos = tester.getSemantics(find.text('SOS'));
    expect(sos.label, startsWith('SOS'));
    expect(sos.label, isNot(contains('Ah Kow')));
    // TalkBack users start it with double-tap-and-hold (a long press).
    expect(sos.getSemanticsData().hasAction(SemanticsAction.longPress), isTrue);
    await signOut(tester);
    semantics.dispose();
  });
}
