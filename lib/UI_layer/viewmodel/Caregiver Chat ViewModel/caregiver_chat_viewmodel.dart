import 'package:flutter/foundation.dart';

import '../../../Data_layer/service/Caregiver Chat Service/caregiver_chat.dart';

import 'caregiver_settings_command.dart';

export '../../../Data_layer/service/Caregiver Chat Service/caregiver_chat.dart';
export 'caregiver_settings_command.dart';

/// What a reply about a setting says.
enum SettingReply {
  /// Changed.
  done,

  /// Could not be changed.
  failed,

  /// Turning off someone's alerts: asked first.
  confirmOff,
}

/// A button under an answer: what it does, for which person (their link).
/// The caregiver taps it; the assistant never acts by itself.
typedef CaregiverAction = ({CaregiverActionKind kind, String linkId});

/// One message in the caregiver's AI Assistant chat.
class CaregiverChatMessage {
  CaregiverChatMessage({
    required this.text,
    required this.fromUser,
    this.failed = false,
    this.actions = const [],
    this.undo,
    this.confirm,
    DateTime? at,
  }) : at = at ?? DateTime.now();

  final String text;

  /// When it was said, shown at the bottom of its bubble.
  final DateTime at;
  final bool fromUser;

  /// The assistant could not answer this one (shown with "Try again").
  final bool failed;

  /// Buttons shown under the reply (open the report, call, chat...).
  final List<CaregiverAction> actions;

  /// A setting just changed: this puts it back ("Undo").
  final SettingChange? undo;

  /// Turning off someone's alerts: done only when confirmed ("Turn off").
  final SettingChange? confirm;
}

/// Someone the caregiver looks after.
typedef CaregiverPerson = ({String linkId, String name});

/// Gemini's answer to a message, given the conversation so far and the
/// [facts] about the people it is about.
typedef CaregiverReply = Future<CaregiverAnswer?> Function(
  List<(String, String)> history,
  String message, {
  String facts,
});

/// The caregiver's AI Assistant: a chat (no SOS, well-being tracking or
/// tasks of its own). Checked on the phone first:
/// - "call Soon": answered at once with Call and Chat buttons;
/// - a question about someone they look after ("how is Soon today?",
///   "today's report"): what the caregiver can already see about them
///   goes with it, so Gemini can answer from it;
/// - anything else: just the conversation.
/// Answers may suggest buttons; the caregiver taps them. The conversation
/// is kept for this session only.
class CaregiverChatViewModel extends ChangeNotifier {
  CaregiverChatViewModel({
    this._reply,
    this._people,
    this._contactText,
    this._facts,
    this._doingText,
    this._acts,
    this._speak,
    this._settings,
    this._settingText,
  });

  /// The app's settings, to change when asked.
  final CaregiverSettingsAccess? _settings;

  /// "Done: text size is now Large." in the app's language.
  final String Function(SettingChange change, SettingReply reply)? _settingText;

  static const _settingCommands = CaregiverSettingsCommands();

  /// The setting change [text] asks for ("make the text bigger"), if any.
  SettingChange? settingFor(String text) {
    final settings = _settings;
    if (settings == null) return null;
    return _settingCommands.parse(
      text,
      people: _everyone,
      current: settings.current,
    );
  }

  /// Makes [change] (asked for, confirmed, or "Undo"), and says how it
  /// went; offers to put it back.
  Future<void> applySetting(SettingChange change, {bool quiet = false}) async {
    final settings = _settings;
    final say = _settingText;
    if (settings == null || say == null) return;
    final before = settings.current(change.setting, change.linkId);
    var done = false;
    try {
      done = await settings.apply(change);
    } catch (e) {
      debugPrint('Setting not changed: $e');
    }
    final text = say(change, done ? SettingReply.done : SettingReply.failed);
    _messages.add(
      CaregiverChatMessage(
        text: text,
        fromUser: false,
        undo: done && before != null && before != change.value
            ? (setting: change.setting, value: before, linkId: change.linkId)
            : null,
      ),
    );
    if (!quiet) _speak?.call(text);
    notifyListeners();
  }

  /// "Calling Soon..." for a request carried out, in the app's language.
  final String Function(CaregiverActionKind kind, String name)? _doingText;

