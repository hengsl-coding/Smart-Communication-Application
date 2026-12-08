import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/User Repository/phone_directory.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

/// Friends between two elderly users (Contact & Caregiver Coordination):
/// one sends a friend request from their contacts, the other accepts or
/// declines it. Friends can chat and make voice or video calls in
/// PulseChat; they get none of a caregiver's alerts or sharing. Without a
/// Firebase project [isAvailable] is `false`.
class FriendViewModel extends ChangeNotifier {
  FriendViewModel(
    this._repository, {
    ContactRepository? contactRepository,
    this._uuid = const Uuid(),
  }) : _contacts = contactRepository;

  final CaregiverLinkRepository? _repository;

  /// Where a friend who accepted (or was accepted) is added as a contact.
  final ContactRepository? _contacts;
  final Uuid _uuid;

  StreamSubscription<List<CaregiverLink>>? _subscription;
  String? _userId;
  String _myName = '';
  String _myPhone = '';
  List<CaregiverLink> _links = const [];
  bool _isBusy = false;

  bool get isAvailable => _repository != null;
  bool get isBusy => _isBusy;
  String? get userId => _userId;

  /// Every friend link, newest first.
  List<CaregiverLink> get links => _links;

  /// Friend requests waiting for this user's answer.
  List<CaregiverLink> get requests => [
    for (final l in _links)
      if (_userId != null && l.isFriendRequestFor(_userId!)) l,
  ];

  /// Accepted friends.
  List<CaregiverLink> get friends => _links.where((l) => l.isAccepted).toList();

  /// The most relevant link with [otherUserId]: accepted first, then one
  /// waiting for an answer (either way), then the latest ended one.
  CaregiverLink? linkWith(String otherUserId) {
    final me = _userId;
    if (me == null) return null;
    final withThem = _links.where((l) => l.otherUserId(me) == otherUserId);
    return withThem.where((l) => l.isAccepted).firstOrNull ??
        withThem.where((l) => l.isPending).firstOrNull ??
        withThem.firstOrNull;
  }

  /// An accepted friend with [otherUserId], if any.
  CaregiverLink? friendWith(String otherUserId) {
    final link = linkWith(otherUserId);
    return link != null && link.isAccepted ? link : null;
  }

  /// Only elderly users have friends; a caregiver account passes `null`.
  void attachUser(String? userId, {String name = '', String phone = ''}) {
    _myName = name;
    _myPhone = phone;
    if (userId == _userId) return;
    _subscription?.cancel();
    _userId = userId;
    _links = const [];
    notifyListeners();
    final repository = _repository;
    if (userId == null || repository == null) return;
    _subscription = repository.watchFriends(userId).listen((links) {
      _links = links;
      notifyListeners();
      unawaited(_addFriendsToContacts(userId));
    }, onError: (Object e) => debugPrint('Friends unavailable: $e'));
  }

  /// Sends [account] (found by [phone] in this user's contacts) a friend
  /// request. If they had already asked, that request is accepted.
  Future<CaregiverLinkError?> request(
    DirectoryEntry account, {
    required String phone,
    String name = '',
  }) {
    if (account.role != UserRole.elderly) {
      return Future.value(CaregiverLinkError.notElderlyAccount);
    }
    return _run(
      () => _repository!.requestFriend(
        myUserId: _userId!,
        myName: _myName,
        myPhone: _myPhone,
        otherUserId: account.userId,
        otherName: account.name.isEmpty ? name : account.name,
        otherPhone: phone,
      ),
    );
  }

  Future<CaregiverLinkError?> accept(CaregiverLink request) =>
      _run(() => _repository!.acceptFriend(request, myPhone: _myPhone));

  Future<CaregiverLinkError?> decline(CaregiverLink request) =>
      _run(() => _repository!.decline(request));

  /// Ends a friendship, or takes back a request not yet answered.
  Future<CaregiverLinkError?> remove(CaregiverLink link) =>
      _run(() => _repository!.endFriend(link));

  /// Each accepted friend is in this user's contacts (as a friend, not an
  /// emergency contact), so they can be found, messaged and called. A
  /// number already saved is left as it is.
  Future<void> _addFriendsToContacts(String userId) async {
    final contacts = _contacts;
    if (contacts == null) return;
    for (final link in _links.where((l) => l.isAccepted)) {
      final phone = link.otherPhone(userId);
      if (phone.isEmpty) continue;
      final active = await contacts.getActiveContacts(userId);
      if (_userId != userId) return;
      if (active.any((c) => c.phoneNumber == phone)) continue;
      final now = DateTime.now();
      final contact = TrustedContact(
        contactId: _uuid.v4(),
        elderlyUserId: userId,
        name: link.otherName(userId),
        relationshipLabel: 'Friend',
        phoneNumber: phone,
        isEmergencyContact: false,
        isPrimary: false,
        createdAt: now,
        updatedAt: now,
      );
      try {
        await contacts.saveContact(contact);
      } on ContactException catch (e) {
        if (e.error != ContactError.lastEmergencyContact) {
          debugPrint('Friend not added to contacts: ${e.error}');
          continue;
        }
        // No emergency contact yet: the friend becomes the first one.
        try {
          await contacts.saveContact(
            contact.copyWith(isEmergencyContact: true),
          );
        } on ContactException catch (e) {
          debugPrint('Friend not added to contacts: ${e.error}');
        }
      }
    }
  }

  Future<CaregiverLinkError?> _run(Future<void> Function() action) async {
    if (_repository == null || _userId == null) {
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
      debugPrint('Friend request failed: $e');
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
