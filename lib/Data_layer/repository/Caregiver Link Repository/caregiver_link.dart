import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Firebase Auth Service/firebase_auth_service.dart';
import 'caregiver_link_model.dart';

enum CaregiverLinkError {
  /// No registered account uses that email.
  accountNotFound,

  /// The account is not an elderly user's account.
  notElderlyAccount,

  /// The number invited is not a caregiver account.
  notCaregiverAccount,

  /// The caregiver entered their own email.
  ownAccount,

  /// A pending or accepted link already exists.
  alreadyLinked,

  /// The server refused it (its security rules), not the connection.
  notAllowed,

  /// The request could not be sent or answered (e.g. no internet).
  unavailable,
}

/// Whether a linked caregiver's account still exists.
enum LinkedAccountState {
  /// Their account, as linked.
  exists,

  /// Their email now belongs to another account: the linked one was
  /// certainly deleted.
  replaced,

  /// Not in the directory: most likely deleted (or not signed in since
  /// the directory began).
  missing,
}

class CaregiverLinkException implements Exception {
  const CaregiverLinkException(this.error);

  final CaregiverLinkError error;
}

/// Caregiver relationships in `caregiver_links/{linkId}` (UC-04 A10, A11;
/// FR4.13 – FR4.16). The caregiver sends a link request; the elderly user
/// approves or declines it. Needs Cloud Firestore.
class CaregiverLinkRepository {
  final CloudDatabaseService cloudDatabaseService;
  final DateTime Function() _clock;

