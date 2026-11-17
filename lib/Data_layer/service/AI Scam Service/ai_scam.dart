import '../../../External_services/Gemini/gemini.dart';

/// Gemini's view of some messages, as plain values (the repository turns
/// them into a risk level and a scam kind).
class AiScamVerdict {
  const AiScamVerdict({
    required this.probability,
    required this.riskLevel,
    required this.scamType,
    required this.reasons,
    required this.flaggedMessages,
  });

  /// 0 - 100.
  final int probability;

  /// `LOW`, `MEDIUM` or `HIGH`.
  final String riskLevel;

  /// One of [AiScamService.scamTypes], or `NONE` / `OTHER`.
  final String scamType;

  /// Short reasons in the user's language, for an older reader.
  final List<String> reasons;

  /// 1-based numbers of the messages that look like a scam.
  final List<int> flaggedMessages;
}

/// Scam checking with Gemini: the messages, numbered, go to the model with
/// what to look for (the scams most reported in Malaysia), and a structured
/// verdict comes back. Used for higher accuracy than the on-device rules,
/// which remain the fallback when Gemini cannot be reached.
class AiScamService {
  AiScamService(this._gemini);

  final GeminiExternal _gemini;

  /// The scam kinds the model may name (the same codes as `ScamType`).
  static const List<String> scamTypes = [
    'OFFICER_IMPERSONATION',
    'BANK_ACCOUNT',
    'PARCEL',
    'INVESTMENT',
    'JOB',
    'LOVE',
    'PRIZE',
    'FAMILY_EMERGENCY',
  ];

  /// At most this many of the newest messages are sent.
  static const int maxMessages = 30;

  bool get isAvailable => _gemini.isConfigured;

  static const String _system = '''
You protect an elderly person in Malaysia from scams. You receive messages
they RECEIVED (in English, Bahasa Melayu, Chinese or a mix), oldest first,
numbered [1], [2] ... Judge how likely it is that the sender is scamming
them.

Look for: requests for OTP, TAC, PIN, passwords or IC details; requests to
transfer, pay a fee or "bank in"; urgency or threats (police, court,
warrant, LHDN, Bank Negara, "account blocked"); fake bank or e-wallet
warnings; parcels held at customs; prizes or lucky draws that need a fee;
investments with guaranteed returns, crypto or gold; easy part-time jobs;
a new online friend or lover who soon needs money; "family emergency"
messages (new number, accident, hospital, "don't tell anyone"); links to
log in or verify; and a chat that is friendly at first and asks for money
or codes later. A family member or caregiver can be impersonated or have a
stolen account, so a familiar name does not make a request for money or
codes safe.

Ordinary family conversation (meals, health, visits, greetings) is LOW.

Rules:
- scamProbability: 0-100, your honest estimate.
- riskLevel: LOW below 30, MEDIUM 30-69, HIGH 70 and above.
- scamType: the closest kind, NONE when riskLevel is LOW, OTHER when none
  fits.
- reasons: 1 to 4 short sentences an elderly person understands, in the
  requested language, about these messages (no general advice).
- flaggedMessages: the numbers of the messages that raised the risk
  (empty when LOW).''';

  static const Map<String, Object?> _schema = {
    'type': 'OBJECT',
    'properties': {
      'scamProbability': {'type': 'INTEGER'},
      'riskLevel': {
        'type': 'STRING',
        'enum': ['LOW', 'MEDIUM', 'HIGH'],
      },
      'scamType': {
        'type': 'STRING',
        'enum': ['NONE', ...scamTypes, 'OTHER'],
      },
      'reasons': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'flaggedMessages': {
        'type': 'ARRAY',
        'items': {'type': 'INTEGER'},
      },
    },
    'required': [
      'scamProbability',
      'riskLevel',
      'scamType',
      'reasons',
      'flaggedMessages',
    ],
  };

  /// Gemini's verdict on [messages] (oldest first) from [sender], with the
  /// reasons in [languageCode] (`en` or `ms`); `null` when Gemini is not
  /// set up or cannot be reached, so the caller uses the on-device rules.
  Future<AiScamVerdict?> check({
    required List<String> messages,
    String? sender,
    required String languageCode,
  }) async {
    final recent = messages.where((m) => m.trim().isNotEmpty).toList();
    if (!isAvailable || recent.isEmpty) return null;
    final sent = recent.length > maxMessages
        ? recent.sublist(recent.length - maxMessages)
        : recent;
    final language = languageCode == 'ms' ? 'Bahasa Melayu' : 'English';
    final prompt = StringBuffer()
      ..writeln('Write the reasons in $language.')
      ..writeln(
        sender == null || sender.trim().isEmpty
            ? 'Sender: unknown.'
            : 'Sender: "${sender.trim()}".',
      )
      ..writeln('Messages:');
    for (final (i, m) in sent.indexed) {
      prompt.writeln('[${i + 1}] ${m.trim()}');
    }
    try {
      final json = await _gemini.generateJson(
        system: _system,
        prompt: prompt.toString(),
        schema: _schema,
      );
      // Numbers refer to [sent]; shift them to [recent] (both oldest first).
      final offset = recent.length - sent.length;
      return AiScamVerdict(
        probability: ((json['scamProbability'] as num?) ?? 0).round().clamp(
          0,
          100,
        ),
        riskLevel: json['riskLevel'] as String? ?? 'LOW',
        scamType: json['scamType'] as String? ?? 'NONE',
        reasons: [
          for (final r in (json['reasons'] as List? ?? const []))
            if ('$r'.trim().isNotEmpty) '$r'.trim(),
        ].take(4).toList(),
        flaggedMessages: [
          for (final n in (json['flaggedMessages'] as List? ?? const []))
            if (n is num && n >= 1 && n <= sent.length) n.toInt() + offset,
        ],
      );
    } on GeminiException {
      return null;
    }
  }
}
