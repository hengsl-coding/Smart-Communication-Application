enum CaregiverLinkStatus { pending, accepted, rejected, revoked }

/// `CaregiverLink` entity (Chapter 4, Table 4.2.2.1): connects an elderly
/// user, a registered caregiver or family-member account and one of the
/// elderly user's trusted contacts. Only an accepted link with the matching
/// alert preference receives safety alerts.
///
/// The caregiver sends the request with their phone number and how they
/// are related; the elderly user approves it, which adds (or reuses) the
/// trusted contact, so [trustedContactId] is empty while pending. On
/// approval the elderly user may share their own number, so the caregiver
/// can call them.
///
/// The id is `{elderlyUserId}_{caregiverUserId}`, so a pair has one link
/// whose status changes over time, and security rules can find it directly.
///
/// A link of kind [friendKind] connects two elderly users instead: the one
/// who sent the friend request is in the caregiver fields, the one asked
/// in the elderly fields. Friends can chat and call in PulseChat, but get
/// none of a caregiver's alerts or sharing (all off; security rules keep
/// them off).
class CaregiverLink {
  const CaregiverLink({
    required this.elderlyUserId,
    required this.elderlyName,
    required this.caregiverUserId,
    required this.caregiverName,
    required this.caregiverEmail,
    this.caregiverPhone = '',
    this.elderlyPhone = '',
    required this.trustedContactId,
    required this.relationshipType,
    required this.status,
    required this.createdAt,
    this.emergencyAlertEnabled = true,
    this.safeZoneAlertEnabled = true,
    this.wellbeingSharingEnabled = false,
    this.isBackup = false,
    this.acceptedAt,
    this.revokedAt,
    this.accountDeletedBy = '',
    this.invitedBy = '',
    this.kind = caregiverKind,
  });

  static const String caregiverKind = 'caregiver';
  static const String friendKind = 'friend';

  /// [caregiverKind] or [friendKind].
  final String kind;

  /// Two elderly users who are friends (chat and calls only).
  bool get isFriend => kind == friendKind;

  /// The other person of this link, seen by [myUserId].
  String otherUserId(String myUserId) =>
      myUserId == elderlyUserId ? caregiverUserId : elderlyUserId;
  String otherName(String myUserId) =>
      myUserId == elderlyUserId ? caregiverName : elderlyName;
  String otherPhone(String myUserId) =>
      myUserId == elderlyUserId ? caregiverPhone : elderlyPhone;

  /// A friend request [myUserId] received and has not answered.
  bool isFriendRequestFor(String myUserId) =>
      isFriend && isPending && elderlyUserId == myUserId;

  /// Of the accepted [links] tied to [contactId], the caregiver the
  /// contact belongs to: the one with the contact's [contactName], or
  /// else the one linked first. Two caregiver accounts can share a phone
  /// number (and so, before this was handled, one contact).
  static CaregiverLink? ownerOf(
    String contactId,
    String contactName,
    Iterable<CaregiverLink> links,
  ) {
    final candidates = [
      for (final l in links)
        if (l.isAccepted && l.trustedContactId == contactId) l,
    ];
    if (candidates.isEmpty) return null;
    final name = contactName.trim().toLowerCase();
    final named = candidates
        .where((l) => l.caregiverName.trim().toLowerCase() == name)
        .firstOrNull;
    if (named != null) return named;
    candidates.sort(
      (a, b) => (a.acceptedAt ?? DateTime(9999)).compareTo(
        b.acceptedAt ?? DateTime(9999),
      ),
    );
    return candidates.first;
  }

  static String idFor(String elderlyUserId, String caregiverUserId) =>
      '${elderlyUserId}_$caregiverUserId';

  final String elderlyUserId;
  final String elderlyName;
  final String caregiverUserId;
  final String caregiverName;
  final String caregiverEmail;

  /// Normalised E.164 number the caregiver gave with their request.
  final String caregiverPhone;

  /// Normalised E.164 number the elderly user shared when approving; empty
  /// if they did not share one.
  final String elderlyPhone;
  final String trustedContactId;
  final String relationshipType;
  final CaregiverLinkStatus status;
  final bool emergencyAlertEnabled;
  final bool safeZoneAlertEnabled;

  /// The elderly user lets this caregiver see their well-being summary
  /// (moods without text, reminders, last app use). Off until they agree.
  final bool wellbeingSharingEnabled;

  /// A backup caregiver is not alerted straight away: only when nobody
  /// has acknowledged an SOS or fall within the escalation time (or when
  /// every linked caregiver is a backup).
  final bool isBackup;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? revokedAt;

  /// The elderly user's id when they invited the caregiver (from their
  /// contacts) rather than the caregiver asking; empty for a request.
  final String invitedBy;

  /// Waiting for the caregiver to accept the elderly user's invitation.
  bool get isInvitation =>
      isPending && invitedBy.isNotEmpty && invitedBy == elderlyUserId;

  /// Waiting for the elderly user to approve the caregiver's request.
  bool get isRequest => isPending && !isInvitation;

  /// Who ended the link by deleting their account (their user id), so the
  /// other person is told; empty otherwise.
  final String accountDeletedBy;

