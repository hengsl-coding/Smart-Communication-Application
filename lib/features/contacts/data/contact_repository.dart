import 'trusted_contact.dart';

enum ContactError {
  /// Another active contact already uses the same normalised phone number (C7).
  duplicatePhone,

  /// The change would leave the elderly user without an emergency contact (C4).
  lastEmergencyContact,

  notFound,
}

class ContactException implements Exception {
  const ContactException(this.error);

  final ContactError error;

  @override
  String toString() => 'ContactException($error)';
}

/// Trusted-contact storage contract. Implementations must enforce the
/// integrity rules in Chapter 4, Table 4.2.6.1:
/// - two active contacts cannot share a normalised phone number;
/// - at most one active contact is primary, and a primary contact is always
///   an emergency contact;
/// - the last active emergency contact cannot be removed or downgraded.
abstract interface class ContactRepository {
  /// Emits the active contacts now and after every change.
  Stream<List<TrustedContact>> watchActiveContacts(String elderlyUserId);

  Future<List<TrustedContact>> getActiveContacts(String elderlyUserId);

  /// Creates or updates [contact]. If it is primary, any other primary
  /// contact is demoted.
  Future<TrustedContact> saveContact(TrustedContact contact);

  Future<void> setPrimary(String elderlyUserId, String contactId);

  /// Deactivates the contact; it no longer appears in the active list.
  Future<void> removeContact(String elderlyUserId, String contactId);
}
