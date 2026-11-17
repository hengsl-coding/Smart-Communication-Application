import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Firebase Auth Service/firebase_auth_service.dart';
import 'caregiver_link_model.dart';

enum CaregiverLinkError {
  /// No registered account uses that email.
  accountNotFound,

  /// The account is not an elderly user's account.
  notElderlyAccount,

  /// The caregiver entered their own email.
  ownAccount,

  /// A pending or accepted link already exists.
  alreadyLinked,

  /// The request could not be sent or answered (e.g. no internet).
  unavailable,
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

  /// Link requests and links of an elderly user, newest first.
  Stream<List<CaregiverLink>> watchForElderly(String elderlyUserId) =>
      _watch('elderlyUserId', elderlyUserId);

  /// Requests sent and links of a caregiver account, newest first.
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

  /// The elderly user revokes a link (FR4.16); no new alerts are sent.
  Future<void> revoke(CaregiverLink link) => _save(
    link.copyWith(status: CaregiverLinkStatus.revoked, revokedAt: _clock()),
  );

  Future<void> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
    bool? wellbeingSharing,
    bool? backup,
  }) => _save(
    link.copyWith(
      emergencyAlertEnabled: emergencyAlerts,
      safeZoneAlertEnabled: safeZoneAlerts,
      wellbeingSharingEnabled: wellbeingSharing,
      isBackup: backup,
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