  /// Whether clear requests are carried out (the setting); otherwise only
  /// buttons are shown.
  final bool Function()? _acts;

  /// Reads answers aloud, when the user wants that (else `null`).
  final void Function(String text)? _speak;

  /// A request to carry out now ("call Soon"), taken once by the page,
  /// which does it.
  CaregiverAction? _command;

  /// The request to carry out, once.
  CaregiverAction? takeCommand() {
    final command = _command;
    _command = null;
    return command;
  }

  /// `null` where Gemini is unavailable (no key).
  final CaregiverReply? _reply;

  /// The people the caregiver looks after.
  final List<CaregiverPerson> Function()? _people;

  /// "Here is how to reach Soon:" in the app's language.
  final String Function(String name)? _contactText;

  /// What the caregiver can see in the app about these people (by link).
  final String Function(List<String> linkIds)? _facts;

  /// What is left of "Hi Po" when speech-to-text heard it with the
  /// question ("Paul, can you..."): taken off the start.
  static final RegExp _wakeWord = RegExp(
    r'^\s*(?:(?:hi|hey|hai|hello)\s+)?(?:po|poh|paul|pole|pool|pau)\b[\s,.!?:]*',
    caseSensitive: false,
  );

  /// [text] without the wake word heard at its start.
  static String withoutWakeWord(String text) {
    final cleaned = text.replaceFirst(_wakeWord, '').trim();
    return cleaned.isEmpty ? text.trim() : cleaned;
  }

  static const List<String> _contactWords = [
    'call',
    'contact',
    'phone',
    'ring',
    'chat',
    'message',
    'text',
    'reach',
    'talk to',
    'speak to',
    'video',
    'hubungi',
    'telefon',
    'panggil',
    'mesej',
    'sembang',
    'bercakap',
  ];

  /// Words that ask how someone is: their facts go with the question.
  static const List<String> _aboutWords = [
    'report',
    'summary',
    'summarise',
    'summarize',
    'today',
    'yesterday',
    'this week',
    'how is',
    'how\'s',
    'how are',
    'doing',
    'alert',
    'alerts',
    'sos',
    'fall',
    'safe zone',
    'steps',
    'walk',
    'sleep',
    'slept',
    'mood',
    'medicine',
    'medication',
    'reminder',
    'ate',
    'food',
    'are you ok',
    'check in',
    'check-in',
    'laporan',
    'ringkasan',
    'hari ini',
    'keadaan',
    'amaran',
    'langkah',
    'tidur',
    'ubat',
  ];

  /// Questions about how the app works ("how do alerts work?").
  static const List<String> _howToWords = [
    'how do',
    'how does',
    'how to',
    'how can i',
    'what is',
    'what does',
    'what are',
    'explain',
    'cara',
    'bagaimana',
    'apakah',
  ];

  /// How Gemini may name the person asked about in a button.
  static const Set<String> _pronouns = {
    'her',
    'him',
    'them',
    'she',
    'he',
    'they',
    'mum',
    'mom',
    'mother',
    'dad',
    'father',
    'grandma',
    'grandpa',
    'ibu',
    'emak',
    'ayah',
    'bapa',
    'nenek',
    'datuk',
  };

  static bool _hasWord(String lower, String word) =>
      RegExp('[^a-z]${RegExp.escape(word)}[^a-z]').hasMatch(lower);

  List<CaregiverPerson> get _everyone => _people?.call() ?? const [];

  /// The people named in [text] (by full or first name).
  List<CaregiverPerson> _named(String text) {
    final lower = ' ${text.toLowerCase()} ';
    return [
      for (final p in _everyone)
        if (p.name.trim().isNotEmpty &&
            (_hasWord(lower, p.name.trim().toLowerCase()) ||
                _hasWord(
                  lower,
                  p.name.trim().toLowerCase().split(RegExp(r'\s+')).first,
                )))
          p,
    ];
  }

  /// "Call Soon", "help me contact soon", "hubungi Soon": answered on the
  /// phone at once (no waiting for Gemini) with Call and Chat buttons. The
  /// person is found by name; "call her" works when there is only one.
  CaregiverPerson? contactRequest(String text) {
    final people = _everyone;
    if (people.isEmpty) return null;
    final lower = ' ${text.toLowerCase()} ';
    if (!_contactWords.any((w) => _hasWord(lower, w))) return null;
    final named = _named(text);
    if (named.length == 1) return named.single;
    if (named.isEmpty && people.length == 1) return people.single;
    return null;
  }

