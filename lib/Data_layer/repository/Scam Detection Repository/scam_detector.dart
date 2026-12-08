import '../../service/Text Preprocessing Service/text_preprocessing.dart';

/// What was submitted for checking (FR04_1).
enum ScamSourceType {
  message('MESSAGE'),
  caller('CALLER'),
  screenshot('SCREENSHOT'),

  /// A whole conversation in the app's chats, checked as one.
  chat('CHAT');

  const ScamSourceType(this.code);

  final String code;
}

enum ScamRiskLevel {
  low('LOW_RISK'),
  medium('MEDIUM_RISK'),
  high('HIGH_RISK');

  const ScamRiskLevel(this.code);

  final String code;
}

/// One kind of scam sign (FR04_5). [weight] is added to the risk score
/// once, however many of its words appear.
enum ScamIndicator {
  sensitiveDetails('OTP_OR_PASSWORD', 4),
  moneyRequest('MONEY_REQUEST', 3),
  personalInfo('PERSONAL_INFORMATION', 2),
  urgencyOrThreat('URGENT_OR_THREAT', 2),
  prizeOrReward('PRIZE_OR_REWARD', 2),

  /// Loans, investments, jobs and other easy-money offers.
  loanOrInvestment('LOAN_OR_INVESTMENT', 2),
  impersonation('IMPERSONATION', 1),
  verifyOrClick('VERIFY_OR_CLICK', 1),
  link('SUSPICIOUS_LINK', 2),
  shortOrOddLink('SHORTENED_OR_UNUSUAL_LINK', 1),
  unknownNumber('UNKNOWN_PHONE_NUMBER', 1),
  unknownSender('UNKNOWN_SENDER', 1),
  foreignNumber('FOREIGN_NUMBER', 2),
  hiddenNumber('HIDDEN_NUMBER', 2),

  /// The user blocked this sender after an earlier check.
  blockedSender('BLOCKED_SENDER', 6),

  /// Conversations: harmless messages first, then a request for money,
  /// codes or a link (how many scams build trust before they ask).
  trustThenAsk('TRUST_THEN_ASK', 2),

  /// Conversations: money, codes or pressure asked for more than once.
  repeatedPressure('REPEATED_PRESSURE', 1);

  const ScamIndicator(this.code, this.weight);

  final String code;
  final int weight;
}

/// The kinds of scam reported most in Malaysia (NSRC / PDRM categories),
/// recognised from their typical words in English and Bahasa Melayu.
enum ScamType {
  /// "Macau scam": a caller posing as the police, court, LHDN or Bank
  /// Negara says the user is in trouble and must move money.
  officerImpersonation('OFFICER_IMPERSONATION'),

  /// The bank or an e-wallet "blocks" the account until it is verified.
  bankAccount('BANK_ACCOUNT'),

  /// A parcel held by the courier or customs until a fee is paid.
  parcel('PARCEL'),

  /// Guaranteed profits: shares, crypto, forex, gold.
  investment('INVESTMENT'),

  /// Easy part-time work that later needs a deposit.
  job('JOB'),

  /// A new online friend or lover who soon needs money.
  love('LOVE'),

  /// A prize or lucky draw that needs a fee to claim.
  prize('PRIZE'),

  /// "It's me, I have a new number / I'm in trouble, send money".
  familyEmergency('FAMILY_EMERGENCY');

  const ScamType(this.code);

  final String code;
}

/// One received message of a conversation, for
/// [ScamDetector.analyseConversation].
typedef ConversationLine = ({String text, DateTime sentAt});

/// The result of one check.
class ScamAnalysis {
  const ScamAnalysis({
    required this.sourceType,
    required this.indicators,
    required this.matchedWords,
    required this.riskScore,
    required this.riskLevel,
    required this.senderIsTrusted,
    this.trustedSenderName,
    this.scamType,
    this.flaggedMessages = const [],
    this.numbersToCheck = const [],
    this.aiProbability,
    this.aiReasons = const [],
  });

  final ScamSourceType sourceType;
  final List<ScamIndicator> indicators;

  /// The words and links that triggered the indicators (for the reasons).
  final List<String> matchedWords;
  final int riskScore;
  final ScamRiskLevel riskLevel;
  final bool senderIsTrusted;
  final String? trustedSenderName;

