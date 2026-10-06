import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/dialler_service.dart';
import '../data/contact_matcher.dart';
import '../data/contact_repository.dart';
import '../data/trusted_contact.dart';

/// Session-scoped list of the signed-in elderly user's trusted contacts.
/// Also used by `AppGate` to decide whether initial safety setup is needed.
class ContactListViewModel extends ChangeNotifier {
  ContactListViewModel(this._repository, this._dialler);

  final ContactRepository _repository;
  final DiallerService _dialler;

  StreamSubscription<List<TrustedContact>>? _subscription;
  String? _elderlyUserId;
  List<TrustedContact> _contacts = const [];
  bool _isLoading = false;

  String? get elderlyUserId => _elderlyUserId;
  bool get isLoading => _isLoading;

  /// Primary first, then other emergency contacts, then alphabetical.
  List<TrustedContact> get contacts => _contacts;

  bool get hasEmergencyContact => _contacts.any((c) => c.isEmergencyContact);

  TrustedContact? get primaryContact {
    for (final c in _contacts) {
      if (c.isPrimary) return c;
    }
    return null;
  }

  /// Called by the provider whenever the signed-in user changes. Does not
  /// notify synchronously because it runs during the provider's build.
  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _elderlyUserId) return;
    _subscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _contacts = const [];
    _isLoading = elderlyUserId != null;
    if (elderlyUserId == null) return;

    _subscription =
        _repository.watchActiveContacts(elderlyUserId).listen((contacts) {
      _contacts = [...contacts]..sort(_compare);
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Emergency contacts that could replace [contact] as primary.
  List<TrustedContact> primaryReplacementsFor(TrustedContact contact) => _contacts
      .where((c) => c.isEmergencyContact && c.contactId != contact.contactId)
      .toList();

  bool isLastEmergencyContact(TrustedContact contact) =>
      contact.isEmergencyContact && primaryReplacementsFor(contact).isEmpty;

  /// Returns `null` on success, otherwise the reason the action failed.
  Future<ContactError?> setPrimary(TrustedContact contact) =>
      _guard(() => _repository.setPrimary(contact.elderlyUserId, contact.contactId));

  /// Removes [contact]. When removing the primary contact, [newPrimary]
  /// is promoted first so emergency handling always has a priority contact.
  Future<ContactError?> remove(
    TrustedContact contact, {
    TrustedContact? newPrimary,
  }) =>
      _guard(() async {
        if (newPrimary != null) {
          await _repository.setPrimary(
              newPrimary.elderlyUserId, newPrimary.contactId);
        }
        await _repository.removeContact(contact.elderlyUserId, contact.contactId);
      });

  Future<bool> call(TrustedContact contact) =>
      _dialler.openDialler(contact.phoneNumber);

  /// Entry point for the `CALL_CONTACT` action from the AI subsystem.
  ContactMatch matchForCall(String contactName) =>
      ContactMatcher.match(contactName, _contacts);

  Future<ContactError?> _guard(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on ContactException catch (e) {
      return e.error;
    }
  }

  static int _compare(TrustedContact a, TrustedContact b) {
    if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
    if (a.isEmergencyContact != b.isEmergencyContact) {
      return a.isEmergencyContact ? -1 : 1;
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
