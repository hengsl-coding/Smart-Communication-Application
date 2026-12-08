import '../../../External_services/Gemini/gemini.dart';

export '../../../External_services/Gemini/gemini.dart' show GeminiException;

/// One action Gemini found in what the user said: an agreed action code
/// and its parameters (only the ones given).
class AiAction {
  const AiAction(this.action, this.parameters);

  final String action;
  final Map<String, String> parameters;
}

/// Gemini's understanding of one message in the AI Assistant chat.
class AiAssistantTurn {
  const AiAssistantTurn({
    required this.reply,
    required this.actions,
    required this.distress,
  });

  /// A short, warm reply in the user's language (used when there is no
  /// action, i.e. conversation).
  final String reply;

  /// The tasks asked for, in the order said (none for conversation).
  final List<AiAction> actions;

  /// The person sounds in danger or in strong emotional distress.
  final bool distress;
}

/// What Gemini is told about the user, so "my daughter" or "the clinic
/// reminder" can be understood. Only names, relationships and reminder
/// titles: no phone numbers, places or health readings.
class AiAssistantContext {
  const AiAssistantContext({
    required this.now,
    required this.languageCode,
    this.name,
    this.contacts = const [],
    this.reminders = const [],
    this.history = const [],
  });

  final DateTime now;
  final String languageCode;
  final String? name;

  /// "Mei Ling (Daughter)".
  final List<String> contacts;

  /// Active reminder titles.
  final List<String> reminders;

  /// The last few chat turns, oldest first: ("user" or "assistant", text).
  final List<(String, String)> history;
}

/// The AI Assistant with Gemini (Heng Siang Lun's subsystem, with his
/// agreement): understands free speech in English, Malay or a mix, finds
/// the agreed actions in it (several in one sentence), and writes the
/// conversational reply.
///
/// Gemini only proposes. Every action still goes through the same
/// validation, clarification and Yes / Cancel confirmation as the
/// rule-based recogniser, which stays the fallback when Gemini cannot be
/// reached. An SOS never waits for Gemini.
class AiAssistantService {
  AiAssistantService(this._gemini);

  /// A gateway suited to a voice assistant: the fast model first, a short
  /// wait and few tries, so the rules answer quickly when Gemini is busy.
  factory AiAssistantService.forAssistant({List<String>? apiKeys}) =>
      AiAssistantService(
        GeminiExternal(
          apiKeys: apiKeys,
          models: const ['gemini-flash-lite-latest', 'gemini-flash-latest'],
          timeout: const Duration(seconds: 12),
          maxAttempts: 3,
        ),
      );

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  /// At most this many actions from one message.
  static const int maxActions = 3;

  /// The action codes Gemini may use, with what each one does.
  static const Map<String, String> actions = {
    'CALL_CONTACT': 'phone a trusted contact (contactName required)',
    'OPEN_CONTACTS': 'open the contact list',
    'READ_MESSAGE': 'read the newest unread chat message aloud',
    'READ_CONTACT_NAME': "say a contact's name and number (contactName)",
    'CREATE_REMINDER':
        'create a reminder (title, category, date, time, recurrence as '
        'given); the user checks it on a form before saving',
    'READ_REMINDER':
        'read a reminder aloud (selectedReminder: its title, or "next")',
    'OPEN_REMINDERS': 'open the reminder list',
    'TRIGGER_EMERGENCY':
        'start an SOS that alerts family (only when the user needs urgent '
        'help now or asks for SOS)',
    'CHECK_SAFE_ZONE': 'say whether the user is inside their Safe Zone',
    'OPEN_SAFE_ZONE': 'open the Safe Zone screen',
    'STOP_SPEAKING': 'stop reading aloud',
    'REPLAY_SPEECH': 'repeat what was last said',
    'SET_SPEECH_RATE': 'change how fast the app speaks (speechRate)',
    'CHECK_SCAM_MESSAGE': 'open the scam check for chats',
    'OPEN_PROFILE_SETTING': 'open profile and accessibility settings',
    'WAKE_WORD_ON': 'turn on listening for "Hi Po"',
    'WAKE_WORD_OFF': 'turn off listening for "Hi Po"',
    'OPEN_FEEDBACK':
        'open the feedback form when the user complains about the app or '
        'about you, or wants to give feedback or a suggestion (topic)',
    'LOG_HEALTH_READING':
        'save a health reading the user measured (readingType, value, and '
        'value2 for the lower blood pressure number)',
    'LOG_SLEEP': 'save how many hours they slept last night (hours)',
    'READ_HEALTH_SUMMARY':
        "tell them about today's health: steps, sleep, latest readings",
    'OPEN_HEALTH': 'open the Health page',
    'DAILY_CHECK_IN':
        'the daily "I am OK" check-in, so family knows they are fine today',
    'MARK_REMINDER_DONE':
        'mark a reminder that has rung as done, e.g. "I took my medicine" '
        '(selectedReminder: its title, when said)',
    'READ_DAILY_PLAN': "read today's plan: medicines, appointments and tasks",
    'CANCEL_EMERGENCY':
        'cancel a fall alarm or SOS because they are safe now ("I am OK", '
        '"false alarm")',
    'SEND_MESSAGE':
        'send a chat message to a caregiver or friend (messageText; '
        'contactName: who, as said, e.g. "my son", "my caregiver", "Cg1"; '
        'contactName "everyone" only when the user says everyone or all '
        'family)',
  };

