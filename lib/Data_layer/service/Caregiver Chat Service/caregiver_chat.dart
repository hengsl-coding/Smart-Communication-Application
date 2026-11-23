import 'package:flutter/foundation.dart';

import '../../../External_services/Gemini/gemini.dart';

/// What a suggested button does (the caregiver taps it; the assistant
/// never acts by itself).
enum CaregiverActionKind {
  /// Open the person's well-being report.
  report,

  /// Call them (the app's voice call, the phone without it).
  call,

  /// Video call them in the app.
  videoCall,

  /// Open the chat with them.
  chat,

  /// Ask them "Are you OK?".
  askOk,

  /// Open their Details page (alerts, settings).
  details,
}

/// Gemini's answer: the reply and the buttons it suggests, each for a
/// person by name.
class CaregiverAnswer {
  const CaregiverAnswer(this.text, {this.actions = const []});

  final String text;
  final List<(CaregiverActionKind, String)> actions;
}

/// The caregiver's AI Assistant: a chat with Gemini about looking after an
/// older family member and using PulseChat. It may be given what the
/// caregiver can already see in the app about the people they look after
/// (the shared well-being summary, alerts, "Are you OK?" answers, an
/// outing), to answer "how is Mum today?", and it suggests buttons (open
/// the report, call, chat, ask "Are you OK?"). Unlike the elderly user's
/// assistant it has no well-being tracking, distress safeguards or SOS,
/// and it never acts by itself.
///
/// Sent: the conversation and, only when the question is about someone,
/// that person's facts. Never: chat messages with them, exact locations,
/// phone numbers or emails.
class CaregiverChatService {
  CaregiverChatService(this._gemini);

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  /// How many earlier messages go with each question, for context.
  static const int historyKept = 10;

  /// At most this many buttons under an answer.
  static const int maxActions = 3;

  static const String system =
      'You are the AI Assistant in PulseChat, an app that connects older '
      'people in Malaysia with the family members and caregivers who look '
      'after them. You are talking to a caregiver (for example a son, '
      'daughter or in-law).\n'
      'Help with:\n'
      '- how the people they look after are doing, using ONLY the facts '
      'given from the app (their shared well-being summary, alerts, "Are '
      'you OK?" answers, whether they are out). Summarise them warmly and '
      'clearly; point out anything that needs attention first (an open '
      'alert, a missed medicine, a long time without using the app, a '
      'distress mood). If something is not in the facts, say you cannot '
      'see it; never guess or invent numbers. If they have not shared their '
      'well-being, say so.\n'
      '- practical caregiving: fall prevention at home, medicine routines, '
      'healthy meals for older people, sleep, staying active, keeping in '
      'touch, spotting scams aimed at older people, planning doctor visits;\n'
      '- using PulseChat as a caregiver: the Home page (people you look '
      'after, alerts), Chats and app calls (voice, switch to video), "Are '
      'you OK?" check-ins, Safe Zone alerts, emergency (SOS and fall) '
      'alerts and acknowledging them, the well-being report the older '
      'person may share, linking a new person by their email, and '
      'accepting an invitation;\n'
      '- general questions.\n'
      'Buttons: you may suggest up to 3 actions the caregiver can tap, '
      'each for one of the people listed: report (open their well-being '
      'report), call, videoCall, chat, askOk (ask them "Are you OK?"), '
      'details (their alerts and settings). Suggest them only when they help, for example '
      'report after a summary, call or askOk when something needs '
      'attention. You cannot do these yourself; never say you did.\n'
      'Rules:\n'
      '- Answer briefly and practically: at most about 6 short sentences or '
      'a short list. Plain text: no markdown, no emoji, no tables.\n'
      '- Reply in the language the user writes in (English or Malay).\n'
      '- Do not diagnose or name medicine doses; suggest a doctor or '
      'pharmacist for medical decisions.\n'
      '- If someone may be in danger now, tell them to call 999 '
      '(Malaysia emergency) straight away.\n'
      '- Do not make up app features that are not listed above.';

  static const Map<String, Object?> _schema = {
    'type': 'object',
    'properties': {
      'reply': {'type': 'string'},
      'actions': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'kind': {
              'type': 'string',
              'enum': [
                'report',
                'call',
                'videoCall',
                'chat',
                'askOk',
                'details',
              ],
            },
            'person': {'type': 'string'},
          },
          'required': ['kind', 'person'],
        },
      },
    },
    'required': ['reply'],
  };

  /// The prompt: [facts] from the app (if any), the last [historyKept]
  /// turns of [history] ("user" or "assistant", text), then [message].
  static String prompt(
    List<(String, String)> history,
    String message, {
    String facts = '',
  }) {
    final recent = history.length > historyKept
        ? history.sublist(history.length - historyKept)
        : history;
    return [
      if (facts.trim().isNotEmpty) ...[
        'What the caregiver can see in the app now:',
        facts.trim(),
        '',
      ],
      if (recent.isNotEmpty) ...[
        'The conversation so far:',
        for (final (role, text) in recent)
          '${role == 'user' ? 'Caregiver' : 'Assistant'}: $text',
        '',
      ],
      'Caregiver: $message',
    ].join('\n');
  }

  /// Gemini's answer to [message] (with [facts] about the people it is
  /// about); `null` when it could not answer.
  Future<CaregiverAnswer?> reply(
    List<(String, String)> history,
    String message, {
    String facts = '',
  }) async {
    if (!isAvailable) return null;
    try {
      final answer = await _gemini.generateJson(
        system: system,
        prompt: prompt(history, message, facts: facts),
        schema: _schema,
      );
      return read(answer);
    } on GeminiException catch (e) {
      debugPrint('Caregiver chat not answered: $e');
      return null;
    }
  }

  /// Gemini's [answer]: the reply, and at most [maxActions] known buttons;
  /// `null` without a reply.
  static CaregiverAnswer? read(Map<String, dynamic> answer) {
    final text = '${answer['reply'] ?? ''}'.trim();
    if (text.isEmpty) return null;
    final actions = <(CaregiverActionKind, String)>[];
    for (final item in (answer['actions'] as List?) ?? const []) {
      if (item is! Map) continue;
      final kind = CaregiverActionKind.values.asNameMap()['${item['kind']}'];
      final person = '${item['person'] ?? ''}'.trim();
      if (kind == null || person.isEmpty) continue;
      if (actions.any((a) => a.$1 == kind && a.$2 == person)) continue;
      actions.add((kind, person));
      if (actions.length == maxActions) break;
    }
    return CaregiverAnswer(text, actions: actions);
  }
}
