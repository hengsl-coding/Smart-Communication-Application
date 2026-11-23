import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/UI_layer/view/Privacy View/privacy_views.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// PDPA: consent to the privacy notice, and deleting the account and data.
void main() {
  test('on this phone too: one phone number, one account', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
    );
    final auth = app.authViewModel;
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
    await auth.logout();
    expect(
      await auth.register(
        name: 'Ah Lian',
        age: 72,
        role: UserRole.elderly,
        email: 'ahlian@example.com',
        password: 'secret1',
        phoneNumber: '+60127778888',
      ),
      isFalse,
    );
    expect(auth.error, AuthError.phoneInUse);
  });

  Future<AppDependencies> start() async {
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    return AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      foregroundServiceExternal: FakeForegroundServiceExternal(),
    );
  }

  Future<void> register(AppDependencies app) => app.authViewModel.register(
    name: 'Ah Kow',
    age: 75,
    role: UserRole.elderly,
    email: 'ahkow@example.com',
    password: 'secret1',
  );

  testWidgets('an account without consent sees the notice once; '
      'registering records consent', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final app = await tester.runAsync(start) as AppDependencies;
    await tester.runAsync(() => register(app));
    final userId = app.authViewModel.currentUser!.userId;
    // Registered: agreed with the tick box.
    expect(app.privacyViewModel.needsConsent(userId), isFalse);

    // An account from before the notice existed.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('privacy_consent_$userId');
    expect(app.privacyViewModel.needsConsent(userId), isTrue);
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyConsentView), findsOneWidget);
    expect(find.text('What is kept'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('I agree'), 300);
    await tester.ensureVisible(find.text('I agree'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I agree'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyConsentView), findsNothing);
    expect(app.privacyViewModel.consentAt(userId), isNotNull);
    await tester.runAsync(app.authViewModel.logout);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('deleting the account: a wrong password deletes nothing; the right '
      'one removes the account and the phone data', () async {
    final app = await start();
    await register(app);
    final userId = app.authViewModel.currentUser!.userId;
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().length, greaterThan(2));

    expect(await app.authViewModel.deleteAccount('wrong1'), isFalse);
    expect(app.authViewModel.error, AuthError.invalidCredentials);
    expect(app.authViewModel.currentUser, isNotNull);

    expect(await app.authViewModel.deleteAccount('secret1'), isTrue);
    expect(app.authViewModel.currentUser, isNull);
    // Only the language choice is left on the phone.
    await prefs.reload();
    expect(prefs.getKeys(), {'preferred_language'});
    expect(prefs.getString('privacy_consent_$userId'), isNull);
    // The account is gone.
    expect(
      await app.authViewModel.login(
        email: 'ahkow@example.com',
        password: 'secret1',
      ),
      isFalse,
    );
  });
}