  /// A clear request to do something for someone they look after, in
  /// English or Malay: video call, ask "Are you OK?", open their report,
  /// their alerts and details, their chat, or call them. "Contact Soon"
  /// is not one (which way?): it gets the choices instead.
  CaregiverAction? commandFor(String text) {
    final people = _everyone;
    if (people.isEmpty) return null;
    final lower = ' ${text.toLowerCase()} ';
    bool any(List<String> words) => words.any((w) => _hasWord(lower, w));
    final open = any(const [
      'open',
      'show',
      'see',
      'view',
      'go to',
      'take me',
      'buka',
      'tunjuk',
      'lihat',
    ]);
    final CaregiverActionKind? kind;
    if (any(const ['video', 'video call', 'panggilan video'])) {
      kind = CaregiverActionKind.videoCall;
    } else if (any(const [
      'are you ok',
      'is she ok',
      'is he ok',
      'if she is ok',
      'if he is ok',
      'if she\'s ok',
      'if he\'s ok',
      'check on',
      'awak ok',
      'anda ok',
    ])) {
      kind = CaregiverActionKind.askOk;
    } else if (open && any(const ['report', 'laporan', 'well-being'])) {
      kind = CaregiverActionKind.report;
    } else if (open && any(const ['alerts', 'alert', 'details', 'amaran'])) {
      kind = CaregiverActionKind.details;
    } else if (any(const [
      'message',
      'chat',
      'text',
      'mesej',
      'sembang',
      'whatsapp',
    ])) {
      kind = CaregiverActionKind.chat;
    } else if (any(const ['call', 'phone', 'ring', 'telefon', 'panggil'])) {
      kind = CaregiverActionKind.call;
    } else {
      kind = null;
    }
    if (kind == null) return null;
    final named = _named(text);
    final person = named.length == 1
        ? named.single
        : named.isEmpty && people.length == 1
        ? people.single
        : null;
    if (person == null) return null;
    return (kind: kind, linkId: person.linkId);
  }

  /// Who [text] asks about: the people named, or (for "today's report",
  /// "any alerts?") everyone they look after, if a few. Their facts go
  /// with the question; nobody's otherwise.
  List<CaregiverPerson> aboutPeople(String text) {
    final named = _named(text);
    if (named.isNotEmpty) return named;
    final lower = ' ${text.toLowerCase()} ';
    // "How do Safe Zone alerts work?" asks about the app, not a person.
    if (_howToWords.any((w) => _hasWord(lower, w))) return const [];
    if (!_aboutWords.any((w) => _hasWord(lower, w))) return const [];
    final everyone = _everyone;
    return everyone.length <= 3 ? everyone : const [];
  }

  final List<CaregiverChatMessage> _messages = [];
  bool _busy = false;
  String? _userId;

  bool get isAvailable => _reply != null;
  bool get isBusy => _busy;
  List<CaregiverChatMessage> get messages => List.unmodifiable(_messages);

