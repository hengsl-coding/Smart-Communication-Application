import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';

/// The elderly user's caregiver relationships (UC-04 A10, A11): link
/// requests from caregiver accounts to approve or decline, and the links
/// they have. Without a Firebase project [isAvailable] is `false` and
/// contacts stay phone-only.
class CaregiverLinkViewModel extends ChangeNotifier {
  CaregiverLinkViewModel(
    this._repository, {
    ContactRepository? contactRepository,
    Uuid uuid = const Uuid(),
  }) : _contacts = contactRepository,
       _uuid = uuid;

  /// `null` in on-device mode.
  final CaregiverLinkRepository? _repository;

  /// Where an approved caregiver is added as a trusted contact.
  final ContactRepository? _contacts;
  final Uuid _uuid;

  StreamSubscription<List<CaregiverLink>>? _subscription;
  String? _elderlyUserId;

  /// The signed-in elderly user's own number, shared on approval.
  String _myPhone = '';
  List<CaregiverLink> _links = const [];
  bool _isBusy = false;

  bool get isAvailable => _repository != null;
  bool get isBusy => _isBusy;
  List<CaregiverLink> get links => _links;

  /// Whether at least one accepted caregiver may see the well-being
  /// summary.
  bool get isSharingWellbeing =>
      _links.any((l) => l.isAccepted && l.wellbeingSharingEnabled);

  /// Requests from caregivers waiting for the elderly user's answer.
  List<CaregiverLink> get requests => _links.where((l) => l.isPending).toList();

  void attachUser(
    String? elderlyUserId, {
    String name = '',
    String phoneNumber = '',
  }) {
    _myPhone = phoneNumber;
    if (elderlyUserId == _elderlyUserId) return;
    _subscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _links = const [];
    notifyListeners();
    final repository = _repository;
    if (elderlyUserId == null || repository == null) return;
    _subscription = repository.watchForElderly(elderlyUserId).listen((links) {
      _links = links;
      notifyListeners();
      unawaited(_restoreContacts(elderlyUserId));
    }, onError: (Object e) => debugPrint('Caregiver links unavailable: $e'));
  }

  /// Accepted caregivers whose trusted contact is missing on this phone
  /// (approved on another phone, or the app was reinstalled) are added
  /// back, so every linked caregiver shows in Contacts and is called in
  /// an emergency. A contact the user removed is not brought back.
  Future<void> _restoreContacts(String elderlyUserId) async {
    final contacts = _contacts;
    if (contacts == null) return;
    for (final link in _links.where((l) => l.isAccepted)) {
      final id = link.trustedContactId;
      if (id.isEmpty || contacts.knows(elderlyUserId, id)) continue;
      if (_elderlyUserId != elderlyUserId) return;
      final active = await contacts.getActiveContacts(elderlyUserId);
      final now = DateTime.now();
      try {
        await contacts.saveContact(
          TrustedContact(
            contactId: id,
            elderlyUserId: elderlyUserId,
            name: link.caregiverName,
            relationshipLabel: link.relationshipType,
            phoneNumber: link.caregiverPhone,
            isEmergencyContact: true,
            isPrimary: !active.any((c) => c.isPrimary),
            createdAt: link.acceptedAt ?? now,
            updatedAt: now,
          ),
        );
      } on ContactException catch (e) {
        // E.g. two caregiver accounts with one number: Contacts still
        // lists the second one, from its link.
        debugPrint('Linked caregiver not added to contacts: ${e.error}');
      }
    }
  }

  /// The most relevant link for [contact]: accepted first, then the latest
  /// declined or removed one. Pending requests are not tied to a contact.
  CaregiverLink? linkFor(TrustedContact contact) {
    final forContact = _links.where(
      (l) => l.trustedContactId == contact.contactId && !l.isPending,
    );
    return forContact.where((l) => l.isAccepted).firstOrNull ??
        forContact.firstOrNull;
  }

  /// The number approved caregivers can call (from the account); empty if
  /// the account has none.
  String get myPhone => _myPhone;

  /// The user changed their number: linked caregivers get the new one.
  Future<void> updateMyPhone(String phone) async {
    _myPhone = PhoneNumber.normalise(phone) ?? '';
    notifyListeners();
    final repository = _repository;
    if (repository == null) return;
    for (final link in _links.where((l) => l.isAccepted)) {
      if (link.elderlyPhone == _myPhone) continue;
      try {
        await repository.setElderlyPhone(link, _myPhone);
      } catch (e) {
        debugPrint('Phone number not updated for a caregiver: $e');
      }
    }
  }

  /// Approves a caregiver's request (FR4.14). The caregiver becomes a
  /// trusted emergency contact: an existing contact with the same phone
  /// number is reused, otherwise one is added from the request. The
  /// account's phone number is shared so the caregiver can call this user.
  Future<CaregiverLinkError?> approve(
    CaregiverLink request, {
    bool shareWellbeing = false,
  }) => _run(() async {
    final contacts = _contacts;
    final elderlyUserId = _elderlyUserId!;
    if (contacts == null) {
      throw const CaregiverLinkException(CaregiverLinkError.unavailable);
    }
    final active = await contacts.getActiveContacts(elderlyUserId);
    final phone = request.caregiverPhone;
    var contact = phone.isEmpty
        ? null
        : active.where((c) => c.phoneNumber == phone).firstOrNull;
    if (contact == null) {
      final now = DateTime.now();
      contact = await contacts.saveContact(
        TrustedContact(
          contactId: _uuid.v4(),
          elderlyUserId: elderlyUserId,
          name: request.caregiverName,
          relationshipLabel: request.relationshipType,
          phoneNumber: phone,
          isEmergencyContact: true,
          // The first contact is the primary one, as in the setup screen.
          isPrimary: !active.any((c) => c.isPrimary),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    await _repository!.approve(
      request,
      trustedContactId: contact.contactId,
      elderlyPhone: _myPhone,
      shareWellbeing: shareWellbeing,
    );
  });

  /// Declines a caregiver's request; they can send a new one later.
  Future<CaregiverLinkError?> decline(CaregiverLink request) =>
      _run(() => _repository!.decline(request));

  Future<CaregiverLinkError?> revoke(CaregiverLink link) =>
      _run(() => _repository!.revoke(link));

  /// Which alerts an accepted caregiver receives (FR4.6).
  Future<CaregiverLinkError?> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
    bool? wellbeingSharing,
    bool? backup,
  }) => _run(
    () => _repository!.setAlertPreferences(
      link,
      emergencyAlerts: emergencyAlerts,
      safeZoneAlerts: safeZoneAlerts,
      wellbeingSharing: wellbeingSharing,
      backup: backup,
    ),
  );

  Future<CaregiverLinkError?> _run(Future<void> Function() action) async {
    if (_repository == null || _elderlyUserId == null) {
      return CaregiverLinkError.unavailable;
    }
    _isBusy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on CaregiverLinkException catch (e) {
      return e.error;
    } catch (e) {
      debugPrint('Caregiver link failed: $e');
      return CaregiverLinkError.unavailable;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