  /// The elderly user deleted their account (shown to the caregiver).
  bool get elderlyDeletedAccount =>
      isRevoked &&
      accountDeletedBy.isNotEmpty &&
      accountDeletedBy == elderlyUserId;

  /// The caregiver deleted their account (shown in the elderly user's
  /// contacts).
  bool get caregiverDeletedAccount =>
      isRevoked &&
      accountDeletedBy.isNotEmpty &&
      accountDeletedBy == caregiverUserId;

  String get linkId => idFor(elderlyUserId, caregiverUserId);
  bool get isAccepted => status == CaregiverLinkStatus.accepted;
  bool get isPending => status == CaregiverLinkStatus.pending;
  bool get isRevoked => status == CaregiverLinkStatus.revoked;

  CaregiverLink copyWith({
    CaregiverLinkStatus? status,
    bool? emergencyAlertEnabled,
    bool? safeZoneAlertEnabled,
    bool? wellbeingSharingEnabled,
    bool? isBackup,
    String? trustedContactId,
    String? relationshipType,
    String? elderlyPhone,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? revokedAt,
    String? accountDeletedBy,
    String? invitedBy,
  }) => CaregiverLink(
    elderlyUserId: elderlyUserId,
    elderlyName: elderlyName,
    caregiverUserId: caregiverUserId,
    caregiverName: caregiverName,
    caregiverEmail: caregiverEmail,
    caregiverPhone: caregiverPhone,
    elderlyPhone: elderlyPhone ?? this.elderlyPhone,
    trustedContactId: trustedContactId ?? this.trustedContactId,
    relationshipType: relationshipType ?? this.relationshipType,
    status: status ?? this.status,
    emergencyAlertEnabled: emergencyAlertEnabled ?? this.emergencyAlertEnabled,
    safeZoneAlertEnabled: safeZoneAlertEnabled ?? this.safeZoneAlertEnabled,
    wellbeingSharingEnabled:
        wellbeingSharingEnabled ?? this.wellbeingSharingEnabled,
    isBackup: isBackup ?? this.isBackup,
    createdAt: createdAt ?? this.createdAt,
    acceptedAt: acceptedAt ?? this.acceptedAt,
    revokedAt: revokedAt ?? this.revokedAt,
    accountDeletedBy: accountDeletedBy ?? this.accountDeletedBy,
    invitedBy: invitedBy ?? this.invitedBy,
    kind: kind,
  );

  Map<String, dynamic> toMap() => {
    'linkId': linkId,
    'elderlyUserId': elderlyUserId,
    'elderlyName': elderlyName,
    'caregiverUserId': caregiverUserId,
    'caregiverName': caregiverName,
    'caregiverEmail': caregiverEmail,
    'caregiverPhone': caregiverPhone,
    'elderlyPhone': elderlyPhone,
    'trustedContactId': trustedContactId,
    'relationshipType': relationshipType,
    'status': status.name,
    'emergencyAlertEnabled': emergencyAlertEnabled,
    'safeZoneAlertEnabled': safeZoneAlertEnabled,
    'wellbeingSharingEnabled': wellbeingSharingEnabled,
    // Written only when set, so older links stay unchanged.
    if (isBackup) 'isBackup': true,
    'createdAt': createdAt.toIso8601String(),
    'acceptedAt': acceptedAt?.toIso8601String(),
    'revokedAt': revokedAt?.toIso8601String(),
    'accountDeletedBy': accountDeletedBy,
    'invitedBy': invitedBy,
    // Written only for friends, so caregiver links stay unchanged.
    if (isFriend) 'kind': friendKind,
  };

  factory CaregiverLink.fromMap(Map<String, dynamic> map) => CaregiverLink(
    elderlyUserId: map['elderlyUserId'] as String,
    elderlyName: map['elderlyName'] as String? ?? '',
    caregiverUserId: map['caregiverUserId'] as String,
    caregiverName: map['caregiverName'] as String? ?? '',
    caregiverEmail: map['caregiverEmail'] as String? ?? '',
    caregiverPhone: map['caregiverPhone'] as String? ?? '',
    elderlyPhone: map['elderlyPhone'] as String? ?? '',
    trustedContactId: map['trustedContactId'] as String? ?? '',
    relationshipType: map['relationshipType'] as String? ?? '',
    status: CaregiverLinkStatus.values.byName(map['status'] as String),
    emergencyAlertEnabled: map['emergencyAlertEnabled'] as bool? ?? true,
    safeZoneAlertEnabled: map['safeZoneAlertEnabled'] as bool? ?? true,
    wellbeingSharingEnabled: map['wellbeingSharingEnabled'] as bool? ?? false,
    isBackup: map['isBackup'] as bool? ?? false,
    createdAt: DateTime.parse(map['createdAt'] as String),
    acceptedAt: _date(map['acceptedAt']),
    revokedAt: _date(map['revokedAt']),
    accountDeletedBy: map['accountDeletedBy'] as String? ?? '',
    invitedBy: map['invitedBy'] as String? ?? '',
    kind: map['kind'] == friendKind ? friendKind : caregiverKind,
  );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);
}
