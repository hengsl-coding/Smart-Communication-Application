import 'dart:async';

import '../../../core/storage/local_store.dart';
import 'contact_repository.dart';
import 'trusted_contact.dart';

class LocalContactRepository implements ContactRepository {
  LocalContactRepository(this._store);

  static const String _key = 'trusted_contacts';

  final LocalStore _store;
  // Synchronous so each listener snapshots the data at the moment of change.
  final StreamController<void> _changes =
      StreamController<void>.broadcast(sync: true);

  @override
  Stream<List<TrustedContact>> watchActiveContacts(
      String elderlyUserId) async* {
    yield _activeFor(elderlyUserId);
    yield* _changes.stream.map((_) => _activeFor(elderlyUserId));
  }

  @override
  Future<List<TrustedContact>> getActiveContacts(String elderlyUserId) async =>
      _activeFor(elderlyUserId);

  List<TrustedContact> _activeFor(String elderlyUserId) => _readAll()
      .where((c) => c.elderlyUserId == elderlyUserId && c.isActive)
      .toList();

  @override
  Future<TrustedContact> saveContact(TrustedContact contact) async {
    final all = _readAll();
    final others = all
        .where((c) =>
            c.elderlyUserId == contact.elderlyUserId &&
            c.isActive &&
            c.contactId != contact.contactId)
        .toList();

    if (others.any((c) => c.phoneNumber == contact.phoneNumber)) {
      throw const ContactException(ContactError.duplicatePhone);
    }
    if (!contact.isEmergencyContact &&
        !others.any((c) => c.isEmergencyContact)) {
      throw const ContactException(ContactError.lastEmergencyContact);
    }

    // A primary contact is always an emergency contact.
    final saved = contact.isPrimary
        ? contact.copyWith(isEmergencyContact: true)
        : contact;
    final now = DateTime.now();
    final updated = [
      for (final c in all)
        if (c.contactId == saved.contactId)
          null
        else if (saved.isPrimary &&
            c.isPrimary &&
            c.elderlyUserId == saved.elderlyUserId)
          c.copyWith(isPrimary: false, updatedAt: now)
        else
          c,
    ].whereType<TrustedContact>().toList()
      ..add(saved);

    await _writeAll(updated);
    return saved;
  }

  @override
  Future<void> setPrimary(String elderlyUserId, String contactId) async {
    final target = _findActive(elderlyUserId, contactId);
    await saveContact(target.copyWith(
      isPrimary: true,
      isEmergencyContact: true,
      updatedAt: DateTime.now(),
    ));
  }

  @override
  Future<void> removeContact(String elderlyUserId, String contactId) async {
    final target = _findActive(elderlyUserId, contactId);
    final all = _readAll();
    final hasOtherEmergency = all.any((c) =>
        c.elderlyUserId == elderlyUserId &&
        c.isActive &&
        c.isEmergencyContact &&
        c.contactId != contactId);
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

  List<TrustedContact> _readAll() =>
      _store.readList(_key).map(TrustedContact.fromMap).toList();

  Future<void> _writeAll(List<TrustedContact> contacts) async {
    await _store.writeList(_key, [for (final c in contacts) c.toMap()]);
    _changes.add(null);
  }
}
