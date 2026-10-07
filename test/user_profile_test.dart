import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/user_profile.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Repository/profile.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/Data_layer/service/Permission Service/permission.dart';
import 'package:smart_communication_app/External_services/Local Storage/ls.dart';
import 'package:smart_communication_app/External_services/Permissions/permissions.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/view/Settings View/settings_view.dart';
import 'package:smart_communication_app/app_dependencies.dart';
import 'package:smart_communication_app/main.dart';

import 'fakes.dart';

/// User Profile Management (Heng Siang Lun, UC-05, FR5.1 – FR5.6).
void main() {
  late AppDependencies app;
  late FakeTextToSpeechExternal tts;

  Future<void> start() async {
    SharedPreferences.setMockInitialValues({'preferred_language': 'en'});
    tts = FakeTextToSpeechExternal(autoComplete: true);
    app = await AppDependencies.initialise(
      connectFirebase: false,
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: tts,
      locationExternal: FakeLocationExternal(),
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
  }

  test('profiles saved before these fields existed still load', () {
    final old = UserProfile.fromMap({
      'userId': 'u1',
      'speechRate': 'slow',
      'automaticReadingEnabled': false,
    });
    expect(old.speechRate, SpeechRate.slow);
    expect(old.automaticReadingEnabled, isFalse);
    expect(old.textSize, TextSizePreference.standard);
    expect(old.scamWarningsAloud, isTrue);
    expect(old.commonCommands, isEmpty);
    final roundTrip = UserProfile.fromMap(
      old.copyWith(preferredName: 'Uncle Kow', highContrast: true).toMap(),
    );
    expect(roundTrip.preferredName, 'Uncle Kow');
    expect(roundTrip.highContrast, isTrue);
  });

  test('profile changes are saved and reach Voice Assistance live', () async {
    await start();
    await settle();
    final profile = app.userProfileViewModel;
    await profile.setPreferredName('  Uncle Kow ');
    await profile.setTextSize(TextSizePreference.extraLarge);
    await profile.setScamSuggestCaregiver(false);
    await settle();
    expect(profile.preferredName, 'Uncle Kow');
    expect(profile.textScale, 1.3);
    expect(profile.profile!.scamSuggestCaregiver, isFalse);

    // The voice settings on the same profile follow without reloading.
    await app.voiceAssistanceViewModel.setSpeechRate(SpeechRate.fast);
    await settle();
    expect(profile.profile!.speechRate, SpeechRate.fast);
    expect(profile.preferredName, 'Uncle Kow', reason: 'not overwritten');

    await profile.setPreferredName('');
    expect(profile.preferredName, isNull);
    await app.authViewModel.logout();
    await settle();
    expect(profile.profile, isNull);
  });

  test('favourite commands: no duplicates, at most six', () async {
    await start();
    await settle();
    final profile = app.userProfileViewModel;
    expect(await profile.addCommonCommand('Call my daughter'), isTrue);
    expect(await profile.addCommonCommand('call my daughter'), isFalse);
    for (var i = 1; i <= 5; i++) {
      expect(await profile.addCommonCommand('Command $i'), isTrue);
    }
    expect(await profile.addCommonCommand('One too many'), isFalse);
    await profile.removeCommonCommand('Command 3');
    expect(profile.commonCommands, hasLength(5));
    await app.authViewModel.logout();
  });

  test('name and age can be updated (FR5.3)', () async {
    await start();
    await settle();
    expect(
      await app.authViewModel.updateDetails(name: 'Tan Ah Kow', age: 76),
      isTrue,
    );
    expect(app.authViewModel.currentUser!.name, 'Tan Ah Kow');
    await app.authViewModel.logout();
    await app.authViewModel.login(
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    expect(app.authViewModel.currentUser!.age, 76, reason: 'persisted');
    await app.authViewModel.logout();
  });

  testWidgets('the chosen text size applies to the whole app', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await start();
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
    double scaleOf(Finder text) =>
        MediaQuery.textScalerOf(tester.element(text)).scale(1);

    final greeting = find.text('Safety setup');
    expect(scaleOf(greeting), 1.0);
    await app.userProfileViewModel.setTextSize(TextSizePreference.large);
    await tester.pumpAndSettle();
    expect(scaleOf(greeting), closeTo(1.15, 0.001));
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  testWidgets('saving the profile confirms it (FR05_5)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await start();
    await tester.pumpWidget(SmartCommunicationApp(dependencies: app));
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsView()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'What should the chatbot call you?'),
      'Uncle Kow',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your profile has been updated successfully.'),
      findsOneWidget,
    );
    expect(app.userProfileViewModel.preferredName, 'Uncle Kow');
    await app.authViewModel.logout();
    await tester.pumpAndSettle();
  });

  test('permission status is shown and can be requested (FR05_8)', () async {
    SharedPreferences.setMockInitialValues({});
    final permissions = _FakePermissions()
      ..granted = {AppPermission.notifications};
    final profile = UserProfileViewModel(
      ProfileRepository(
        LocalDatabaseService(
          LocalStorageExternal(await SharedPreferences.getInstance()),
        ),
      ),
      PermissionService(permissions),
    );
    await profile.refreshPermissions();
    expect(profile.isGranted(AppPermission.notifications), isTrue);
    expect(profile.isGranted(AppPermission.microphone), isFalse);

    // Granted when asked.
    permissions.grantOnRequest = true;
    await profile.requestPermission(AppPermission.microphone);
    expect(profile.isGranted(AppPermission.microphone), isTrue);
    expect(permissions.settingsOpened, isFalse);

    // Refused: the phone settings are opened instead.
    permissions.grantOnRequest = false;
    await profile.requestPermission(AppPermission.location);
    expect(profile.isGranted(AppPermission.location), isFalse);
    expect(permissions.settingsOpened, isTrue);
  });
}

class _FakePermissions extends PermissionsExternal {
  Set<AppPermission> granted = {};
  bool grantOnRequest = false;
  bool settingsOpened = false;

  @override
  Future<bool> isGranted(AppPermission permission) async =>
      granted.contains(permission);

  @override
  Future<bool> request(AppPermission permission) async {
    if (grantOnRequest) granted.add(permission);
    return grantOnRequest;
  }

  @override
  Future<bool> openSettings() async => settingsOpened = true;
}