  CaregiverLinkRepository(
    this.cloudDatabaseService, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String _collection = 'caregiver_links';

  /// Caregiver link requests and links of an elderly user, newest first
  /// (never friends: see [watchFriends]).
  Stream<List<CaregiverLink>> watchForElderly(String elderlyUserId) =>
      _watch('elderlyUserId', elderlyUserId).map(_caregiversOnly);

  /// Requests sent and links of a caregiver account, newest first.
  Stream<List<CaregiverLink>> watchForCaregiver(String caregiverUserId) =>
      _watch('caregiverUserId', caregiverUserId).map(_caregiversOnly);

  static List<CaregiverLink> _caregiversOnly(List<CaregiverLink> links) =>
      links.where((l) => !l.isFriend).toList();

  /// An elderly user's friends and friend requests, sent and received,
  /// newest first.
  Stream<List<CaregiverLink>> watchFriends(String userId) {
    late final StreamController<List<CaregiverLink>> controller;
    final subscriptions = <StreamSubscription<List<CaregiverLink>>>[];
    List<CaregiverLink>? asked;
    List<CaregiverLink>? sent;
    void emit() {
      // Both lists first, so a friend never briefly looks missing.
      if (asked == null || sent == null) return;
      controller.add(
        [...asked!, ...sent!]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
    }

    List<CaregiverLink> friends(List<CaregiverLink> all) =>
        all.where((l) => l.isFriend).toList();
    controller = StreamController<List<CaregiverLink>>(
      onListen: () {
        subscriptions
          ..add(
            _watch('elderlyUserId', userId).listen((links) {
              asked = friends(links);
              emit();
            }, onError: controller.addError),
          )
          ..add(
            _watch('caregiverUserId', userId).listen((links) {
              sent = friends(links);
              emit();
            }, onError: controller.addError),
          );
      },
      onCancel: () async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }

  /// [myUserId] asks the elderly account [other] to be friends. If [other]
  /// had already asked, that request is accepted instead; if they are
  /// friends or a request is waiting, nothing changes. Returns the link.
  Future<CaregiverLink> requestFriend({
    required String myUserId,
    required String myName,
    required String myPhone,
    required String otherUserId,
    required String otherName,
    required String otherPhone,
  }) async {
    if (otherUserId == myUserId) {
      throw const CaregiverLinkException(CaregiverLinkError.ownAccount);
    }
    // They asked first: accepting it connects both.
    final theirs = await _get(CaregiverLink.idFor(myUserId, otherUserId));
    if (theirs != null && theirs.isFriend) {
      if (theirs.isAccepted) return theirs;
      if (theirs.isPending) return acceptFriend(theirs, myPhone: myPhone);
    }
    final id = CaregiverLink.idFor(otherUserId, myUserId);
    final existing = await _get(id);
    if (existing != null && (existing.isPending || existing.isAccepted)) {
      return existing;
    }
    final link = CaregiverLink(
      elderlyUserId: otherUserId,
      elderlyName: otherName,
      caregiverUserId: myUserId,
      caregiverName: myName,
      caregiverEmail: '',
      caregiverPhone: myPhone,
      elderlyPhone: otherPhone,
      trustedContactId: '',
      relationshipType: 'Friend',
      status: CaregiverLinkStatus.pending,
      createdAt: _clock(),
      emergencyAlertEnabled: false,
      safeZoneAlertEnabled: false,
      kind: CaregiverLink.friendKind,
    );
    await _save(link);
    return link;
  }

  /// The elderly user who was asked accepts a friend request.
  Future<CaregiverLink> acceptFriend(
    CaregiverLink link, {
    required String myPhone,
  }) async {
    final accepted = link.copyWith(
      status: CaregiverLinkStatus.accepted,
      acceptedAt: _clock(),
      elderlyPhone: myPhone.isEmpty ? link.elderlyPhone : myPhone,
    );
    await cloudDatabaseService.updateDocument('$_collection/${link.linkId}', {
      'status': accepted.status.name,
      'acceptedAt': accepted.acceptedAt!.toIso8601String(),
      'elderlyPhone': accepted.elderlyPhone,
    });
    return accepted;
  }

  /// Either friend ends the friendship, or the sender takes back a request
  /// not yet answered.
  Future<void> endFriend(CaregiverLink link) =>
      cloudDatabaseService.updateDocument('$_collection/${link.linkId}', {
        'status': CaregiverLinkStatus.revoked.name,
        'revokedAt': _clock().toIso8601String(),
      });

  /// Accepted links of an elderly user (alert recipients).
  Future<List<CaregiverLink>> acceptedLinks(String elderlyUserId) async {
    final records = await cloudDatabaseService.getWhere(
      _collection,
      'elderlyUserId',
      elderlyUserId,
    );
    return records
        .map(CaregiverLink.fromMap)
        .where((l) => l.isAccepted && !l.isFriend)
        .toList();
  }

  /// The caregiver asks to link with the elderly account registered with
  /// [elderlyEmail] (FR4.13), giving their phone number (already
  /// normalised) and how they are related. The link starts as pending.
  Future<CaregiverLink> request({
    required String caregiverUserId,
    required String caregiverName,
    required String caregiverEmail,
    required String caregiverPhone,
    required String relationshipType,
    required String elderlyEmail,
  }) async {
    final Map<String, dynamic>? account;
    try {
      account = await cloudDatabaseService
          .getDocument(FirebaseAuthService.directoryPath(elderlyEmail))
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const CaregiverLinkException(CaregiverLinkError.unavailable);
    }
    if (account == null) {
      throw const CaregiverLinkException(CaregiverLinkError.accountNotFound);
    }
    final elderlyUserId = account['userId'] as String;
    if (elderlyUserId == caregiverUserId) {
      throw const CaregiverLinkException(CaregiverLinkError.ownAccount);
    }
    if (account['role'] != 'elderly') {
      throw const CaregiverLinkException(CaregiverLinkError.notElderlyAccount);
    }

    final id = CaregiverLink.idFor(elderlyUserId, caregiverUserId);
    final existing = await _get(id);
    if (existing != null && (existing.isPending || existing.isAccepted)) {
      throw const CaregiverLinkException(CaregiverLinkError.alreadyLinked);
    }
    final link = CaregiverLink(
      elderlyUserId: elderlyUserId,
      elderlyName: account['name'] as String? ?? elderlyEmail,
      caregiverUserId: caregiverUserId,
      caregiverName: caregiverName,
      caregiverEmail: FirebaseAuthService.normaliseEmail(caregiverEmail),
      caregiverPhone: caregiverPhone,
      trustedContactId: '',
      relationshipType: relationshipType,
      status: CaregiverLinkStatus.pending,
      createdAt: _clock(),
    );
    await _save(link);
    return link;
  }

  /// The elderly user's new phone number, for a link they approved.
  Future<void> setElderlyPhone(CaregiverLink link, String elderlyPhone) =>
      _save(link.copyWith(elderlyPhone: elderlyPhone));

  /// The elderly user approves a pending request (FR4.14); the caregiver is
  /// their trusted contact [trustedContactId] from now on. [elderlyPhone]
  /// (normalised, or empty) lets the caregiver call them.
  Future<void> approve(
    CaregiverLink link, {
    required String trustedContactId,
    String elderlyPhone = '',
    bool shareWellbeing = false,
  }) => _save(
    link.copyWith(
      status: CaregiverLinkStatus.accepted,
      acceptedAt: _clock(),
      trustedContactId: trustedContactId,
      elderlyPhone: elderlyPhone,
      wellbeingSharingEnabled: shareWellbeing,
    ),
  );

  /// The elderly user declines a pending request.
  Future<void> decline(CaregiverLink link) =>
      _save(link.copyWith(status: CaregiverLinkStatus.rejected));

  /// The elderly user invites a caregiver account from their contacts:
  /// the caregiver is asked to accept. [trustedContactId] is the contact
  /// they become; [elderlyPhone] is shared so the caregiver can call.
  Future<CaregiverLink> invite({
    required String elderlyUserId,
    required String elderlyName,
    required String elderlyPhone,
    required String caregiverUserId,
    required String caregiverName,
    required String caregiverPhone,
    required String relationshipType,
    required String trustedContactId,
  }) async {
    final link = CaregiverLink(
      elderlyUserId: elderlyUserId,
      elderlyName: elderlyName,
      caregiverUserId: caregiverUserId,
      caregiverName: caregiverName,
      caregiverEmail: '',
      caregiverPhone: caregiverPhone,
      elderlyPhone: elderlyPhone,
      trustedContactId: trustedContactId,
      relationshipType: relationshipType,
      status: CaregiverLinkStatus.pending,
      createdAt: _clock(),
      invitedBy: elderlyUserId,
    );
    await _save(link);
    return link;
  }

  /// The caregiver accepts (or declines) an invitation, adding their
  /// email so the elderly user's phone can tell if the account is ever
  /// deleted.
  Future<void> answerInvitation(
    CaregiverLink link, {
    required bool accept,
    String caregiverEmail = '',
  }) => cloudDatabaseService.updateDocument('$_collection/${link.linkId}', {
    'status': accept
        ? CaregiverLinkStatus.accepted.name
        : CaregiverLinkStatus.rejected.name,
    if (accept) 'acceptedAt': _clock().toIso8601String(),
    if (accept && caregiverEmail.isNotEmpty)
      'caregiverEmail': FirebaseAuthService.normaliseEmail(caregiverEmail),
  });

  /// Looks [link]'s caregiver up in the account directory, on the server;
  /// `null` when that cannot be done now (offline).
  Future<LinkedAccountState?> caregiverAccount(CaregiverLink link) async {
    final email = link.caregiverEmail.trim().toLowerCase();
    if (email.isEmpty) return null;
    try {
      final entry = await cloudDatabaseService.getDocumentFromServer(
        'user_directory/$email',
      );
      if (entry == null) return LinkedAccountState.missing;
      return entry['userId'] == link.caregiverUserId
          ? LinkedAccountState.exists
          : LinkedAccountState.replaced;
    } catch (e) {
      debugPrint('Linked account not checked: $e');
      return null;
    }
  }

  /// The elderly user revokes a link (FR4.16); no new alerts are sent.
  /// [deletedBy]: either person deleting their account ends it, and the
  /// other person is told.
  ///
  /// Its "Are you OK?" question is closed first: if that fails, the link is
  /// not revoked either (the user can try again). It is closed again after
  /// the link is revoked: a question the caregiver sent in between is
  /// removed too, and once revoked the rules refuse new ones, so none can
  /// be left that no one may answer.
  Future<void> revoke(CaregiverLink link, {String? deletedBy}) async {
    await _closeQuestion(link);
    await _save(
      link.copyWith(
        status: CaregiverLinkStatus.revoked,
        revokedAt: _clock(),
        accountDeletedBy: deletedBy,
      ),
    );
    // Revoked: that is done. The second clean-up is retried on its own
    // and never reported as a failed unlink (the elderly user's app hides
    // questions of revoked links meanwhile).
    unawaited(_closeQuestionLater(link));
  }

  /// The caregiver removes the elderly person they look after: the link
  /// ends, with no more alerts, reports, chat or calls. Their "Are you OK?"
  /// question is closed too. The elderly user keeps the caregiver as a
  /// contact and either of them can ask to link again later.
  Future<void> removeByCaregiver(CaregiverLink link) async {
    await _closeQuestion(link);
    await cloudDatabaseService.updateDocument('$_collection/${link.linkId}', {
      'status': CaregiverLinkStatus.revoked.name,
      'revokedAt': _clock().toIso8601String(),
    });
    unawaited(_closeQuestionLater(link));
  }

  /// Tries the clean-up a few times, a little later each time.
  Future<void> _closeQuestionLater(
    CaregiverLink link, {
    int attempts = 3,
  }) async {
    for (var i = 0; i < attempts; i++) {
      try {
        await _closeQuestion(link);
        return;
      } catch (e) {
        debugPrint('Check request not closed yet: $e');
        await Future<void>.delayed(Duration(seconds: 2 << i));
      }
    }
  }

  Future<void> _closeQuestion(CaregiverLink link) async {
    final question = 'check_requests/${link.linkId}';
    if (await cloudDatabaseService.getDocument(question) != null) {
      await cloudDatabaseService.deleteDocument(question);
    }
  }

  Future<void> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
    bool? wellbeingSharing,
    bool? backup,
  }) => cloudDatabaseService.updateDocument('$_collection/${link.linkId}', {
    // Only what was changed: two quick changes never undo each other.
    'emergencyAlertEnabled': ?emergencyAlerts,
    'safeZoneAlertEnabled': ?safeZoneAlerts,
    'wellbeingSharingEnabled': ?wellbeingSharing,
    'isBackup': ?backup,
  });

  Future<CaregiverLink?> _get(String id) async {
    final record = await cloudDatabaseService.getDocument('$_collection/$id');
    return record == null ? null : CaregiverLink.fromMap(record);
  }

  Future<void> _save(CaregiverLink link) => cloudDatabaseService.setDocument(
    '$_collection/${link.linkId}',
    link.toMap(),
  );

  Stream<List<CaregiverLink>> _watch(String field, String userId) =>
      cloudDatabaseService
          .watchWhere(_collection, field, userId)
          .map(
            (records) =>
                records.map(CaregiverLink.fromMap).toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
          );
}
