import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import 'package:smart_communication_app/Data_layer/repository/Daily Health Repository/daily_health_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Health Repository/health_reading.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder.dart';
import 'package:smart_communication_app/Data_layer/repository/Wellbeing Repository/wellbeing.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Notification Service/notification.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Wellbeing ViewModel/wellbeing_sharing_viewmodel.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// What reaches caregivers: never another account's figures, and nothing
/// left behind once sharing is off.
void main() {
  late FakeFirebaseFirestore firestore;
  late WellbeingSharingViewModel sharing;
  var on = true;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    on = true;
    final db = await createTestDatabase();
    final notifications = NotificationService(FakeLocalNotificationsExternal());
    await notifications.initialise();
    sharing = WellbeingSharingViewModel(
      repository: WellbeingRepository(
        CloudDatabaseService(
          FirebaseExternal(auth: MockFirebaseAuth(), firestore: firestore),
        ),
      ),
      chatbot: ChatbotRepository(db),
      reminders: ReminderRepository(db, notifications),
      isSharing: () => on,
      delay: Duration.zero,
    );
  });

  tearDown(() => sharing.dispose());

  Future<bool> stored(String userId) async =>
      (await firestore.doc('wellbeing_summaries/$userId').get()).exists;

  test(
    'switching accounts leaves none of the first account\'s figures',
    () async {
      sharing.attachUser('user-a');
      sharing
        ..updateScreenTime([
          ScreenTimeEntry(
            day: DateTime(2030, 1, 7),
            onMinutes: 300,
            offMinutes: 60,
          ),
        ])
        ..updateActivity([
          DailyActivity(day: DateTime(2030, 1, 7), steps: 4000),
        ])
        ..updateHealth([
          HealthReading(
            readingId: 'r',
            userId: 'user-a',
            type: HealthType.heartRate,
            value: 72,
            measuredAt: DateTime(2030, 1, 7),
          ),
        ])
        ..updateCheckIn(
          lastCheckInAt: DateTime(2030, 1, 7, 9),
          checkInHour: 10,
        );
      expect(sharing.currentSummary()!.screenTime, isNotEmpty);

      sharing.attachUser(null);
      sharing.attachUser('user-b');
      final b = sharing.currentSummary()!;
      expect(b.elderlyUserId, 'user-b');
      expect(b.screenTime, isEmpty);
      expect(b.activity, isEmpty);
      expect(b.healthReadings, isEmpty);
      expect(b.lastCheckInAt, isNull);
      expect(b.watch, isNull);
    },
  );

  test('sharing off right after opening the app removes yesterday\'s '
      'summary', () async {
    await firestore.doc('wellbeing_summaries/elder-1').set({
      'elderlyUserId': 'elder-1',
    });
    on = false;
    sharing.attachUser('elder-1');
    sharing.sharingChanged();
    await settle();
    expect(await stored('elder-1'), isFalse);
  });

  test('sharing off while a summary is being published: it is removed '
      'after the publish, not put back', () async {
    sharing.attachUser('elder-1');
    // The first publish (opening the app) is on its way.
    await Future<void>.delayed(Duration.zero);
    on = false;
    sharing.sharingChanged();
    await settle();
    await settle();
    expect(await stored('elder-1'), isFalse);
  });
}
