import 'package:intl/intl.dart';

import '../../service/Text Preprocessing Service/text_preprocessing.dart';

/// Chatbot categories (Heng Siang Lun, Chapter 3 §3.1.3 algorithm 4).
enum ChatbotCategory {
  normalConversation('NORMAL_CONVERSATION'),
  lonelinessSupport('LONELINESS_SUPPORT'),
  worryOrAnxiety('WORRY_OR_ANXIETY'),
  confusionSupport('CONFUSION_SUPPORT'),
  caregiverContactSuggestion('CAREGIVER_CONTACT_SUGGESTION'),
  unsupportedRequest('UNSUPPORTED_REQUEST');

  const ChatbotCategory(this.code);

  final String code;
}

/// Basic emotions detected in a message (FR3.3).
enum ChatbotEmotion {
  lonely,
  sad,
  worried,
  scared,
  confused,
  tired,
  happy,
  distressed,
  physicalEmergency,
  none,
}

/// The chatbot's answer to one message.
class ChatbotReply {
  const ChatbotReply({
    required this.category,
    required this.emotion,
    required this.text,
    this.suggestContact = false,
    this.showSupportLines = false,
    this.suggestSos = false,
  });

  final ChatbotCategory category;
  final ChatbotEmotion emotion;
  final String text;

  /// Offer a call to a trusted person (FR3.7, M3).
  final bool suggestContact;

  /// Show the Befrienders and 999 support lines (strong distress).
  final bool showSupportLines;

  /// Point to the SOS button (a physical emergency was described).
  final bool suggestSos;

  bool get distressDetected =>
      emotion == ChatbotEmotion.distressed ||
      emotion == ChatbotEmotion.physicalEmergency;
}

/// Rule-based well-being chatbot (Heng Siang Lun, UC-03, FR3.1 – FR3.8):
/// keyword-based emotion detection, a category, and a personalised reply
/// from the response templates (`ResponseTemplate`). It gives emotional
/// support and simple suggestions only — never medical, legal or money
/// advice — and points to people and services when more help is needed.
class ChatbotEngine {
  ChatbotEngine({
    TextPreprocessingService? preprocessing,
    DateTime Function()? clock,
  }) : _preprocessing = preprocessing ?? TextPreprocessingService(),
       _clock = clock ?? DateTime.now;

  final TextPreprocessingService _preprocessing;
  final DateTime Function() _clock;

  /// Checked in this order: safety first.
  static const Map<ChatbotEmotion, List<String>> _keywords = {
    ChatbotEmotion.distressed: [
      'want to die',
      'wish i was dead',
      'kill myself',
      'end my life',
      'suicide',
      'hurt myself',
      'no reason to live',
      'better off dead',
      'nak mati',
      'mahu mati',
      'bunuh diri',
      'tak nak hidup',
      'tidak mahu hidup',
      'cederakan diri',
    ],
    ChatbotEmotion.physicalEmergency: [
      'chest pain',
      'cant breathe',
      "can't breathe",
      'cannot breathe',
      'i fell',
      'i have fallen',
      'bleeding',
      'stroke',
      'heart attack',
      'sakit dada',
      'sesak nafas',
      'tak boleh bernafas',
      'saya jatuh',
      'berdarah',
    ],
    ChatbotEmotion.lonely: [
      'lonely',
      'alone',
      'no one',
      'nobody',
      'miss my',
      'miss them',
      'sunyi',
      'keseorangan',
      'seorang diri',
      'rindu',
      'tiada siapa',
    ],
    ChatbotEmotion.sad: [
      'sad',
      'unhappy',
      'crying',
      'cry',
      'upset',
      'depressed',
      'down',
      'sedih',
      'menangis',
      'kecewa',
      'susah hati',
    ],
    ChatbotEmotion.worried: [
      'worried',
      'worry',
      'anxious',
      'nervous',
      'stress',
      'stressed',
      'risau',
      'bimbang',
      'cemas',
      'tertekan',
    ],
    ChatbotEmotion.scared: [
      'scared',
      'afraid',
      'frightened',
      'fear',
      'takut',
      'gerun',
    ],
    ChatbotEmotion.confused: [
      'confused',
      'forget',
      'forgot',
      "don't remember",
      'dont remember',
      "can't remember",
      'cant remember',
      'what day',
      'lost',
      'keliru',
      'lupa',
      'tak ingat',
      'hari apa',
    ],
    ChatbotEmotion.tired: [
      'tired',
      'exhausted',
      'sleepy',
      "can't sleep",
      'cant sleep',
      'no energy',
      'penat',
      'letih',
      'mengantuk',
      'tak boleh tidur',
    ],
    ChatbotEmotion.happy: [
      'happy',
      'great',
      'glad',
      'wonderful',
      'good day',
      'feel good',
      'gembira',
      'seronok',
      'bahagia',
      'suka hati',
    ],
  };

