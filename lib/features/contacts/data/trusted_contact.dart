/// `TrustedContact` entity (Chapter 4, Table 4.2.2.1). Stored at
/// `users/{elderlyUserId}/trusted_contacts/{contactId}` once Firestore is used.
///
/// A phone-only contact can be called through the dialler but cannot receive
/// FCM safety alerts until it is linked to an Accepted caregiver account.
class TrustedContact {
  const TrustedContact({
    required this.contactId,
    required this.elderlyUserId,
    required this.name,
    required this.relationshipLabel,
    required this.phoneNumber,
    required this.isEmergencyContact,
    required this.isPrimary,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  final String contactId;
  final String elderlyUserId;
  final String name;
  final String relationshipLabel;

  /// Normalised E.164 number, e.g. `+60123456789`.
  final String phoneNumber;
  final bool isEmergencyContact;
  final bool isPrimary;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrustedContact copyWith({
    String? name,
    String? relationshipLabel,
    String? phoneNumber,
    bool? isEmergencyContact,
    bool? isPrimary,
    bool? isActive,
    DateTime? updatedAt,
  }) =>
      TrustedContact(
        contactId: contactId,
        elderlyUserId: elderlyUserId,
        name: name ?? this.name,
        relationshipLabel: relationshipLabel ?? this.relationshipLabel,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        isEmergencyContact: isEmergencyContact ?? this.isEmergencyContact,
        isPrimary: isPrimary ?? this.isPrimary,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toMap() => {
        'contactId': contactId,
        'elderlyUserId': elderlyUserId,
        'name': name,
        'relationshipLabel': relationshipLabel,
        'phoneNumber': phoneNumber,
        'isEmergencyContact': isEmergencyContact,
        'isPrimary': isPrimary,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TrustedContact.fromMap(Map<String, dynamic> map) => TrustedContact(
        contactId: map['contactId'] as String,
        elderlyUserId: map['elderlyUserId'] as String,
        name: map['name'] as String,
        relationshipLabel: map['relationshipLabel'] as String,
        phoneNumber: map['phoneNumber'] as String,
        isEmergencyContact: map['isEmergencyContact'] as bool,
        isPrimary: map['isPrimary'] as bool,
        isActive: map['isActive'] as bool? ?? true,
        createdAt: DateTime.parse(map['createdAt'] as String),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
      );
}
