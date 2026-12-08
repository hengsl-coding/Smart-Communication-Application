import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/contact_matcher.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/User Repository/phone_directory.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

export '../../../Data_layer/repository/User Repository/phone_directory.dart'
    show DirectoryEntry;

/// What kind of person a contact is, for the Contacts filter.
enum ContactKind {
  /// A linked caregiver account, or a PulseChat caregiver account.
  caregiver,

  /// Someone who uses PulseChat as an elderly user.
  elderly,

  /// A phone number that is not on PulseChat.
  other,
}

/// The Contacts filter chips.
enum ContactFilter { all, caregivers, elderly }

/// One person on the Contacts page: a trusted contact saved on this phone,
/// the caregiver account linked to it, and their PulseChat account (by
/// phone number), whichever are known. A linked caregiver whose contact is
/// missing on this phone is listed from the link alone.
class ContactEntry {
  const ContactEntry({
    this.contact,
    this.link,
    this.account,
    this.deletedLink,
    this.accountMissing = false,
    this.invitation,
    this.friend,
  }) : assert(contact != null || link != null);

  /// The friend link with this elderly user (accepted, or a request
  /// waiting either way), if any.
  final CaregiverLink? friend;

  /// Friends on PulseChat: they can chat and call each other.
  bool get isFriend => friend?.isAccepted ?? false;

  /// The link their PulseChat chat and calls go through: a caregiver's
  /// link or an accepted friendship.
  CaregiverLink? get chatLink => link ?? (isFriend ? friend : null);

  final TrustedContact? contact;

  /// The accepted caregiver link, if any.
  final CaregiverLink? link;

  /// The PulseChat account using this number, if any.
  final DirectoryEntry? account;

  /// The link ended because this caregiver deleted their account.
  final CaregiverLink? deletedLink;

  /// The invitation sent to this caregiver account, not yet accepted.
  final CaregiverLink? invitation;

  /// The linked caregiver's account cannot be found (most likely deleted).
  final bool accountMissing;

  /// The caregiver deleted their PulseChat account (no link any more).
  bool get accountDeleted => link == null && deletedLink != null;

  String get key => contact?.contactId ?? 'link:${link!.linkId}';
  String get name {
    final saved = contact?.name ?? '';
    return saved.isNotEmpty ? saved : link?.caregiverName ?? '';
  }

  String get phone => contact?.phoneNumber ?? link?.caregiverPhone ?? '';
  String get relationship =>
      contact?.relationshipLabel ?? link?.relationshipType ?? '';
  bool get isPrimary => contact?.isPrimary ?? false;

  /// Trusted: an emergency contact, or a linked caregiver.
  bool get isTrusted => (contact?.isEmergencyContact ?? false) || link != null;
  bool get isLinked => link != null;
  bool get isOnApp => link != null || account != null;

  ContactKind get kind {
    if (link != null) return ContactKind.caregiver;
    return switch (account?.role) {
      UserRole.caregiver => ContactKind.caregiver,
      UserRole.elderly => ContactKind.elderly,
      null => ContactKind.other,
    };
  }

  /// Whose profile photo to show.
  String? get photoUserId => link?.caregiverUserId ?? account?.userId;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return name.toLowerCase().contains(q) ||
        relationship.toLowerCase().contains(q) ||
        (digits.length >= 3 && phone.contains(digits));
  }
}

/// Session-scoped list of the signed-in elderly user's trusted contacts.
/// Also used by `AppGate` to decide whether initial safety setup is needed.
class ContactListViewModel extends ChangeNotifier {
  final ContactRepository _contactRepository;

  ContactListViewModel(
    this._contactRepository, {
    this._directory,
    this._share,
  });

  /// `null` in on-device mode: contacts are not checked against accounts.
  final PhoneDirectoryRepository? _directory;
  final Future<void> Function(String text)? _share;

  /// The accepted caregiver links (set by AppDependencies).
  List<CaregiverLink> Function() links = () => const [];

  /// The friend link with an elderly account (set by AppDependencies).
  CaregiverLink? Function(String userId) friendWith = (_) => null;

  /// Whether a linked caregiver's account cannot be found.
  bool Function(String linkId) accountMissing = (_) => false;

  /// Numbers already looked up in the phone directory.
  final Map<String, DirectoryEntry?> _accounts = {};
  final Set<String> _lookingUp = {};

  String _query = '';
  ContactFilter _filter = ContactFilter.all;
  bool _alphabetical = false;

  String get query => _query;
  ContactFilter get filter => _filter;

  /// A–Z with letter headings, instead of trusted contacts first.
  bool get alphabetical => _alphabetical;

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  void setFilter(ContactFilter value) {
    if (value == _filter) return;
    _filter = value;
    notifyListeners();
  }

  void setAlphabetical(bool value) {
    if (value == _alphabetical) return;
    _alphabetical = value;
    notifyListeners();
  }

  /// The caregiver links changed: the list is rebuilt.
  void linksChanged() {
    notifyListeners();
    unawaited(_lookUpAccounts());
  }