  /// The kind of scam it looks like (only when the risk is not Low).
  final ScamType? scamType;

  /// Conversations: the messages that raised the risk, oldest first (at
  /// most three).
  final List<String> flaggedMessages;

  /// Bank account and phone numbers in the text, digits only, to look up
  /// on the police's Semak Mule list of numbers reported in scams.
  final List<String> numbersToCheck;

  /// Gemini's scam chance (0 - 100) when it checked these messages.
  final int? aiProbability;

  /// Gemini's reasons, in the user's language.
  final List<String> aiReasons;

  /// Whether Gemini checked it (otherwise only the on-device rules).
  bool get checkedByAi => aiProbability != null;

  /// This analysis with Gemini's verdict applied.
  ScamAnalysis withAi({
    required ScamRiskLevel riskLevel,
    required int probability,
    required ScamType? scamType,
    required List<String> reasons,
    required List<String> flaggedMessages,
  }) => ScamAnalysis(
    sourceType: sourceType,
    indicators: indicators,
    matchedWords: matchedWords,
    riskScore: riskScore,
    riskLevel: riskLevel,
    senderIsTrusted: senderIsTrusted,
    trustedSenderName: trustedSenderName,
    scamType: scamType,
    flaggedMessages: flaggedMessages,
    numbersToCheck: numbersToCheck,
    aiProbability: probability,
    aiReasons: reasons,
  );

  /// The strongest sign, stored as `matchedCategory`.
  /// The risk score on a 0 – 100 scale for display (a score of
  /// [ScamDetector.fullScale] or more shows as 100).
  int get riskPercent =>
      aiProbability ??
      (riskScore * 100 / ScamDetector.fullScale).round().clamp(0, 100);

  ScamIndicator? get mainIndicator => indicators.isEmpty
      ? null
      : (indicators.toList()..sort((a, b) => b.weight - a.weight)).first;
}

/// Thrown when there is not enough to analyse (E3, M6).
class InsufficientContentException implements Exception {
  const InsufficientContentException();
}

/// A trusted contact as the detector needs it.
typedef TrustedSender = ({String name, String phoneNumber});

/// Rule-based scam risk scoring (Heng Siang Lun, Chapter 3 §3.1.3
/// algorithm 5, UC-04, FR04_1 – FR04_8): keyword groups in English and
/// Bahasa Melayu, links, phone numbers and the sender, each adding to a risk
/// score that is classified Low / Medium / High.
///
/// A trusted sender lowers the score, but a request for an OTP, password or
/// money still warns: scammers can copy a family member's name.
class ScamDetector {
  ScamDetector({TextPreprocessingService? preprocessing})
    : _preprocessing = preprocessing ?? TextPreprocessingService();

  final TextPreprocessingService _preprocessing;

  /// Score at or above which the risk is Medium / High (FR04_7).
  static const int mediumThreshold = 3;
  static const int highThreshold = 6;

