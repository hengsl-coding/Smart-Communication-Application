import 'package:smart_communication_app/features/contacts/data/trusted_contact.dart';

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
