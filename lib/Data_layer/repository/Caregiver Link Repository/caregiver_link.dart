import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Firebase Auth Service/firebase_auth_service.dart';
import '../Contact Repository/trusted_contact.dart';
import 'caregiver_link_model.dart';

enum CaregiverLinkError {
  /// No registered account uses that email.
  accountNotFound,

  /// The account is not a caregiver / family-member account.
  notCaregiverAccount,

  /// The elderly user entered their own email.
  ownAccount,

  /// A pending or accepted link already exists.
  alreadyLinked,

  /// The invitation could not be sent (e.g. no internet).
  unavailable,
}

class CaregiverLinkException implements Exception {
  const CaregiverLinkException(this.error);

  final CaregiverLinkError error;
}

/// Caregiver relationships in `caregiver_links/{linkId}` (UC-04 A10, A11;
/// FR4.13 – FR4.16). Needs Cloud Firestore.
class CaregiverLinkRepository {
  final CloudDatabaseService cloudDatabaseService;
  final DateTime Function() _clock;

  CaregiverLinkRepository(
    this.cloudDatabaseService, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String _collection = 'caregiver_links';

  /// Links the elderly user created, newest first.
  Stream<List<CaregiverLink>> watchForElderly(String elderlyUserId) =>
      _watch('elderlyUserId', elderlyUserId);

  /// Invitations and links for a caregiver account, newest first.
  Stream<List<CaregiverLink>> watchForCaregiver(String caregiverUserId) =>
      _watch('caregiverUserId', caregiverUserId);

  /// Accepted links of an elderly user (alert recipients).
  Future<List<CaregiverLink>> acceptedLinks(String elderlyUserId) async {
    final records = await cloudDatabaseService.getWhere(
      _collection,
      'elderlyUserId',
      elderlyUserId,
    );
    return records
        .map(CaregiverLink.fromMap)
        .where((l) => l.isAccepted)
        .toList();
  }

  /// Invites the account registered with [caregiverEmail] to link with
  /// [contact] (FR4.13). The link starts as pending.
  Future<CaregiverLink> invite({
    required String elderlyUserId,
    required String elderlyName,
    required TrustedContact contact,
    required String caregiverEmail,
  }) async {
    final Map<String, dynamic>? account;
    try {
      account = await cloudDatabaseService
          .getDocument(FirebaseAuthService.directoryPath(caregiverEmail))
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const CaregiverLinkException(CaregiverLinkError.unavailable);
    }
    if (account == null) {
      throw const CaregiverLinkException(CaregiverLinkError.accountNotFound);
    }
    final caregiverUserId = account['userId'] as String;
    if (caregiverUserId == elderlyUserId) {
      throw const CaregiverLinkException(CaregiverLinkError.ownAccount);
    }
    if (account['role'] != 'caregiver') {
      throw const CaregiverLinkException(
        CaregiverLinkError.notCaregiverAccount,
      );
    }

    final id = CaregiverLink.idFor(elderlyUserId, caregiverUserId);
    final existing = await _get(id);
    if (existing != null && (existing.isPending || existing.isAccepted)) {
      throw const CaregiverLinkException(CaregiverLinkError.alreadyLinked);
    }
    final link = CaregiverLink(
      elderlyUserId: elderlyUserId,
      elderlyName: elderlyName,
      caregiverUserId: caregiverUserId,
      caregiverName: account['name'] as String? ?? caregiverEmail,
      caregiverEmail: FirebaseAuthService.normaliseEmail(caregiverEmail),
      trustedContactId: contact.contactId,
      relationshipType: contact.relationshipLabel,
      status: CaregiverLinkStatus.pending,
      createdAt: _clock(),
    );
    await _save(link);
    return link;
  }

  /// The caregiver accepts or rejects a pending invitation (FR4.14).
  Future<void> respond(CaregiverLink link, {required bool accept}) => _save(
    link.copyWith(
      status: accept
          ? CaregiverLinkStatus.accepted
          : CaregiverLinkStatus.rejected,
      acceptedAt: accept ? _clock() : null,
    ),
  );

  /// The elderly user revokes a link (FR4.16); no new alerts are sent.
  Future<void> revoke(CaregiverLink link) => _save(
    link.copyWith(status: CaregiverLinkStatus.revoked, revokedAt: _clock()),
  );

  Future<void> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
  }) => _save(
    link.copyWith(
      emergencyAlertEnabled: emergencyAlerts,
      safeZoneAlertEnabled: safeZoneAlerts,
    ),
  );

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