  static const Map<ScamIndicator, List<String>> keywords = {
    ScamIndicator.sensitiveDetails: [
      'otp',
      'tac',
      'pin',
      'password',
      'passcode',
      'verification code',
      'security code',
      'one time password',
      'ic number',
      'mykad',
      'card number',
      'cvv',
      'bank account number',
      'account number',
      'login details',
      'username',
      'kata laluan',
      'kod pengesahan',
      'kod keselamatan',
      'nombor kad pengenalan',
      'nombor akaun',
      'nombor kad',
      'butiran log masuk',
    ],
    ScamIndicator.moneyRequest: [
      'transfer',
      'bank in',
      'banking in',
      'pay',
      'payment',
      'deposit',
      'send money',
      'processing fee',
      'admin fee',
      'fee',
      'top up',
      'gift card',
      'lend me',
      'borrow',
      'pindahkan',
      'pinjamkan',
      'pindah wang',
      'bayar',
      'bayaran',
      'deposit',
      'yuran',
      'denda',
      'hantar wang',
      'masukkan wang',
      'duit',
    ],
    ScamIndicator.personalInfo: [
      'full name',
      'address',
      'date of birth',
      'personal details',
      'personal information',
      'nama penuh',
      'alamat',
      'tarikh lahir',
      'maklumat peribadi',
    ],
    ScamIndicator.urgencyOrThreat: [
      'urgent',
      'urgently',
      'immediately',
      'right now',
      'act now',
      'within 24 hours',
      'today only',
      'last chance',
      'account blocked',
      'account suspended',
      'account frozen',
      'blocked',
      'suspended',
      'frozen',
      'arrest',
      'warrant',
      'police',
      'court',
      'legal action',
      'money laundering',
      'segera',
      'sekarang juga',
      'dalam masa 24 jam',
      'disekat',
      'digantung',
      'dibekukan',
      'tangkap',
      'waran',
      'polis',
      'mahkamah',
      'tindakan undang undang',
      'pengubahan wang haram',
    ],
    ScamIndicator.prizeOrReward: [
      'prize',
      'winner',
      'you won',
      'you have won',
      'congratulations',
      'lucky draw',
      'reward',
      'free gift',
      'cash prize',
      'claim',
      'hadiah',
      'menang',
      'tahniah',
      'cabutan bertuah',
      'ganjaran',
      'tuntut',
    ],
    ScamIndicator.loanOrInvestment: [
      'loan',
      'investment',
      'invest',
      'guaranteed return',
      'high return',
      'profit',
      'crypto',
      'bitcoin',
      'forex',
      'earn',
      'work from home',
      'working from home',
      'part time job',
      'commission',
      'kerja dari rumah',
      'kerja sambilan',
      'komisen',
      'pinjaman',
      'pelaburan',
      'pulangan',
      'keuntungan',
      'untung',
    ],
    ScamIndicator.impersonation: [
      'bank',
      'maybank',
      'cimb',
      'public bank',
      'rhb',
      'bank negara',
      'bnm',
      'lhdn',
      'kwsp',
      'epf',
      'pos laju',
      'poslaju',
      'parcel',
      'courier',
      'customs',
      'tnb',
      'unifi',
      'kastam',
      'bungkusan',
      'kurier',
      'pegawai',
      'pdrm',
      'inspector',
      'inspektor',
    ],
    ScamIndicator.verifyOrClick: [
      'click',
      'click link',
      'click here',
      'tap the link',
      'verify',
      'verify account',
      'verify your account',
      'update your details',
      'confirm your details',
      'login',
      'log in',
      'klik',
      'tekan pautan',
      'sahkan',
      'sahkan akaun',
      'kemas kini maklumat',
    ],
  };

  /// Typical words of each [ScamType].
  static const Map<ScamType, List<String>> scamTypeKeywords = {
    ScamType.officerImpersonation: [
      'police',
      'polis',
      'court',
      'mahkamah',
      'warrant',
      'waran',
      'arrest',
      'tangkap',
      'money laundering',
      'pengubahan wang haram',
      'lhdn',
      'bank negara',
      'bnm',
      'inspector',
      'inspektor',
      'officer',
      'drug',
      'dadah',
      'safe account',
      'akaun selamat',
    ],
    ScamType.bankAccount: [
      'account blocked',
      'account suspended',
      'account frozen',
      'akaun disekat',
      'akaun digantung',
      'akaun dibekukan',
      'maybank',
      'cimb',
      'public bank',
      'rhb',
      'bank islam',
      'touch n go',
      'tng',
      'ewallet',
      'e wallet',
      'tac',
      'otp',
      'secure2u',
    ],
    ScamType.parcel: [
      'parcel',
      'package',
      'bungkusan',
      'pos laju',
      'poslaju',
      'courier',
      'kurier',
      'customs',
      'kastam',
      'delivery',
      'penghantaran',
      'dhl',
    ],
    ScamType.investment: [
      'investment',
      'invest',
      'pelaburan',
      'crypto',
      'bitcoin',
      'usdt',
      'forex',
      'gold',
      'emas',
      'shares',
      'saham',
      'guaranteed return',
      'high return',
      'pulangan',
      'profit',
      'keuntungan',
    ],
    ScamType.job: [
      'part time job',
      'part time',
      'kerja sambilan',
      'work from home',
      'kerja dari rumah',
      'commission',
      'komisen',
      'like and earn',
      'task',
      'tugasan',
      'salary',
      'gaji',
    ],
    ScamType.love: [
      'my love',
      'sayang',
      'darling',
      'honey',
      'miss you',
      'rindu',
      'marry',
      'kahwin',
      'visit you',
      'jumpa awak',
      'gift for you',
      'hadiah untuk awak',
    ],
    ScamType.prize: [
      'prize',
      'winner',
      'you won',
      'you have won',
      'lucky draw',
      'cabutan bertuah',
      'hadiah',
      'menang',
      'claim',
      'tuntut',
    ],
    ScamType.familyEmergency: [
      'new number',
      'nombor baru',
      'nombor baharu',
      'lost my phone',
      'accident',
      'kemalangan',
      'hospital',
      'in trouble',
      'dalam masalah',
      'emergency',
      'kecemasan',
      'dont tell',
      'jangan beritahu',
    ],
  };