  /// Requests the chatbot must not answer itself (FR3.8, M4).
  static const List<String> _unsupported = [
    'which medicine',
    'what medicine',
    'how much medicine',
    'dose',
    'dosage',
    'diagnose',
    'prescription',
    'should i stop taking',
    'invest',
    'investment',
    'loan',
    'lawyer',
    'legal advice',
    'ubat apa',
    'dos ubat',
    'berapa biji',
    'pelaburan',
    'pinjaman',
    'peguam',
  ];

  /// The emotion expressed in [message] (none when it is neutral).
  ChatbotEmotion emotionOf(String message) =>
      detectEmotion(_preprocessing.preprocess(message));

  ChatbotEmotion detectEmotion(PreprocessedText text) {
    for (final entry in _keywords.entries) {
      if (entry.value.any(text.contains)) return entry.key;
    }
    return ChatbotEmotion.none;
  }

  /// Answers [message]; [name] personalises the reply (FR3.5); [turn]
  /// (the number of earlier messages) varies the wording.
  ChatbotReply reply(
    String message, {
    required String languageCode,
    String? name,
    int turn = 0,
  }) {
    final text = _preprocessing.preprocess(message);
    final emotion = detectEmotion(text);
    final ms = languageCode == 'ms';
    final n = name == null || name.trim().isEmpty ? '' : name.trim();
    String pick(List<String> options) => options[turn % options.length]
        .replaceAll('{name}', n)
        .replaceAll(RegExp(r',\s*(?=[.!?])|\s+(?=[,.!?])'), '');

    switch (emotion) {
      case ChatbotEmotion.distressed:
        return ChatbotReply(
          category: ChatbotCategory.caregiverContactSuggestion,
          emotion: emotion,
          suggestContact: true,
          showSupportLines: true,
          text: pick(
            ms
                ? [
                    'Terima kasih kerana memberitahu saya, {name}. Perasaan anda penting dan anda tidak perlu menghadapinya seorang diri. Sila hubungi penjaga, ahli keluarga atau orang yang anda percayai sekarang.',
                  ]
                : [
                    'Thank you for telling me, {name}. What you feel matters, and you do not have to face it alone. Please contact a trusted caregiver, family member or friend now.',
                  ],
          ),
        );
      case ChatbotEmotion.physicalEmergency:
        return ChatbotReply(
          category: ChatbotCategory.caregiverContactSuggestion,
          emotion: emotion,
          suggestContact: true,
          suggestSos: true,
          text: pick(
            ms
                ? [
                    'Ini mungkin kecemasan, {name}. Tekan dan tahan butang SOS di skrin utama, atau telefon 999. Anda juga boleh menelefon kenalan anda.',
                  ]
                : [
                    'This may be an emergency, {name}. Press and hold the SOS button on the home screen, or call 999. You can also call your contact.',
                  ],
          ),
        );
      case _:
        break;
    }

    if (_unsupported.any(text.contains)) {
      return ChatbotReply(
        category: ChatbotCategory.unsupportedRequest,
        emotion: emotion,
        suggestContact: true,
        text: ms
            ? 'Permintaan ini mungkin memerlukan bantuan tambahan. Sila hubungi orang yang anda percayai, doktor atau perkhidmatan sokongan yang sesuai. Saya tidak boleh memberi nasihat perubatan atau kewangan.'
            : 'This request may require additional support. Please consider contacting a trusted person, your doctor or an appropriate support service. I cannot give medical or money advice.',
      );
    }

    switch (emotion) {
      case ChatbotEmotion.lonely || ChatbotEmotion.sad:
        return ChatbotReply(
          category: ChatbotCategory.lonelinessSupport,
          emotion: emotion,
          suggestContact: true,
          text: pick(
            ms
                ? [
                    'Saya minta maaf anda berasa begitu, {name}. Anda tidak keseorangan, saya ada di sini untuk berbual. Mahukah anda menelefon seseorang yang anda sayangi?',
                    'Terima kasih kerana berkongsi, {name}. Ceritakan kepada saya satu kenangan gembira anda. Berbual dengan keluarga atau kawan juga boleh membantu.',
                  ]
                : [
                    "I'm sorry you feel this way, {name}. You are not alone, and I'm here to chat. Would you like to call someone you care about?",
                    'Thank you for sharing that with me, {name}. Would you tell me about a happy memory? Talking with family or a friend can help too.',
                  ],
          ),
        );
      case ChatbotEmotion.worried || ChatbotEmotion.scared:
        return ChatbotReply(
          category: ChatbotCategory.worryOrAnxiety,
          emotion: emotion,
          text: pick(
            ms
                ? [
                    'Tidak mengapa berasa risau, {name}. Mari tarik nafas perlahan-lahan bersama saya: tarik nafas… dan hembus. Apakah yang merisaukan anda?',
                    'Saya faham, {name}. Cuba duduk dengan selesa dan bernafas perlahan. Jika perlu, hubungi orang yang anda percayai.',
                  ]
                : [
                    "It's okay to feel worried, {name}. Let's take a few slow breaths together: breathe in… and out. What is on your mind?",
                    "I understand, {name}. Try to sit comfortably and breathe slowly. If you need to, call someone you trust.",
                  ],
          ),
        );
      case ChatbotEmotion.confused:
        final locale = ms ? 'ms' : 'en';
        final today = DateFormat.yMMMMEEEEd(locale).format(_clock());
        return ChatbotReply(
          category: ChatbotCategory.confusionSupport,
          emotion: emotion,
          suggestContact: true,
          text: pick(
            ms
                ? [
                    'Mari kita ambil perlahan-lahan, {name}. Hari ini $today. Jika anda tidak pasti apa yang perlu dibuat, tanya saya atau telefon orang yang anda percayai.',
                  ]
                : [
                    "Let's take it slowly, {name}. Today is $today. If you are unsure what to do next, you can ask me or call someone you trust.",
                  ],
          ),
        );
      case ChatbotEmotion.tired:
        return ChatbotReply(
          category: ChatbotCategory.normalConversation,
          emotion: emotion,
          text: pick(
            ms
                ? [
                    'Nampaknya anda penat, {name}. Rehat sebentar dan minum segelas air mungkin membantu. Bagaimana hari anda?',
                  ]
                : [
                    'It sounds like you are tired, {name}. A short rest and a glass of water may help. How has your day been?',
                  ],
          ),
        );
      case ChatbotEmotion.happy:
        return ChatbotReply(
          category: ChatbotCategory.normalConversation,
          emotion: emotion,
          text: pick(
            ms
                ? [
                    'Gembira mendengarnya, {name}! Apa yang membuatkan anda tersenyum hari ini?',
                    'Bagus sekali, {name}! Kongsikan dengan keluarga anda juga.',
                  ]
                : [
                    "That's lovely to hear, {name}! What made you smile today?",
                    "Wonderful, {name}! Why not share the good news with your family too?",
                  ],
          ),
        );
      case _:
        return ChatbotReply(
          category: ChatbotCategory.normalConversation,
          emotion: emotion,
          text: pick(
            ms
                ? [
                    'Saya di sini untuk berbual, {name}. Bagaimana perasaan anda hari ini?',
                    'Terima kasih kerana berbual dengan saya, {name}. Ceritakan lagi.',
                  ]
                : [
                    "I'm here to chat, {name}. How are you feeling today?",
                    'Thank you for talking with me, {name}. Tell me more.',
                  ],
          ),
        );
    }
  }
}
