/// Cleaned text plus the features found in it (Heng Siang Lun, Chapter 3
/// §3.1.3 algorithm 2, FR2.1).
class PreprocessedText {
  const PreprocessedText({
    required this.original,
    required this.cleaned,
    required this.links,
    required this.phoneNumbers,
  });

  final String original;

  /// Lower case, symbols removed, single spaces.
  final String cleaned;

  /// Web links found in the original text (before symbols are removed).
  final List<String> links;

  /// Phone numbers found in the original text, digits only.
  final List<String> phoneNumbers;

  List<String> get words => cleaned.isEmpty ? const [] : cleaned.split(' ');

  bool get isEmpty => cleaned.isEmpty;

  /// Whether [phrase] (one or more words) appears as whole words.
  bool contains(String phrase) => _phrasePattern(phrase).hasMatch(cleaned);

  /// The phrases from [phrases] that appear.
  List<String> matching(Iterable<String> phrases) => [
    for (final p in phrases)
      if (contains(p)) p,
  ];

  /// The text after the first of [prefixes] (empty when nothing follows),
  /// or `null` when none appears.
  String? textAfter(Iterable<String> prefixes) {
    for (final prefix in prefixes) {
      final match = RegExp('(^| )${RegExp.escape(prefix)}( (.*))?\$')
          .firstMatch(cleaned);
      if (match != null) return (match.group(3) ?? '').trim();
    }
    return null;
  }

  static final Map<String, RegExp> _patterns = {};

  static RegExp _phrasePattern(String phrase) => _patterns.putIfAbsent(
    phrase,
    () => RegExp('(^| )${RegExp.escape(phrase)}( |\$)'),
  );
}

/// Prepares voice commands, chatbot messages and messages to check for
/// analysis (FR2.1): lower case, unnecessary spaces and symbols removed, and
/// links and phone numbers picked out first.
class TextPreprocessingService {
  // Bare domains need a known ending, including those used for messaging
  // links (wa.me, t.me) and cheap scam sites (.vip, .shop, .top …). The
  // ending must close the word, so "maybank.company" is not "maybank.com".
  static final RegExp _link = RegExp(
    r'(https?://\S+|www\.\S+|\b[a-z0-9-]+\.(?:com|net|org|gov|edu|my|me|app|biz|xyz|top|info|link|ly|cc|io|co|site|online|click|shop|store|vip|live|asia|club|gd|to|tk)(?![a-z0-9])(?:/\S*)?)',
    caseSensitive: false,
  );

  /// Malaysian and international numbers, e.g. 012-345 6789, +60 3-1234 5678.
  static final RegExp _phone = RegExp(r'(?:\+?\d[\d\s-]{7,}\d)');

  PreprocessedText preprocess(String raw) {
    final links = [for (final m in _link.allMatches(raw)) m.group(0)!];
    final phones = [
      for (final m in _phone.allMatches(raw))
        if (m.group(0)!.replaceAll(RegExp(r'\D'), '').length >= 9)
          m.group(0)!.replaceAll(RegExp(r'[^\d+]'), ''),
    ];
    final cleaned = raw
        .toLowerCase()
        .replaceAll(RegExp(r"[’‘`]"), "'")
        .replaceAll(RegExp(r"[^a-z0-9:'\s]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return PreprocessedText(
      original: raw,
      cleaned: cleaned,
      links: links,
      phoneNumbers: phones,
    );
  }
}
