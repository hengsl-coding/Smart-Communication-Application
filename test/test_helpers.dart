import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/trusted_contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Reminder Repository/reminder_model.dart';
import 'package:smart_communication_app/Data_layer/service/Local Database Service/local_database.dart';
import 'package:smart_communication_app/External_services/Local Storage/ls.dart';

/// A fresh, empty on-device database backed by mock SharedPreferences.
Future<LocalDatabaseService> createTestDatabase() async {
  SharedPreferences.setMockInitialValues({});
  return LocalDatabaseService(
    LocalStorageExternal(await SharedPreferences.getInstance()),
  );
}

TrustedContact buildContact({
  required String id,
  String elderlyUserId = 'elder-1',
  String name = 'Contact',
  String relationship = 'Friend',
  String phone = '+60123456789',
  bool isEmergency = true,
  bool isPrimary = false,
}) {
  final now = DateTime(2026, 10, 6);
  return TrustedContact(
    contactId: id,
    elderlyUserId: elderlyUserId,
    name: name,
    relationshipLabel: relationship,
    phoneNumber: phone,
    isEmergencyContact: isEmergency,
    isPrimary: isPrimary,
    createdAt: now,
    updatedAt: now,
  );
}

Reminder buildReminder({
  String id = 'r1',
  String elderlyUserId = 'elder-1',
  String title = 'Blood pressure pill',
  ReminderCategory category = ReminderCategory.medication,
  required DateTime start,
  ReminderRecurrence recurrence = ReminderRecurrence.once,
  int snoozeMinutes = 10,
  int notificationId = 1,
  bool isActive = true,
  String? details,
}) {
  final created = DateTime(2026, 10, 6);
  return Reminder(
    reminderId: id,
    elderlyUserId: elderlyUserId,
    title: title,
    category: category,
    details: details,
    startDateTime: start,
    recurrence: recurrence,
    snoozeMinutes: snoozeMinutes,
    notificationId: notificationId,
    readAloud: true,
    isActive: isActive,
    createdAt: created,
    updatedAt: created,
  );
}
