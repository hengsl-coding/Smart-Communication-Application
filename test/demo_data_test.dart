import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Health Repository/health_reading.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/app_dependencies.dart';

import 'fakes.dart';

void main() {
  test('demo data fills an elderly account once, without duplicates', () async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    final deps = AppDependencies(
      await SharedPreferences.getInstance(),
      localNotificationsExternal: FakeLocalNotificationsExternal(),
      textToSpeechExternal: FakeTextToSpeechExternal(autoComplete: true),
      locationExternal: FakeLocationExternal()..current = readingNear(),
      motionSensorsExternal: FakeMotionSensorsExternal(),
      phoneDiallerExternal: FakePhoneDiallerExternal(),
    );
    await deps.authViewModel.register(
      name: 'Heng Siang Lun',
      age: 72,
      role: UserRole.elderly,
      email: 'demo@example.com',
      password: 'secret1',
    );
    await settle();

    final added = await deps.fillDemoData();
    await settle();
    expect(added, isNotEmpty);
    expect(deps.reminderViewModel.reminders, hasLength(5));
    expect(deps.medicalCardViewModel.card.bloodType, 'O+');
    expect(deps.healthViewModel.latest(HealthType.bloodPressure), isNotNull);
    expect(deps.dailyHealthViewModel.sleep, isNotEmpty);
    expect(deps.safeZoneViewModel.zone?.name, 'Home');
    expect(deps.checkInViewModel.isEnabled, isTrue);

    // Again: nothing duplicated.
    final again = await deps.fillDemoData();
    await settle();
    expect(deps.reminderViewModel.reminders, hasLength(5));
    expect(again.where((l) => l.startsWith('Reminder')), isEmpty);
    expect(again.where((l) => l.startsWith('A week')), isEmpty);
    await deps.authViewModel.logout();
  });
}
