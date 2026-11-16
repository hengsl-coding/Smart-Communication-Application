import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/view/Authentication Login View/login_view.dart';
import 'package:smart_communication_app/UI_layer/view/Authentication Login View/verify_email_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Registration with Firebase emails a verification link; the app waits on
/// "Verify your email" until it is tapped.
void main() {
  testWidgets('a new account must verify its email before using the app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    final app = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      firebaseExternal: FirebaseExternal(
        // Firebase keeps new accounts unverified until the link is tapped.
        auth: MockFirebaseAuth(verifyEmailAutomatically: false),
        firestore: FakeFirebaseFirestore(),
      ),
    );
    final auth = app.authViewModel;
    await tester.runAsync(() async {
      await auth.restoreSession();
      expect(
        await auth.register(
          name: 'Ah Kow',
          age: 75,
          role: UserRole.elderly,
          email: 'ahkow@example.com',
          password: 'secret1',
          phoneNumber: '012-777 8888',
        ),
        isTrue,
      );
    });
    expect(auth.needsEmailVerification, isTrue);
    // The first email went out on registering, so "Resend" waits.
    expect(auth.resendSecondsLeft, greaterThan(0));
    expect(await auth.resendVerificationEmail(), isFalse);

    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pump();
    expect(find.byType(VerifyEmailView), findsOneWidget);
    expect(find.textContaining('ahkow@example.com'), findsOneWidget);
    expect(find.textContaining('Resend email ('), findsOneWidget);

    // Not tapped yet: the app says so and stays here.
    await tester.tap(find.text("I've verified"));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(
      find.text('Not verified yet. Please tap the link in the email first.'),
      findsOneWidget,
    );
    expect(find.byType(VerifyEmailView), findsOneWidget);

    // Another account: back to sign-in.
    await tester.tap(find.text('Use a different account'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.byType(LoginView), findsOneWidget);
    expect(auth.needsEmailVerification, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
