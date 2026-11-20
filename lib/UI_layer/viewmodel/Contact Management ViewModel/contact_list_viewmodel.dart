import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/contact_matcher.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/service/Dialler Service/dialler.dart';

/// Session-scoped list of the signed-in elderly user's trusted contacts.
/// Also used by `AppGate` to decide whether initial safety setup is needed.
class ContactListViewModel extends ChangeNotifier {
  final ContactRepository _contactRepository;
  final DiallerService _diallerService;

  ContactListViewModel(this._contactRepository, this._diallerService);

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

  /// Follows the signed-in elderly user (`null` when signed out or when the
  /// user is a caregiver). Wired to the AuthenticationViewModel in
  /// `AppDependencies`.
  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _elderlyUserId) return;
    _subscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _contacts = const [];
    _isLoading = elderlyUserId != null;
    notifyListeners();
    if (elderlyUserId == null) return;

    _subscription = _contactRepository
        .watchActiveContacts(elderlyUserId)
        .listen((list) {
          _contacts = [...list]..sort(_compare);
          _isLoading = false;
          notifyListeners();
        });
  }

  /// Emergency contacts that could replace [contact] as primary.
  List<TrustedContact> primaryReplacementsFor(TrustedContact contact) =>
      _contacts
          .where(
            (c) => c.isEmergencyContact && c.contactId != contact.contactId,
          )
          .toList();

  bool isLastEmergencyContact(TrustedContact contact) =>
      contact.isEmergencyContact && primaryReplacementsFor(contact).isEmpty;

  /// Returns `null` on success, otherwise the reason the action failed.
  Future<ContactError?> setPrimary(TrustedContact contact) => _guard(
    () =>
        _contactRepository.setPrimary(contact.elderlyUserId, contact.contactId),
  );

  /// Removes [contact]. When removing the primary contact, [newPrimary]
  /// is promoted first so emergency handling always has a priority contact.
  Future<ContactError?> remove(
    TrustedContact contact, {
    TrustedContact? newPrimary,
  }) => _guard(() async {
    if (newPrimary != null) {
      await _contactRepository.setPrimary(
        newPrimary.elderlyUserId,
        newPrimary.contactId,
      );
    }
    await _contactRepository.removeContact(
      contact.elderlyUserId,
      contact.contactId,
    );
  });

  /// Starts a PulseChat voice call with [contact] when possible (a linked
  /// account, online); `false` when it cannot, so the phone is used.
  /// Set by AppDependencies; `null` in on-device mode.
  Future<bool> Function(TrustedContact contact)? appCall;

  /// Calls [contact]: in the app when possible, otherwise the phone
  /// dialler opens with their number.
  Future<bool> call(TrustedContact contact) async {
    final inApp = appCall;
    if (inApp != null) {
      try {
        if (await inApp(contact)) return true;
      } catch (_) {
        // Falls back to the phone.
      }
    }
    return callByPhone(contact);
  }

  /// Always the phone line, e.g. during an emergency: it works without
  /// internet and does not need the other person's app to be open.
  Future<bool> callByPhone(TrustedContact contact) =>
      _diallerService.openDialler(contact.phoneNumber);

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
