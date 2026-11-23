/// Text-to-Speech speeds offered to elderly users. 0.5 is the Android
/// engine's normal rate.
enum SpeechRate {
  slow(0.35),
  normal(0.5),
  fast(0.65);

  const SpeechRate(this.engineRate);

  final double engineRate;
}

/// App text size on top of the phone's own font size (Figure 4.5.6).
enum TextSizePreference {
  standard(1.0),
  large(1.15),
  extraLarge(1.3);

  const TextSizePreference(this.factor);

  final double factor;
}

/// For the Health tab's suggested goals.
enum Sex { male, female }

/// Shared `UserProfile` entity (Chapter 4, Table 4.2.5.1, `user_profiles`).
///
/// User Profile Management (Heng Siang Lun, UC-05, FR5.1 – FR5.6) owns the
/// profile: name used by the chatbot, accessibility, chatbot and scam-warning
/// preferences and favourite commands. The Voice Assistance module (Siah
/// Soon Kang) reads and updates the speech preferences.
class UserProfile {
  const UserProfile({
    required this.userId,
    this.speechRate = SpeechRate.normal,
    this.automaticReadingEnabled = true,
    this.preferredName,
    this.textSize = TextSizePreference.standard,
    this.highContrast = false,
    this.chatbotRepliesAloud = true,
    this.scamWarningsAloud = true,
    this.scamSuggestCaregiver = true,
    this.commonCommands = const [],
    this.heightCm,
    this.sex,
    this.assistantActs = true,
  });

  final String userId;
  final SpeechRate speechRate;

  /// Speak reminders and safety information automatically (FR5.13).
  final bool automaticReadingEnabled;

  /// How the chatbot addresses the user, e.g. "Uncle Kow" (FR3.5).
  final String? preferredName;

  final TextSizePreference textSize;
  final bool highContrast;

  /// Read chatbot replies aloud.
  final bool chatbotRepliesAloud;

  /// Speak scam warnings through Voice Assistance (FR4.11).
  final bool scamWarningsAloud;

  /// Suggest calling a trusted contact when a high scam risk is found.
  final bool scamSuggestCaregiver;

  /// Favourite voice commands shown as quick buttons (FR5.2).
  final List<String> commonCommands;

  static const int maxCommonCommands = 6;

  /// "My health details" (with the account's age): fits the Health tab's
  /// tips and suggested goals to the person.
  final int? heightCm;
  final Sex? sex;

  /// The caregiver's AI Assistant carries out clear requests ("call Soon",
  /// "open Soon's report"); off: it only shows buttons.
  final bool assistantActs;

  UserProfile copyWith({
    SpeechRate? speechRate,
    bool? automaticReadingEnabled,
    String? preferredName,
    bool clearPreferredName = false,
    TextSizePreference? textSize,
    bool? highContrast,
    bool? chatbotRepliesAloud,
    bool? scamWarningsAloud,
    bool? scamSuggestCaregiver,
    List<String>? commonCommands,
    int? heightCm,
    bool clearHeight = false,
    Sex? sex,
    bool clearSex = false,
    bool? assistantActs,
  }) => UserProfile(
    userId: userId,
    speechRate: speechRate ?? this.speechRate,
    automaticReadingEnabled:
        automaticReadingEnabled ?? this.automaticReadingEnabled,
    preferredName: clearPreferredName
        ? null
        : preferredName ?? this.preferredName,
    textSize: textSize ?? this.textSize,
    highContrast: highContrast ?? this.highContrast,
    chatbotRepliesAloud: chatbotRepliesAloud ?? this.chatbotRepliesAloud,
    scamWarningsAloud: scamWarningsAloud ?? this.scamWarningsAloud,
    scamSuggestCaregiver: scamSuggestCaregiver ?? this.scamSuggestCaregiver,
    commonCommands: commonCommands ?? this.commonCommands,
    heightCm: clearHeight ? null : heightCm ?? this.heightCm,
    sex: clearSex ? null : sex ?? this.sex,
    assistantActs: assistantActs ?? this.assistantActs,
  );

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'speechRate': speechRate.name,
    'automaticReadingEnabled': automaticReadingEnabled,
    'preferredName': preferredName,
    'textSize': textSize.name,
    'highContrast': highContrast,
    'chatbotRepliesAloud': chatbotRepliesAloud,
    'scamWarningsAloud': scamWarningsAloud,
    'scamSuggestCaregiver': scamSuggestCaregiver,
    'commonCommands': commonCommands,
    'heightCm': heightCm,
    'sex': sex?.name,
    'assistantActs': assistantActs,
  };

  /// Older profiles only stored the speech fields; the rest default.
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return UserProfile(
      userId: map['userId'] as String,
      speechRate: byName(
        SpeechRate.values,
        map['speechRate'],
        SpeechRate.normal,
      ),
      automaticReadingEnabled: map['automaticReadingEnabled'] as bool? ?? true,
      preferredName: map['preferredName'] as String?,
      textSize: byName(
        TextSizePreference.values,
        map['textSize'],
        TextSizePreference.standard,
      ),
      highContrast: map['highContrast'] as bool? ?? false,
      chatbotRepliesAloud: map['chatbotRepliesAloud'] as bool? ?? true,
      scamWarningsAloud: map['scamWarningsAloud'] as bool? ?? true,
      scamSuggestCaregiver: map['scamSuggestCaregiver'] as bool? ?? true,
      commonCommands: [
        for (final c in (map['commonCommands'] as List?) ?? const []) '$c',
      ],
      heightCm: (map['heightCm'] as num?)?.toInt(),
      sex: Sex.values.asNameMap()[map['sex']],
      assistantActs: map['assistantActs'] as bool? ?? true,
    );
  }
}
