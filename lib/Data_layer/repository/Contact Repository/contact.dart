import '../../service/Local Database Service/local_database.dart';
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

/// The elderly user's application-managed trusted contacts (UC-04).
///
/// Enforces the integrity rules in Chapter 4, Table 4.2.6.1:
/// - two active contacts cannot share a normalised phone number;
/// - at most one active contact is primary, and a primary contact is always
///   an emergency contact;
/// - the last active emergency contact cannot be removed or downgraded.
class ContactRepository {
  final LocalDatabaseService localDatabaseService;

  ContactRepository(this.localDatabaseService);

  static const String _collection = 'trusted_contacts';

  /// Emits the active contacts now and after every change.
  Stream<List<TrustedContact>> watchActiveContacts(
    String elderlyUserId,
  ) async* {
    yield _activeFor(elderlyUserId);
    yield* localDatabaseService
        .collectionChanges(_collection)
        .map((_) => _activeFor(elderlyUserId));
  }

  Future<List<TrustedContact>> getActiveContacts(String elderlyUserId) async =>
      _activeFor(elderlyUserId);

  /// Whether [contactId] was ever saved for [elderlyUserId] (removed
  /// contacts included), so a removed one is not brought back.
  bool knows(String elderlyUserId, String contactId) => _readAll().any(
    (c) => c.elderlyUserId == elderlyUserId && c.contactId == contactId,
  );

  /// Creates or updates [contact]. If it is primary, any other primary
  /// contact is demoted.
  Future<TrustedContact> saveContact(TrustedContact contact) async {
    final all = _readAll();
    final others = all
        .where(
          (c) =>
              c.elderlyUserId == contact.elderlyUserId &&
              c.isActive &&
              c.contactId != contact.contactId,
        )
        .toList();

    if (others.any((c) => c.phoneNumber == contact.phoneNumber)) {
      throw const ContactException(ContactError.duplicatePhone);
    }
    if (!contact.isEmergencyContact &&
        !others.any((c) => c.isEmergencyContact)) {
      throw const ContactException(ContactError.lastEmergencyContact);
    }

    final saved = contact.isPrimary
        ? contact.copyWith(isEmergencyContact: true)
        : contact;
    final now = DateTime.now();
    final updated = [
      for (final c in all)
        if (c.contactId != saved.contactId)
          saved.isPrimary &&
                  c.isPrimary &&
                  c.elderlyUserId == saved.elderlyUserId
              ? c.copyWith(isPrimary: false, updatedAt: now)
              : c,
      saved,
    ];

    await _writeAll(updated);
    return saved;
  }

  Future<void> setPrimary(String elderlyUserId, String contactId) async {
    final target = _findActive(elderlyUserId, contactId);
    await saveContact(
      target.copyWith(
        isPrimary: true,
        isEmergencyContact: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// Deactivates the contact; it no longer appears in the active list.
  Future<void> removeContact(String elderlyUserId, String contactId) async {
    final target = _findActive(elderlyUserId, contactId);
    final all = _readAll();
    final hasOtherEmergency = all.any(
      (c) =>
          c.elderlyUserId == elderlyUserId &&
          c.isActive &&
          c.isEmergencyContact &&
          c.contactId != contactId,
    );
    if (target.isEmergencyContact && !hasOtherEmergency) {
      throw const ContactException(ContactError.lastEmergencyContact);
    }

    final removed = target.copyWith(
      isActive: false,
      isPrimary: false,
      updatedAt: DateTime.now(),
    );
    await _writeAll([
      for (final c in all) c.contactId == contactId ? removed : c,
    ]);
  }

  TrustedContact _findActive(String elderlyUserId, String contactId) {
    for (final c in _readAll()) {
      if (c.contactId == contactId &&
          c.elderlyUserId == elderlyUserId &&
          c.isActive) {
        return c;
      }
    }
    throw const ContactException(ContactError.notFound);
  }

  List<TrustedContact> _activeFor(String elderlyUserId) => _readAll()
      .where((c) => c.elderlyUserId == elderlyUserId && c.isActive)
      .toList();

  List<TrustedContact> _readAll() => localDatabaseService
      .getCollection(_collection)
      .map(TrustedContact.fromMap)
      .toList();

  Future<void> _writeAll(List<TrustedContact> contacts) => localDatabaseService
      .setCollection(_collection, [for (final c in contacts) c.toMap()]);
}