  static const List<String> _parameterNames = [
    'contactName',
    'title',
    'category',
    'date',
    'time',
    'recurrence',
    'selectedReminder',
    'speechRate',
    'topic',
    'readingType',
    'value',
    'value2',
    'hours',
    'messageText',
  ];

  static const String _system = '''
You are "Po", the voice assistant inside PulseChat, an app for elderly
people in Malaysia. They speak English, Bahasa Melayu or a mix, often
informally, sometimes with speech-recognition mistakes. Understand what
they mean.

1. If they ask the app to DO something, return it in "actions", in the
   order asked, using only these action codes:
{actions}
   - Several tasks in one sentence become several actions (at most 3).
   - CALL_CONTACT / READ_CONTACT_NAME: contactName is the contact's name
     from the list when it is clear ("my daughter" -> her name), otherwise
     the words they used.
   - CREATE_REMINDER: title short and clear ("Take blood pressure pill");
     category medication, appointment or dailyTask; date as YYYY-MM-DD
     when a day is said ("tomorrow", "Friday" -> the date from today);
     time as 24-hour HH:mm ("8 malam" -> 20:00, "after lunch" -> 13:00);
     recurrence once, daily or weekly ("every day" -> daily; one date ->
     once). Leave out what was not said.
   - SET_SPEECH_RATE: speechRate slow, normal or fast.
   - LOG_HEALTH_READING: only when they say a number they measured.
     readingType bloodPressure ("130 over 85": value 130, value2 85),
     bloodSugar (mmol/L), heartRate (beats a minute), weight (kg) or
     bloodOxygen (%). Numbers as digits ("seratus tiga puluh" -> 130).
     Asking "what is my blood pressure?" is READ_HEALTH_SUMMARY.
   - LOG_SLEEP: hours as a number ("tujuh jam setengah" -> 7.5).
   - SEND_MESSAGE: messageText is what to tell them, written as the user
     would ("I am home", "Saya dah sampai rumah"), not "tell her that...".
     contactName is who they said ("my son", "my caregiver", a name);
     never leave it out when they named someone.
   - "I am OK" with no emergency is DAILY_CHECK_IN; with a fall alarm or
     SOS on, or "false alarm", it is CANCEL_EMERGENCY.
   - Never invent a task. Feelings, stories and questions are not tasks.
   - Use TRIGGER_EMERGENCY only for urgent danger now (fell and cannot
     get up, chest pain, someone breaking in, "help me", "SOS"). The user
     still confirms it.
2. "reply": what you say back, in the user's language ({language}),
   1-3 short, warm, simple sentences, using their name sometimes. For a
   task, briefly say what you will do. For conversation, be a kind
   companion: listen, encourage, suggest simple things (a walk, calling
   family). Never give medical, legal or money advice, diagnoses or
   medicine doses: suggest asking their doctor, pharmacist or family.
   Never ask for passwords, OTP, IC or bank details.
   - OPEN_FEEDBACK: when they complain about PulseChat or about you
     ("this app sucks", "you never understand me", "aplikasi ni teruk"),
     or want to give feedback; topic aiAssistant, reminders, safety,
     messages, health or other. In "reply", say sorry briefly and that
     their feedback helps improve the app. Never for complaints about
     their health or their life.
3. "distress": true when they sound in danger, hopeless, want to hurt
   themselves, or are in strong emotional pain; otherwise false.

Today is {today}. The user's name: {name}.
Their trusted contacts: {contacts}.
Their reminders: {reminders}.
''';

