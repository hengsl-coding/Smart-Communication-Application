/// Recognises a complaint about the app or the assistant ("this app sucks",
/// "your AI chat is useless", "aplikasi ni teruk") or a wish to give
/// feedback, in English and Malay, so the assistant can offer the
/// feedback form. Used when Gemini cannot be asked (Gemini has its own
/// OPEN_FEEDBACK action).
///
/// A complaint needs both something about the app ("app", "you", "AI",
/// "chat", ...) and a complaint word ("sucks", "useless", "teruk", ...), so
/// "I feel useless" or "my knee is bad" are not taken for one. Asking to
/// give feedback or to complain is enough on its own.
abstract final class ComplaintDetector {
  static const List<String> _about = [
    'app',
    'apps',
    'application',
    'aplikasi',
    'apl',
    'you',
    'your',
    'u',
    'ur',
    'kamu',
    'awak',
    'ai',
    'chat',
    'chatbot',
    'bot',
    'assistant',
    'pembantu',
    'pulsechat',
    'po',
    'system',
    'sistem',
  ];

  static const List<String> _complaints = [
    'sucks',
    'suck',
    'sucked',
    'useless',
    'stupid',
    'dumb',
    'terrible',
    'horrible',
    'lousy',
    'rubbish',
    'trash',
    'annoying',
    'hate',
    'worst',
    'broken',
    'buggy',
    'bodoh',
    'teruk',
    'lembap',
    'rosak',
    'menyampah',
    'benci',
    'hampeh',
    'bengap',
  ];

  static const List<String> _phrases = [
    'not working',
    "doesn't work",
    'does not work',
    "don't understand me",
    'do not understand me',
    'not helpful',
    'no use',
    'tak guna',
    'tidak berguna',
    'tak faham',
    'tak jalan',
    'tak berfungsi',
    'tidak berfungsi',
  ];

  static const List<String> _feedbackWords = [
    'feedback',
    'complain',
    'complaint',
    'aduan',
    'mengadu',
    'maklum balas',
    'maklumbalas',
  ];

  static bool isComplaint(String text) {
    final lower = text.toLowerCase();
    final words = lower
        .split(RegExp(r"[^a-z0-9']+"))
        .where((w) => w.isNotEmpty)
        .toSet();
    if (_feedbackWords.any(
      (w) => w.contains(' ') ? lower.contains(w) : words.contains(w),
    )) {
      return true;
    }
    final aboutApp = _about.any(words.contains);
    final complaint =
        _complaints.any(words.contains) || _phrases.any(lower.contains);
    return aboutApp && complaint;
  }

  /// The likely topic: the AI chat when it is named, otherwise unknown.
  static bool isAboutAi(String text) =>
      RegExp(r'\b(ai|chat|chatbot|bot|assistant|pembantu|po)\b')
          .hasMatch(text.toLowerCase());
}
