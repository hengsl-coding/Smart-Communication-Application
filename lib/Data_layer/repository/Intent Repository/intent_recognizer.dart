import '../../service/Text Preprocessing Service/text_preprocessing.dart';
import 'intent_rules.dart';

/// Result of recognising one command (FR2.2 – FR2.12).
class IntentResult {
  const IntentResult({
    required this.category,
    required this.actionCode,
    required this.confidence,
    this.parameters = const {},
    this.matchedPhrases = const [],
    this.requiresConfirmation = false,
  });

  static const unknown = IntentResult(
    category: IntentCategory.unknown,
    actionCode: AssistantAction.askRepeatCommand,
    confidence: 0,
  );

  final IntentCategory category;
  final String actionCode;

  /// 0 – 1: how clearly this intent won over the others.
  final double confidence;
  final Map<String, String> parameters;
  final List<String> matchedPhrases;
  final bool requiresConfirmation;

  bool get isUnknown => category == IntentCategory.unknown;
}

/// Rule-based intent recognition (Heng Siang Lun, Chapter 3 §3.1.3
/// algorithm 3): the cleaned command is compared with every intent rule,
/// the best-scoring rule gives the intent and action code, and the
/// parameters the action needs are extracted. Pure Dart, so every rule can
/// be unit tested and its accuracy measured.
class IntentRecognizer {
  IntentRecognizer({
    TextPreprocessingService? preprocessing,
    this._rules = DefaultIntentRules.rules,
  }) : _preprocessing = preprocessing ?? TextPreprocessingService();

  final TextPreprocessingService _preprocessing;
  final List<IntentRule> _rules;

  static const _callVerbs = [
    'call my',
    'call',
    'phone',
    'ring',
    'dial',
    'telefon kepada',
    'telefon',
    'hubungi',
    'panggil',
  ];
  static const _readContactPrefixes = [
    'read contact name',
    'read contact',
    'say contact name',
    'baca nama kenalan',
    'baca kenalan',
  ];
  static const _readReminderPrefixes = [
    'read my reminder',
    'read reminder',
    'baca peringatan',
  ];
  static const _createReminderPrefixes = [
    'remind me to',
    'remind me',
    'set a reminder to',
    'set a reminder',
    'add a reminder to',
    'add a reminder',
    'ingatkan saya untuk',
    'ingatkan saya',
    'tetapkan peringatan',
    'tambah peringatan',
  ];

