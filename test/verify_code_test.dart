import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/view/Authentication Login View/login_view.dart';
import 'package:smart_communication_app/UI_layer/view/Authentication Login View/verify_code_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// Emailed 6-digit codes: on registering, on the first sign-in on a phone,
/// and for Forgot password (functions/otp.js on the server).
void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late FakeOtpServer server;

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  /// A phone: its own storage (so its own installation id), the shared
  /// Firebase project.
  Future<AppDependencies> phone() async {
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    return AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
      wellbeingPublishDelay: Duration.zero,
      firebaseExternal: FirebaseExternal(
        auth: auth,
        firestore: firestore,
        callFunction: server.call,
      ),
    );
  }

  void useServer({required bool verifyEmailAutomatically}) {
    auth = MockFirebaseAuth(verifyEmailAutomatically: verifyEmailAutomatically);
    server = FakeOtpServer(
      firestore: firestore,
      uid: () => auth.currentUser?.uid,
    );
  }

  Future<bool> register(AppDependencies app) => app.authViewModel.register(
    name: 'Ah Kow',
    age: 75,
    role: UserRole.elderly,
    email: 'ahkow@example.com',
    password: 'secret1',
    phoneNumber: '012-777 8888',
  );

  testWidgets('a new account types the emailed code before using the app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    useServer(verifyEmailAutomatically: false);
    final app = await phone();
    final vm = app.authViewModel;
    await tester.runAsync(() async {
      await vm.restoreSession();
      expect(await register(app), isTrue);
    });
    expect(vm.pendingCode, CodePurpose.register);
    expect(server.sent, [('register', '')]);
    // The first code went out on registering, so "Send a new code" waits.
    expect(vm.resendSecondsLeft, greaterThan(0));
    expect(await vm.resendCode(), isFalse);

    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pump();
    expect(find.byType(VerifyCodeView), findsOneWidget);
    expect(find.text('Confirm your email'), findsOneWidget);
    expect(find.textContaining('ahkow@example.com'), findsOneWidget);

    // Too short: the field says so, nothing is sent.
    await tester.enterText(find.byType(TextFormField), '123');
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Please type the 6 digits from the email.'), findsOneWidget);

    // A wrong code: the screen stays and says so.
    await tester.enterText(find.byType(TextFormField), '000000');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.textContaining('That code is wrong'), findsOneWidget);
    expect(find.byType(VerifyCodeView), findsOneWidget);

    // The right code (the sixth digit confirms by itself) opens the app.
    await tester.enterText(find.byType(TextFormField), FakeOtpServer.code);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(vm.pendingCode, isNull);
    expect(find.byType(VerifyCodeView), findsNothing);
    // This phone is trusted from now on.
    final trusted = await firestore
        .doc('trusted_devices/${auth.currentUser!.uid}')
        .get();
    expect(trusted.data()!['deviceIds'], hasLength(1));
    // Sign out, letting the session's timers stop.
    await tester.runAsync(vm.logout);
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('"Use a different account" leaves the code screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    useServer(verifyEmailAutomatically: false);
    final app = await phone();
    await tester.runAsync(() async {
      await app.authViewModel.restoreSession();
      await register(app);
    });
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pump();
    await tester.tap(find.text('Use a different account'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.byType(LoginView), findsOneWidget);
    expect(app.authViewModel.pendingCode, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('the first sign-in on a phone asks for a code, later ones do not', () async {
    useServer(verifyEmailAutomatically: true);
    final first = await phone();
    await first.authViewModel.restoreSession();
    expect(await register(first), isTrue);
    await first.authViewModel.logout();

    Future<CodePurpose?> signIn(AppDependencies app) async {
      expect(
        await app.authViewModel.login(
          email: 'ahkow@example.com',
          password: 'secret1',
        ),
        isTrue,
      );
      return app.authViewModel.pendingCode;
    }

    expect(await signIn(first), CodePurpose.device);
    expect(server.sent.last, ('device', ''));
    expect(await first.authViewModel.confirmCode('999999'), isFalse);
    expect(first.authViewModel.error, AuthError.wrongCode);
    expect(await first.authViewModel.confirmCode(FakeOtpServer.code), isTrue);
    await first.authViewModel.logout();
    // Trusted now.
    expect(await signIn(first), isNull);
    await first.authViewModel.logout();

    // Another phone (its own installation) asks again.
    final second = await phone();
    await second.authViewModel.restoreSession();
    expect(await signIn(second), CodePurpose.device);
  });

  test('Forgot password: a code by email, then the new password', () async {
    useServer(verifyEmailAutomatically: true);
    final app = await phone();
    final vm = app.authViewModel;
    await vm.restoreSession();
    expect(await vm.sendResetCode(' AhKow@Example.com '), isTrue);
    expect(server.sent, [('reset', 'ahkow@example.com')]);
    expect(
      await vm.resetPassword(
        email: 'ahkow@example.com',
        code: '111111',
        newPassword: 'new123',
      ),
      isFalse,
    );
    expect(vm.error, AuthError.wrongCode);
    expect(
      await vm.resetPassword(
        email: 'ahkow@example.com',
        code: FakeOtpServer.code,
        newPassword: 'new123',
      ),
      isTrue,
    );
    expect(server.newPasswords, {'ahkow@example.com': 'new123'});
    expect(vm.currentUser, isNull);
  });
}
