/// Text-to-Speech speeds offered to elderly users. 0.5 is the Android
/// engine's normal rate.
enum SpeechRate {
  slow(0.35),
  normal(0.5),
  fast(0.65);

  const SpeechRate(this.engineRate);

  final double engineRate;
}

/// Voice-related fields of the shared `UserProfile` entity (Chapter 4).
///
/// User Profile Management belongs to Heng Siang Lun's subsystem; this
/// subsystem only reads and updates the voice preferences it needs.
class UserProfile {
  const UserProfile({
    required this.userId,
    this.speechRate = SpeechRate.normal,
    this.automaticReadingEnabled = true,
  });

  final String userId;
  final SpeechRate speechRate;

  /// Speak reminders and safety information automatically (FR5.13).
  final bool automaticReadingEnabled;

  UserProfile copyWith({
    SpeechRate? speechRate,
    bool? automaticReadingEnabled,
  }) => UserProfile(
    userId: userId,
    speechRate: speechRate ?? this.speechRate,
    automaticReadingEnabled:
        automaticReadingEnabled ?? this.automaticReadingEnabled,
  );

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'speechRate': speechRate.name,
    'automaticReadingEnabled': automaticReadingEnabled,
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    userId: map['userId'] as String,
    speechRate: SpeechRate.values.byName(map['speechRate'] as String),
    automaticReadingEnabled: map['automaticReadingEnabled'] as bool,
  );
}
