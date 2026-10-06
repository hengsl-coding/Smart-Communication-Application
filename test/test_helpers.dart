import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/trusted_contact.dart';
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