  /// Recognises [command]. [contactNames] (the user's trusted contacts)
  /// personalise recognition: a contact's name on its own means calling
  /// them (FR5.4).
  IntentResult recognise(
    String command, {
    List<String> contactNames = const [],
  }) {
    final text = _preprocessing.preprocess(_expandContractions(command));
    if (text.isEmpty) return IntentResult.unknown;

    final scored = <(IntentRule, double, List<String>)>[];
    for (final rule in _rules) {
      final matched = <String>[];
      var points = 0.0;
      for (final phrase in rule.phrases) {
        final length = phrase.split(' ').length;
        if (text.contains(phrase)) {
          matched.add(phrase);
          points += length;
        } else if (length > 1 && _containsWithGaps(text.words, phrase)) {
          // The phrase's words in order with a few words between them
          // ("read my new messages"); a little less than an exact match.
          matched.add(phrase);
          points += length - 0.5;
        }
      }
      if (matched.isEmpty) continue;
      scored.add((rule, points * rule.weight, matched));
    }
    if (scored.isEmpty) return _byContactName(text, contactNames);

    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      return byScore != 0 ? byScore : a.$1.priority.compareTo(b.$1.priority);
    });
    final (rule, best, matched) = scored.first;
    final runnerUp = scored.length > 1 ? scored[1].$2 : 0.0;
    return IntentResult(
      category: rule.category,
      actionCode: rule.actionCode,
      confidence: best / (best + runnerUp),
      parameters: {...rule.fixedParameters, ..._parametersFor(rule, text)},
      matchedPhrases: matched,
      requiresConfirmation: rule.requiresConfirmation,
    );
  }

  /// Most words allowed between two words of a phrase in a gapped match.
  static const int maxGap = 2;

  static final Map<RegExp, String> _contractions = {
    RegExp(r"\bi'?m\b", caseSensitive: false): 'i am',
    RegExp(r"\bit's\b", caseSensitive: false): 'it is',
    RegExp(r"\bwhat's\b", caseSensitive: false): 'what is',
    RegExp(r"\bwhere's\b", caseSensitive: false): 'where is',
  };

  /// "I'm sad" → "i am sad", so phrases need only one spelling.
  static String _expandContractions(String command) {
    var text = command.replaceAll(RegExp(r"[’‘`]"), "'");
    for (final entry in _contractions.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }
    return text;
  }

  /// Whether the words of [phrase] appear in order in [words], with at
  /// most [maxGap] other words between neighbours.
  static bool _containsWithGaps(List<String> words, String phrase) {
    final parts = phrase.split(' ');
    for (var start = 0; start < words.length; start++) {
      if (words[start] != parts.first) continue;
      var position = start;
      var found = true;
      for (final part in parts.skip(1)) {
        var next = -1;
        for (
          var i = position + 1;
          i < words.length && i <= position + 1 + maxGap;
          i++
        ) {
          if (words[i] == part) {
            next = i;
            break;
          }
        }
        if (next < 0) {
          found = false;
          break;
        }
        position = next;
      }
      if (found) return true;
    }
    return false;
  }

  IntentResult _byContactName(PreprocessedText text, List<String> names) {
    for (final name in names) {
      final cleaned = _preprocessing.preprocess(name).cleaned;
      if (cleaned.isNotEmpty && text.cleaned == cleaned) {
        return IntentResult(
          category: IntentCategory.communication,
          actionCode: 'CALL_CONTACT',
          confidence: 0.6,
          parameters: {'contactName': name},
          matchedPhrases: [cleaned],
        );
      }
    }
    return IntentResult.unknown;
  }

  Map<String, String> _parametersFor(IntentRule rule, PreprocessedText text) {
    switch (rule.actionCode) {
      case 'CALL_CONTACT':
        final name = text.textAfter(_callVerbs);
        return {if (name != null && name.isNotEmpty) 'contactName': name};
      case 'READ_CONTACT_NAME':
        final name = text.textAfter(_readContactPrefixes);
        return {if (name != null && name.isNotEmpty) 'contactName': name};
      case 'READ_REMINDER':
        final name = text.textAfter(_readReminderPrefixes) ?? '';
        final next =
            name.isEmpty ||
            name.contains('next') ||
            name.contains('seterusnya');
        return {'selectedReminder': next ? 'next' : name};
      case 'CREATE_REMINDER':
        return _reminderDetails(text.textAfter(_createReminderPrefixes) ?? '');
      default:
        return const {};
    }
  }

  /// "take my medicine at 8 pm" → title, 24-hour time and category.
  static Map<String, String> _reminderDetails(String text) {
    final time = RegExp(
      r'(?:at|pukul|jam) (\d{1,2})(?::(\d{2}))? ?(am|pm|pagi|petang|malam)?',
    ).firstMatch(text);
    var title = text;
    final parameters = <String, String>{};
    if (time != null) {
      title = text.replaceFirst(time.group(0)!, '').trim();
      var hour = int.parse(time.group(1)!);
      final minute = int.tryParse(time.group(2) ?? '') ?? 0;
      final period = time.group(3);
      if ((period == 'pm' || period == 'petang' || period == 'malam') &&
          hour < 12) {
        hour += 12;
      }
      if ((period == 'am' || period == 'pagi') && hour == 12) hour = 0;
      if (hour < 24 && minute < 60) {
        parameters['time'] =
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      }
    }
    title = title.replaceFirst(RegExp(r'^(to|untuk) '), '').trim();
    if (title.isNotEmpty) {
      parameters['title'] = title[0].toUpperCase() + title.substring(1);
    }
    if (RegExp(r'medicine|medication|pill|tablet|ubat').hasMatch(text)) {
      parameters['category'] = 'medication';
    } else if (RegExp(r'appointment|doctor|clinic|temujanji|doktor|klinik')
        .hasMatch(text)) {
      parameters['category'] = 'appointment';
    } else if (title.isNotEmpty) {
      // Anything else (drink water, walk, call someone) is a daily task.
      parameters['category'] = 'dailyTask';
    }
    return parameters;
  }
}
