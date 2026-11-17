import 'dart:convert';

import '../../service/Local Database Service/local_database.dart';

/// The elderly user's emergency medical card: what paramedics or a doctor
/// need to know at once. Kept on the phone; shown from the SOS screen and,
/// during an emergency, on the lock screen.
class MedicalCard {
  const MedicalCard({
    this.bloodType = '',
    this.allergies = '',
    this.conditions = '',
    this.medicines = '',
    this.notes = '',
    this.updatedAt,
  });

  factory MedicalCard.fromMap(Map<String, dynamic> map) => MedicalCard(
    bloodType: map['bloodType'] as String? ?? '',
    allergies: map['allergies'] as String? ?? '',
    conditions: map['conditions'] as String? ?? '',
    medicines: map['medicines'] as String? ?? '',
    notes: map['notes'] as String? ?? '',
    updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? ''),
  );

  /// The blood types offered (empty: not known).
  static const List<String> bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  final String bloodType;
  final String allergies;

  /// Illnesses and conditions (e.g. diabetes, heart disease).
  final String conditions;
  final String medicines;

  /// Anything else for paramedics (e.g. "uses a pacemaker").
  final String notes;
  final DateTime? updatedAt;

  bool get isEmpty =>
      bloodType.isEmpty &&
      allergies.trim().isEmpty &&
      conditions.trim().isEmpty &&
      medicines.trim().isEmpty &&
      notes.trim().isEmpty;

  Map<String, dynamic> toMap() => {
    'bloodType': bloodType,
    'allergies': allergies.trim(),
    'conditions': conditions.trim(),
    'medicines': medicines.trim(),
    'notes': notes.trim(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}

/// Stores the medical card per user on this phone.
class MedicalCardRepository {
  MedicalCardRepository(this.localDatabaseService);

  final LocalDatabaseService localDatabaseService;

  static String _key(String userId) => 'medical_card_$userId';

  MedicalCard cardFor(String userId) {
    final raw = localDatabaseService.getValue(_key(userId));
    if (raw == null) return const MedicalCard();
    try {
      return MedicalCard.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const MedicalCard();
    }
  }

  Future<void> save(String userId, MedicalCard card) =>
      localDatabaseService.setValue(_key(userId), jsonEncode(card.toMap()));
}