  /// Everyone on the Contacts page: each trusted contact with its accepted
  /// link and account, then linked caregivers without a contact here.
  List<ContactEntry> get entries {
    final accepted = links().where((l) => l.isAccepted).toList();
    final used = <String>{};
    final result = <ContactEntry>[];
    for (final contact in _contacts) {
      final link = CaregiverLink.ownerOf(contact.contactId, contact.name, [
        for (final l in accepted)
          if (!used.contains(l.linkId)) l,
      ]);
      if (link != null) used.add(link.linkId);
      final account = _accounts[contact.phoneNumber];
      result.add(
        ContactEntry(
          contact: contact,
          link: link,
          account: account,
          friend: link == null && account != null && account.isElderly
              ? friendWith(account.userId)
              : null,
          accountMissing: link != null && accountMissing(link.linkId),
          invitation: link != null
              ? null
              : links()
                    .where(
                      (l) =>
                          l.isInvitation &&
                          l.trustedContactId == contact.contactId,
                    )
                    .firstOrNull,
          deletedLink: link != null
              ? null
              : links()
                    .where(
                      (l) =>
                          l.caregiverDeletedAccount &&
                          l.trustedContactId == contact.contactId,
                    )
                    .firstOrNull,
        ),
      );
    }
    for (final link in accepted) {
      if (used.contains(link.linkId)) continue;
      result.add(
        ContactEntry(
          link: link,
          account: _accounts[link.caregiverPhone],
          accountMissing: accountMissing(link.linkId),
        ),
      );
    }
    return result;
  }

  /// [entries] after the search and the filter, in the chosen order.
  List<ContactEntry> get visibleEntries {
    final list = [
      for (final e in entries)
        if (e.matches(_query) &&
            switch (_filter) {
              ContactFilter.all => true,
              ContactFilter.caregivers => e.kind == ContactKind.caregiver,
              ContactFilter.elderly => e.kind == ContactKind.elderly,
            })
          e,
    ];
    int byName(ContactEntry a, ContactEntry b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    list.sort(
      _alphabetical
          ? byName
          : (a, b) {
              if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
              if (a.isTrusted != b.isTrusted) return a.isTrusted ? -1 : 1;
              return byName(a, b);
            },
    );
    return list;
  }

  /// The entry with [key], if it is still listed.
  ContactEntry? entryFor(String key) =>
      entries.where((e) => e.key == key).firstOrNull;

  /// The PulseChat account using [phone], once looked up.
  DirectoryEntry? accountFor(String phone) => _accounts[phone];

  /// Looks up, once each, which contacts' numbers are PulseChat accounts.
  Future<void> _lookUpAccounts() async {
    final directory = _directory;
    if (directory == null) return;
    final phones = {
      for (final c in _contacts) c.phoneNumber,
      for (final l in links()) l.caregiverPhone,
    }..removeWhere((p) => p.isEmpty);
    for (final phone in phones) {
      if (_accounts.containsKey(phone) || !_lookingUp.add(phone)) continue;
      try {
        _accounts[phone] = await directory.lookup(phone);
        notifyListeners();
      } catch (e) {
        // Offline: tried again when the contacts next change.
        debugPrint('Phone directory unavailable: $e');
      } finally {
        _lookingUp.remove(phone);
      }
    }
  }

  /// Opens the share sheet with an invitation to join PulseChat.
  Future<bool> invite(String text) async {
    final share = _share;
    if (share == null) return false;
    try {
      await share(text);
      return true;
    } catch (e) {
      debugPrint('Invitation not shared: $e');
      return false;
    }
  }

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
    _accounts.clear();
    _query = '';
    _filter = ContactFilter.all;
    _isLoading = elderlyUserId != null;
    notifyListeners();
    if (elderlyUserId == null) return;

    _subscription = _contactRepository
        .watchActiveContacts(elderlyUserId)
        .listen((list) {
          _contacts = [...list]..sort(_compare);
          _isLoading = false;
          notifyListeners();
          unawaited(_lookUpAccounts());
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
    try {
      await _contactRepository.removeContact(
        contact.elderlyUserId,
        contact.contactId,
      );
    } catch (_) {
      // Not removed: it stays the primary contact, as before.
      if (newPrimary != null && contact.isPrimary) {
        await _contactRepository.setPrimary(
          contact.elderlyUserId,
          contact.contactId,
        );
      }
      rethrow;
    }
  });

  /// Starts a PulseChat voice call with [contact] (a linked caregiver or
  /// a friend, online); `false` when it cannot. Set by AppDependencies;
  /// `null` in on-device mode.
  Future<bool> Function(TrustedContact contact)? appCall;

  /// Calls [contact] in PulseChat, the same from Contacts, the AI
  /// Assistant and the SOS screen. Never the phone dialler: `false` when
  /// they cannot be called in the app (not a linked caregiver or friend,
  /// or no internet).
  Future<bool> call(TrustedContact contact) async {
    final inApp = appCall;
    if (inApp == null) return false;
    try {
      return await inApp(contact);
    } catch (e) {
      debugPrint('In-app call failed: $e');
      return false;
    }
  }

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