  /// Digits that look like a bank account number: 10 - 16 digits, allowing
  /// spaces or dashes between groups.
  static final RegExp _accountNumber = RegExp(
    r'(?<![\d+])\d(?:[ -]?\d){9,15}(?!\d)',
  );

  /// Asking for something to be passed on.
  static const List<String> _handOver = [
    'send me',
    'give me',
    'tell me',
    'share',
    'reply with',
    'forward',
    'hantar',
    'berikan',
    'beritahu',
    'kongsi',
    'balas dengan',
  ];

  static const List<String> _shorteners = [
    'bit.ly',
    'tinyurl',
    'goo.gl',
    't.co',
    'cutt.ly',
    'is.gd',
    'rb.gy',
    'shorturl',
    'wa.me',
  ];

  static final RegExp _oddLink = RegExp(
    r'(https?://\d{1,3}(\.\d{1,3}){3}|\.(xyz|top|click|link|online|site|info|cc)\b)',
    caseSensitive: false,
  );

  /// Analyses [content] and/or [sender] (FR04_1 – FR04_7). [trusted] are
  /// the user's trusted contacts (FR04_3). Throws
  /// [InsufficientContentException] when there is not enough to analyse.
  ScamAnalysis analyse({
    required String content,
    String? sender,
    ScamSourceType? sourceType,
    List<TrustedSender> trusted = const [],
    List<String> blocked = const [],
  }) {
    final text = _preprocessing.preprocess(content);
    final senderText = sender?.trim() ?? '';
    final type =
        sourceType ??
        (text.isEmpty && senderText.isNotEmpty
            ? ScamSourceType.caller
            : ScamSourceType.message);
    final hasEnoughText =
        text.words.length >= 3 ||
        text.links.isNotEmpty ||
        text.phoneNumbers.isNotEmpty;
    if (!hasEnoughText && senderText.isEmpty) {
      throw const InsufficientContentException();
    }

    final indicators = <ScamIndicator>[];
    final matched = <String>[];
    for (final entry in keywords.entries) {
      final found = text.matching(entry.value);
      if (found.isNotEmpty) {
        indicators.add(entry.key);
        matched.addAll(found.take(3));
      }
    }
    if (text.links.isNotEmpty) {
      indicators.add(ScamIndicator.link);
      matched.addAll(text.links.take(2));
      final odd = text.links.any(
        (l) =>
            _oddLink.hasMatch(l) ||
            _shorteners.any((s) => l.toLowerCase().contains(s)),
      );
      if (odd) indicators.add(ScamIndicator.shortOrOddLink);
    }
    final unknownNumbers = text.phoneNumbers.where(
      (n) => _trustedFor(n, trusted) == null,
    );
    if (unknownNumbers.isNotEmpty) {
      indicators.add(ScamIndicator.unknownNumber);
      matched.add(unknownNumbers.first);
    }

    // The sender or caller (FR04_3).
    TrustedSender? trustedSender;
    if (senderText.isNotEmpty && isBlocked(senderText, blocked)) {
      indicators.add(ScamIndicator.blockedSender);
    }
    if (senderText.isNotEmpty) {
      trustedSender = _trustedFor(senderText, trusted);
      final digits = senderText.replaceAll(RegExp(r'[^\d+]'), '');
      final lower = senderText.toLowerCase();
      if (trustedSender == null) {
        if (lower.contains('private') ||
            lower.contains('unknown') ||
            lower.contains('tidak diketahui') ||
            lower.contains('persendirian')) {
          indicators.add(ScamIndicator.hiddenNumber);
        } else if (digits.startsWith('+') && !digits.startsWith('+60') ||
            digits.startsWith('00')) {
          indicators.add(ScamIndicator.foreignNumber);
        } else {
          indicators.add(ScamIndicator.unknownSender);
        }
      }
    }

    var score = indicators.fold<int>(0, (sum, i) => sum + i.weight);
    // Combinations seen in common scams add to the score:
    // - secret details together with money or a link;
    // - asking for a code the user received to be passed on;
    // - a prize or easy-money offer that needs a payment or a link.
    bool has(ScamIndicator i) => indicators.contains(i);
    if (has(ScamIndicator.sensitiveDetails) &&
        (has(ScamIndicator.moneyRequest) || has(ScamIndicator.link))) {
      score += 2;
    }
    if (has(ScamIndicator.sensitiveDetails) &&
        text.matching(_handOver).isNotEmpty) {
      score += 2;
    }
    if ((has(ScamIndicator.prizeOrReward) ||
            has(ScamIndicator.loanOrInvestment)) &&
        (has(ScamIndicator.moneyRequest) || has(ScamIndicator.link))) {
      score += 2;
    }
    // - a known kind of scam (a parcel fee, "it's me, new number", ...)
    //   that asks for money or a code.
    final kind = scamTypeOf(text);
    if (kind != null &&
        (has(ScamIndicator.moneyRequest) ||
            has(ScamIndicator.sensitiveDetails))) {
      score += 1;
    }
    if (trustedSender != null) score -= 3;
    if (score < 0) score = 0;

    final level = levelFor(score, indicators);
    return ScamAnalysis(
      sourceType: type,
      indicators: indicators,
      matchedWords: matched,
      riskScore: score,
      riskLevel: level,
      senderIsTrusted: trustedSender != null,
      trustedSenderName: trustedSender?.name,
      scamType: level == ScamRiskLevel.low ? null : kind,
      numbersToCheck: numbersIn(content, text.phoneNumbers),
    );
  }

