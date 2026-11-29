import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/User Repository/phone_directory.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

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

  /// The first list of links has arrived since sign-in.
  bool _linksLoaded = false;
  bool get linksLoaded => _linksLoaded;
  bool _isBusy = false;

  /// Linked caregivers already looked up this session.
  final Set<String> _checked = {};

  /// Linked caregivers whose account cannot be found.
  Set<String> _missing = {};

  /// [linkId]'s caregiver account cannot be found (most likely deleted):
  /// shown in Chats and Contacts, for the user to remove.
  bool accountMissing(String linkId) => _missing.contains(linkId);

  bool get isAvailable => _repository != null;
  bool get isBusy => _isBusy;
  List<CaregiverLink> get links => _links;

  /// Whether at least one accepted caregiver may see the well-being
  /// summary.
  bool get isSharingWellbeing =>
      _links.any((l) => l.isAccepted && l.wellbeingSharingEnabled);

  /// Requests from caregivers waiting for the elderly user's answer.
  List<CaregiverLink> get requests => _links.where((l) => l.isRequest).toList();

  /// The invitation sent to [contact]'s caregiver account, waiting for
  /// them to accept.
  CaregiverLink? invitationFor(TrustedContact contact) => _links
      .where((l) => l.isInvitation && l.trustedContactId == contact.contactId)
      .firstOrNull;

  String _myName = '';

  /// Invites the caregiver account [account] (found by [contact]'s phone
  /// number) to connect: they get the alerts, chat and calls once they
  /// accept. If they had already asked, their request is approved.
  Future<CaregiverLinkError?> invite(
    TrustedContact contact,
    DirectoryEntry account,
  ) async {
    final elderlyUserId = _elderlyUserId;
    if (account.role != UserRole.caregiver) {
      return CaregiverLinkError.notCaregiverAccount;
    }
    if (account.userId == elderlyUserId) return CaregiverLinkError.ownAccount;
    final existing = _links
        .where((l) => l.caregiverUserId == account.userId)
        .firstOrNull;
    if (existing != null && existing.isAccepted) {
      return CaregiverLinkError.alreadyLinked;
    }
    if (existing != null && existing.isRequest) return approve(existing);
    if (existing != null && existing.isInvitation) return null;
    return _run(
      () => _repository!.invite(
        elderlyUserId: elderlyUserId!,
        elderlyName: _myName,
        elderlyPhone: _myPhone,
        caregiverUserId: account.userId,
        caregiverName: account.name.isEmpty ? contact.name : account.name,
        caregiverPhone: contact.phoneNumber,
        relationshipType: contact.relationshipLabel,
        trustedContactId: contact.contactId,
      ),
    );
  }

  /// Takes back an invitation not yet accepted.
  Future<CaregiverLinkError?> cancelInvitation(CaregiverLink link) =>
      _run(() => _repository!.revoke(link));

  void attachUser(
    String? elderlyUserId, {
    String name = '',
    String phoneNumber = '',
  }) {
    _myPhone = phoneNumber;
    _myName = name;
    if (elderlyUserId == _elderlyUserId) return;
    _subscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _links = const [];
    _linksLoaded = false;
    _checked.clear();
    _missing = {};
    notifyListeners();
    final repository = _repository;
    if (elderlyUserId == null || repository == null) return;
    _subscription = repository.watchForElderly(elderlyUserId).listen((links) {
      _links = links;
      _linksLoaded = true;
      notifyListeners();
      unawaited(_restoreContacts(elderlyUserId));
      unawaited(_checkAccounts(elderlyUserId));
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

  /// Caregivers who deleted their account while it could not end the link
  /// (or before this was handled) are found:
  /// - their email now belongs to another account: certainly deleted, so
  ///   the link is ended and marked as such;
  /// - not in the directory: shown as "Account not found" for the user to
  ///   remove, never ended by guesswork (alerts must not stop by mistake).
  Future<void> _checkAccounts(String elderlyUserId) async {
    final repository = _repository;
    if (repository == null) return;
    for (final link in _links.where((l) => l.isAccepted)) {
      if (!_checked.add(link.linkId)) continue;
      final state = await repository.caregiverAccount(link);
      if (_elderlyUserId != elderlyUserId) return;
      switch (state) {
        case null:
          _checked.remove(link.linkId); // Try again later.
        case LinkedAccountState.exists:
          if (_missing.remove(link.linkId)) notifyListeners();
        case LinkedAccountState.missing:
          _missing = {..._missing, link.linkId};
          notifyListeners();
        case LinkedAccountState.replaced:
          try {
            await repository.revoke(link, deletedBy: link.caregiverUserId);
          } catch (e) {
            debugPrint('Deleted caregiver not unlinked: $e');
          }
      }
    }
  }

  /// The most relevant link for [contact]: accepted first, then the latest
  /// declined or removed one. Pending requests are not tied to a contact.
  CaregiverLink? linkFor(TrustedContact contact) {
    final forContact = _links.where(
      (l) => l.trustedContactId == contact.contactId && !l.isPending,
    );
    return CaregiverLink.ownerOf(contact.contactId, contact.name, _links) ??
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
    // A contact already linked to another caregiver account (two accounts
    // with one phone number) is theirs: this caregiver is not given it,
    // or the list would show them under the other person's name.
    if (contact != null &&
        _links.any(
          (l) =>
              l.isAccepted &&
              l.trustedContactId == contact!.contactId &&
              l.caregiverUserId != request.caregiverUserId,
        )) {
      await _repository!.approve(
        request,
        // Listed in Contacts from the link, by their own name. The phone
        // number is already an emergency contact.
        trustedContactId: '',
        elderlyPhone: _myPhone,
        shareWellbeing: shareWellbeing,
      );
      return;
    }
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
      // Refused by the server, not a connection problem: said as such.
      return '$e'.contains('permission-denied')
          ? CaregiverLinkError.notAllowed
          : CaregiverLinkError.unavailable;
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