  static final Map<String, Object?> _schema = {
    'type': 'OBJECT',
    'properties': {
      'reply': {'type': 'STRING'},
      'distress': {'type': 'BOOLEAN'},
      'actions': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'action': {'type': 'STRING', 'enum': actions.keys.toList()},
            'contactName': {
              'type': 'STRING',
              'description': "The contact's name from the list",
            },
            'title': {
              'type': 'STRING',
              'description':
                  'Reminder title, 2-6 words, e.g. "Take blood pressure '
                  'pill". Not the whole sentence.',
            },
            'category': {
              'type': 'STRING',
              'enum': ['medication', 'appointment', 'dailyTask'],
            },
            'date': {
              'type': 'STRING',
              'description': 'YYYY-MM-DD, only when a day was said',
            },
            'time': {
              'type': 'STRING',
              'description': '24-hour HH:mm, e.g. 20:00 for 8 pm',
            },
            'recurrence': {
              'type': 'STRING',
              'enum': ['once', 'daily', 'weekly'],
            },
            'selectedReminder': {'type': 'STRING'},
            'speechRate': {
              'type': 'STRING',
              'enum': ['slow', 'normal', 'fast'],
            },
            'topic': {
              'type': 'STRING',
              'enum': [
                'aiAssistant',
                'reminders',
                'safety',
                'messages',
                'health',
                'other',
              ],
            },
            'readingType': {
              'type': 'STRING',
              'enum': [
                'bloodPressure',
                'bloodSugar',
                'heartRate',
                'weight',
                'bloodOxygen',
              ],
            },
            'value': {
              'type': 'STRING',
              'description': 'The number, e.g. "130" or "6.5"',
            },
            'value2': {
              'type': 'STRING',
              'description': 'The lower blood pressure number, e.g. "85"',
            },
            'hours': {
              'type': 'STRING',
              'description': 'Hours slept, e.g. "7" or "6.5"',
            },
            'messageText': {
              'type': 'STRING',
              'description': 'The message to send, in the user\'s words',
            },
          },
          'required': ['action'],
          // Gemini fills the fields in this order.
          'propertyOrdering': [
            'action',
            'contactName',
            'title',
            'category',
            'date',
            'time',
            'recurrence',
            'selectedReminder',
            'speechRate',
            'topic',
            'readingType',
            'value',
            'value2',
            'hours',
            'messageText',
          ],
        },
      },
    },
    'required': ['reply', 'distress', 'actions'],
    'propertyOrdering': ['actions', 'reply', 'distress'],
  };

  /// Asks Gemini about [message]. Throws [GeminiException] when it cannot
  /// answer, so the caller falls back to the on-device rules.
  Future<AiAssistantTurn> interpret(
    String message,
    AiAssistantContext context,
  ) async {
    final system = systemFor(context);
    final prompt = [
      if (context.history.isNotEmpty) ...[
        'Conversation so far:',
        for (final (who, text) in context.history) '$who: $text',
        '',
      ],
      'The user now says: ${message.trim()}',
    ].join('\n');
    final json = await _gemini.generateJson(
      system: system,
      prompt: prompt,
      schema: _schema,
    );
    return parse(json);
  }

  /// The system instruction for [context] (exposed for tests).
  static String systemFor(AiAssistantContext context) {
    String list(List<String> items) =>
        items.isEmpty ? 'none' : items.join(', ');
    return _system
        .replaceAll(
          '{actions}',
          [for (final e in actions.entries) '   - ${e.key}: ${e.value}']
              .join('\n'),
        )
        .replaceAll(
          '{language}',
          context.languageCode == 'ms' ? 'Bahasa Melayu' : 'English',
        )
        .replaceAll('{today}', _today(context.now))
        .replaceAll(
          '{name}',
          (context.name ?? '').trim().isEmpty ? 'unknown' : context.name!,
        )
        .replaceAll('{contacts}', list(context.contacts))
        .replaceAll('{reminders}', list(context.reminders));
  }

  /// "Tuesday 2030-01-01 09:30" (English, so Gemini reads it the same way
  /// in every app language).
  static String _today(DateTime now) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${days[now.weekday - 1]} ${now.year}-${two(now.month)}-'
        '${two(now.day)} ${two(now.hour)}:${two(now.minute)}';
  }

  /// Whether [value] is a usable [name] parameter. A malformed one is
  /// left out, so the reminder form asks for it instead of guessing.
  static bool _valid(String name, String value) {
    if (value.isEmpty) return false;
    return switch (name) {
      'time' => RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(value),
      'date' =>
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) &&
            DateTime.tryParse(value) != null,
      'value' ||
      'value2' ||
      'hours' => RegExp(r'^\d{1,4}([.,]\d{1,2})?$').hasMatch(value),
      'messageText' => value.length <= 300,
      // Short and plain: no run-on text or other scripts.
      'title' || 'contactName' || 'selectedReminder' =>
        value.length <= 60 &&
            value.split(RegExp(r'\s+')).length <= 8 &&
            RegExp(
              r"^[\p{L}\p{N}\s.,'()&/-]+$",
              unicode: true,
            ).hasMatch(value) &&
            !RegExp(r'[\u0900-\u097F]').hasMatch(value),
      _ => true,
    };
  }

  /// Turns Gemini's JSON into a turn; unknown actions and empty values
  /// are dropped. Throws [GeminiException] when the answer is unusable.
  static AiAssistantTurn parse(Map<String, dynamic> json) {
    final reply = (json['reply'] as String? ?? '').trim();
    final found = <AiAction>[];
    for (final item in json['actions'] as List? ?? const []) {
      if (item is! Map) continue;
      final action = item['action'];
      if (action is! String || !actions.containsKey(action)) continue;
      found.add(
        AiAction(action, {
          for (final name in _parameterNames)
            if (item[name] case final String v when _valid(name, v.trim()))
              name: v.trim(),
        }),
      );
      if (found.length == maxActions) break;
    }
    if (reply.isEmpty && found.isEmpty) {
      throw const GeminiException('Empty answer');
    }
    return AiAssistantTurn(
      reply: reply,
      actions: found,
      distress: json['distress'] == true,
    );
  }
}