  /// Low / Medium / High for [score] (FR04_7); never Low when someone asks
  /// for an OTP or password.
  static ScamRiskLevel levelFor(int score, List<ScamIndicator> indicators) {
    final level = score >= highThreshold
        ? ScamRiskLevel.high
        : score >= mediumThreshold
        ? ScamRiskLevel.medium
        : ScamRiskLevel.low;
    if (indicators.contains(ScamIndicator.sensitiveDetails) &&
        level == ScamRiskLevel.low) {
      return ScamRiskLevel.medium;
    }
    return level;
  }

  /// The [ScamType] with the most typical words in [text], if any.
  static ScamType? scamTypeOf(PreprocessedText text) {
    ScamType? best;
    var bestCount = 0;
    for (final entry in scamTypeKeywords.entries) {
      final count = text.matching(entry.value).length;
      if (count > bestCount) {
        best = entry.key;
        bestCount = count;
      }
    }
    return best;
  }

  /// Bank account numbers in [content] and the [phoneNumbers] found in it,
  /// digits only and without repeats.
  static List<String> numbersIn(String content, List<String> phoneNumbers) {
    final numbers = <String>{};
    for (final match in _accountNumber.allMatches(content)) {
      final digits = match.group(0)!.replaceAll(RegExp(r'\D'), '');
      // Malaysian mobile numbers are phone numbers, not accounts.
      final isPhone = RegExp(r'^(01|601)\d{8,9}$').hasMatch(digits);
      if (!isPhone) numbers.add(digits);
    }
    numbers.addAll(phoneNumbers.map((n) => n.replaceAll(RegExp(r'\D'), '')));
    return numbers.where((n) => n.length >= 8).toList();
  }