  /// Another account signed in: the chat starts empty.
  void attachUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _messages.clear();
    _busy = false;
    notifyListeners();
  }

  /// Sends [text]; the answer (or a failed message) follows.
  Future<void> send(String text) async {
    final reply = _reply;
    final message = withoutWakeWord(text);
    if (reply == null || message.isEmpty || _busy) return;

    // "Make the text bigger", "turn off Soon's Safe-Zone alerts": a
    // setting. Turning off someone's alerts is asked first.
    final setting = settingFor(message);
    final say = _settingText;
    if (setting != null && say != null) {
      _messages.add(CaregiverChatMessage(text: message, fromUser: true));
      final alerts =
          setting.setting == CaregiverSetting.emergencyAlerts ||
          setting.setting == CaregiverSetting.safeZoneAlerts;
      if (alerts && setting.value == 'off') {
        final text = say(setting, SettingReply.confirmOff);
        _messages.add(
          CaregiverChatMessage(text: text, fromUser: false, confirm: setting),
        );
        _speak?.call(text);
        notifyListeners();
        return;
      }
      notifyListeners();
      await applySetting(setting);
      return;
    }

    // "Call Soon", "open Soon's report": done at once, when allowed.
    final command = commandFor(message);
    final doing = _doingText;
    if (command != null && doing != null && (_acts?.call() ?? true)) {
      final name = _everyone.firstWhere((p) => p.linkId == command.linkId).name;
      final text = doing(command.kind, name);
      _messages
        ..add(CaregiverChatMessage(text: message, fromUser: true))
        ..add(
          CaregiverChatMessage(
            text: text,
            fromUser: false,
            // Kept as buttons: to do it again, or another way.
            actions: [
              command,
              for (final other in const [
                CaregiverActionKind.call,
                CaregiverActionKind.chat,
              ])
                if (other != command.kind)
                  (kind: other, linkId: command.linkId),
            ],
          ),
        );
      _command = command;
      _speak?.call(text);
      notifyListeners();
      return;
    }

    // "Contact Soon" (or not allowed to act): the choices, at once.
    final person = contactRequest(message);
    final contactText = _contactText;
    if (person != null && contactText != null) {
      _messages
        ..add(CaregiverChatMessage(text: message, fromUser: true))
        ..add(
          CaregiverChatMessage(
            text: contactText(person.name),
            fromUser: false,
            actions: [
              (kind: CaregiverActionKind.call, linkId: person.linkId),
              (kind: CaregiverActionKind.chat, linkId: person.linkId),
            ],
          ),
        );
      notifyListeners();
      return;
    }

    final history = [
      for (final m in _messages)
        if (!m.failed) (m.fromUser ? 'user' : 'assistant', m.text),
    ];
    // About someone: what the caregiver can see about them goes too.
    final about = aboutPeople(message);
    final facts = about.isEmpty
        ? ''
        : _facts?.call([for (final p in about) p.linkId]) ?? '';
    _messages.add(CaregiverChatMessage(text: message, fromUser: true));
    _busy = true;
    notifyListeners();
    CaregiverAnswer? answer;
    try {
      answer = await reply(history, message, facts: facts);
    } catch (e) {
      debugPrint('Caregiver chat failed: $e');
    }
    _busy = false;
    _messages.add(
      answer == null
          ? CaregiverChatMessage(text: message, fromUser: false, failed: true)
          : CaregiverChatMessage(
              text: answer.text,
              fromUser: false,
              actions: _buttonsFor(answer, about),
            ),
    );
    if (answer != null) _speak?.call(answer.text);
    notifyListeners();
  }

  /// Gemini's suggested buttons for people the caregiver looks after (by
  /// name; the one asked about when the name is unclear). After a summary
  /// with none suggested, "Open the report" for the person asked about.
  List<CaregiverAction> _buttonsFor(
    CaregiverAnswer answer,
    List<CaregiverPerson> about,
  ) {
    final buttons = <CaregiverAction>[];
    for (final (kind, name) in answer.actions) {
      final named = _named(name);
      // "her", "Mum": the person asked about. Any other name that is not
      // someone they look after is dropped, never given to someone else.
      final pronoun = _pronouns.contains(name.trim().toLowerCase());
      final person = named.length == 1
          ? named.single
          : pronoun && about.length == 1
          ? about.single
          : null;
      if (person == null) continue;
      final button = (kind: kind, linkId: person.linkId);
      if (!buttons.contains(button)) buttons.add(button);
    }
    if (buttons.isEmpty && about.isNotEmpty && about.length <= 2) {
      for (final p in about) {
        buttons.add((kind: CaregiverActionKind.report, linkId: p.linkId));
      }
    }
    return buttons.take(CaregiverChatService.maxActions).toList();
  }

  /// Asks the last unanswered message again.
  Future<void> retry() async {
    if (_messages.isEmpty || !_messages.last.failed || _busy) return;
    final failed = _messages.removeLast();
    // The question itself is sent again (and so added again).
    if (_messages.isNotEmpty && _messages.last.fromUser) _messages.removeLast();
    notifyListeners();
    await send(failed.text);
  }

  void clear() {
    if (_busy) return;
    _messages.clear();
    notifyListeners();
  }
}
