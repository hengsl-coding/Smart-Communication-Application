import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Firebase Auth Service/firebase_auth_service.dart';
import 'package:smart_communication_app/Data_layer/service/Local Auth Service/local_auth.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// Forgot / change password and the show-password button, adapted from the
/// MysteryMalaysia sign-in module.
void main() {
  Future<UserRepository> registeredLocal() async {
    final repository = UserRepository(
      LocalAuthService(await createTestDatabase()),
    );
    await repository.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    return repository;
  }

  Matcher throwsAuth(AuthError error) =>
      throwsA(isA<AuthException>().having((e) => e.error, 'error', error));

  test('on the device: the current password is checked first', () async {
    final repository = await registeredLocal();
    expect(
      repository.changePassword(
        currentPassword: 'wrong1',
        newPassword: 'new123',
      ),
      throwsAuth(AuthError.invalidCredentials),
    );
    await repository.changePassword(
      currentPassword: 'secret1',
      newPassword: 'new123',
    );
    await repository.signOut();
    expect(
      repository.signIn(email: 'ahkow@example.com', password: 'secret1'),
      throwsAuth(AuthError.invalidCredentials),
    );
    expect(
      (await repository.signIn(
        email: 'ahkow@example.com',
        password: 'new123',
      )).name,
      'Ah Kow',
    );
  });

  test('on the device: a reset e-mail is not available', () async {
    final repository = await registeredLocal();
    expect(
      repository.sendPasswordReset('ahkow@example.com'),
      throwsAuth(AuthError.notAvailable),
    );
  });

  group('with Firebase', () {
    late MockFirebaseAuth auth;
    late UserRepository repository;

    setUp(() async {
      auth = MockFirebaseAuth();
      final firebase = FirebaseExternal(
        auth: auth,
        firestore: FakeFirebaseFirestore(),
      );
      repository = UserRepository(
        FirebaseAuthService(
          firebase,
          CloudDatabaseService(firebase),
          await createTestDatabase(),
        ),
      );
      await repository.register(
        name: 'Ah Kow',
        age: 75,
        role: UserRole.elderly,
        email: 'ahkow@example.com',
        password: 'secret1',
      );
    });

    test('the reset link is requested from Firebase', () async {
      await repository.sendPasswordReset(' AhKow@Example.com ');
    });

    test('a wrong current password is reported', () async {
      whenCalling(Invocation.method(#reauthenticateWithCredential, null))
          .on(auth.currentUser!)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      expect(
        repository.changePassword(
          currentPassword: 'wrong1',
          newPassword: 'new123',
        ),
        throwsAuth(AuthError.invalidCredentials),
      );
    });

    test('the password is changed after re-authentication', () async {
      await repository.changePassword(
        currentPassword: 'secret1',
        newPassword: 'new123',
      );
    });
  });

  testWidgets('sign-in: show password and forgot password', (tester) async {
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
    );
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();

    final password = find.byType(EditableText).at(1);
    await tester.enterText(password, 'secret1');
    expect(tester.widget<EditableText>(password).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<EditableText>(password).obscureText, isFalse);

    await tester.enterText(
      find.byType(EditableText).first,
      'ahkow@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password'), findsOneWidget);
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    // On-device mode has no e-mail service, and says so.
    expect(
      find.text(
        'This needs cloud sign-in, which is not set up in this version of the app.',
      ),
      findsOneWidget,
    );
  });
}