  /// Checks the received messages of one conversation together, as scam
  /// detection in phone messaging apps does: many scams begin friendly and
  /// only later ask for money, a code or a click, so the conversation as a
  /// whole says more than any single message.
  ///
  /// The whole text is scored like one message, then:
  /// - harmless messages first and a request later adds
  ///   [ScamIndicator.trustThenAsk];
  /// - money, codes or pressure asked for in more than one message adds
  ///   [ScamIndicator.repeatedPressure];
  /// - a recognisable kind of scam ([ScamType]) adds 1.
  ///
  /// Uses the [recentLimit] newest messages. Throws
  /// [InsufficientContentException] when there is nothing to analyse.
  ScamAnalysis analyseConversation({
    required List<ConversationLine> lines,
    String? sender,
    List<TrustedSender> trusted = const [],
    List<String> blocked = const [],
  }) {
    final recent = lines.where((l) => l.text.trim().isNotEmpty).toList()
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    if (recent.length > recentLimit) {
      recent.removeRange(0, recent.length - recentLimit);
    }
    if (recent.isEmpty) throw const InsufficientContentException();

    final whole = analyse(
      content: recent.map((l) => l.text).join('\n'),
      sender: sender,
      sourceType: ScamSourceType.chat,
      trusted: trusted,
      blocked: blocked,
    );

    const asking = {
      ScamIndicator.sensitiveDetails,
      ScamIndicator.moneyRequest,
      ScamIndicator.link,
      ScamIndicator.verifyOrClick,
    };
    const pressing = {
      ScamIndicator.sensitiveDetails,
      ScamIndicator.moneyRequest,
      ScamIndicator.urgencyOrThreat,
    };
    final flagged = <String>[];
    int? firstAsk;
    var pressure = 0;
    for (final (index, line) in recent.indexed) {
      final ScamAnalysis single;
      try {
        single = analyse(content: line.text, trusted: trusted);
      } on InsufficientContentException {
        continue;
      }
      final asks = single.indicators.any(asking.contains);
      if (asks) firstAsk ??= index;
      if (single.indicators.any(pressing.contains)) pressure++;
      if (asks || single.riskLevel != ScamRiskLevel.low) {
        flagged.add(line.text.trim());
      }
    }

    final indicators = [...whole.indicators];
    var score = whole.riskScore;
    if (firstAsk != null && firstAsk >= 2) {
      indicators.add(ScamIndicator.trustThenAsk);
      score += ScamIndicator.trustThenAsk.weight;
    }
    if (pressure >= 2) {
      indicators.add(ScamIndicator.repeatedPressure);
      score += ScamIndicator.repeatedPressure.weight;
    }
    final type = scamTypeOf(
      _preprocessing.preprocess(recent.map((l) => l.text).join('\n')),
    );
    if (type != null && score > 0) score += 1;
    final level = levelFor(score, indicators);
    return ScamAnalysis(
      sourceType: ScamSourceType.chat,
      indicators: indicators,
      matchedWords: whole.matchedWords,
      riskScore: score,
      riskLevel: level,
      senderIsTrusted: whole.senderIsTrusted,
      trustedSenderName: whole.trustedSenderName,
      scamType: level == ScamRiskLevel.low ? null : type,
      flaggedMessages: flagged.length <= 3
          ? flagged
          : flagged.sublist(flagged.length - 3),
      numbersToCheck: whole.numbersToCheck,
    );
  }

  /// How many of the newest messages [analyseConversation] reads.
  static const int recentLimit = 30;

  /// The trusted contact whose number (last 9 digits) or name is [value].
  /// A score at which the 0 – 100 risk scale is full.
  static const int fullScale = 12;

  /// Normalised form of a sender for the block list: the last 9 digits of
  /// a phone number, otherwise the lower-case name.
  static String senderKey(String sender) {
    final digits = sender.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 8 ? _tail(digits) : sender.trim().toLowerCase();
  }

  static bool isBlocked(String sender, List<String> blocked) {
    final key = senderKey(sender);
    return blocked.any((b) => senderKey(b) == key);
  }

  static TrustedSender? _trustedFor(String value, List<TrustedSender> trusted) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final name = value.trim().toLowerCase();
    for (final contact in trusted) {
      final contactDigits = contact.phoneNumber.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 8 &&
          contactDigits.length >= 8 &&
          _tail(digits) == _tail(contactDigits)) {
        return contact;
      }
      if (name.isNotEmpty && name == contact.name.trim().toLowerCase()) {
        return contact;
      }
    }
    return null;
  }

  static String _tail(String digits) =>
      digits.length <= 9 ? digits : digits.substring(digits.length - 9);
}
