import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../External_services/Gemini/gemini.dart';
import '../../repository/Health Repository/health_reading.dart';

/// What a suggestion is about (its icon and colour on the Health tab).
enum SuggestionKind { activity, food, sleep, water, checkup, rest }

/// Today's health records, as given to Gemini for suggestions. No name,
/// phone number or other identity is included.
class HealthSnapshot {
  const HealthSnapshot({
    required this.now,
    this.stepsToday = 0,
    this.stepGoal = 4000,
    this.averageSteps,
    this.sleepLastNightMinutes,
    this.averageSleepMinutes,
    this.kcalToday = 0,
    this.readings = const [],
    this.conditions = '',
    this.allergies = '',
  });

  final DateTime now;
  final int stepsToday;
  final int stepGoal;

  /// Average steps a day over the last week (days with steps), if any.
  final int? averageSteps;
  final int? sleepLastNightMinutes;

  /// Average sleep a night over the last week, if any was recorded.
  final int? averageSleepMinutes;
  final int kcalToday;

  /// The latest reading of each kind from the last two weeks.
  final List<HealthReading> readings;

  /// From the medical card: illnesses and conditions, and allergies.
  final String conditions;
  final String allergies;

  /// How long ago a reading may be and still count.
  static const Duration readingsFor = Duration(days: 14);

  /// The latest reading of each kind measured within [readingsFor] of
  /// [now], from [all] (newest first).
  static List<HealthReading> latestReadings(
    List<HealthReading> all,
    DateTime now,
  ) {
    final since = now.subtract(readingsFor);
    final seen = <HealthType>{};
    return [
      for (final r in all)
        if (r.measuredAt.isAfter(since) && seen.add(r.type)) r,
    ];
  }

  /// A reading that needs a doctor now (very high or very low), if any.
  /// No exercise is suggested then: only rest and getting help.
  HealthReading? get urgentReading =>
      readings.where((r) => r.flag == HealthFlag.urgent).firstOrNull;

  /// Readings outside the usual range, but not urgent.
  List<HealthReading> get unusualReadings => [
    for (final r in readings)
      if (r.flag == HealthFlag.high || r.flag == HealthFlag.low) r,
  ];

  static String _hours(int minutes) =>
      '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')} min';

  static String _reading(HealthReading r) {
    final what = switch (r.type) {
      HealthType.bloodPressure => 'Blood pressure ${r.display} mmHg',
      HealthType.bloodSugar => 'Blood sugar ${r.display} mmol/L',
      HealthType.heartRate => 'Heart rate ${r.display} beats a minute',
      HealthType.weight => 'Weight ${r.display} kg',
    };
    final flag = switch (r.flag) {
      HealthFlag.normal => 'usual range',
      HealthFlag.low => 'LOW',
      HealthFlag.high => 'HIGH',
      HealthFlag.urgent => 'VERY HIGH OR LOW',
    };
    return '$what ($flag), measured ${r.measuredAt.day}/${r.measuredAt.month}';
  }

  /// The records as plain lines for the prompt.
  String describe() {
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    return [
      'Time now: $time',
      'Steps today so far: $stepsToday (daily goal $stepGoal)',
      if (averageSteps != null) 'Average steps a day last week: $averageSteps',
      'Sleep last night: ${sleepLastNightMinutes == null ? 'not recorded' : _hours(sleepLastNightMinutes!)}',
      if (averageSleepMinutes != null)
        'Average sleep last week: ${_hours(averageSleepMinutes!)}',
      'Food recorded today: ${kcalToday == 0 ? 'nothing yet' : '$kcalToday kcal'}',
      if (readings.isEmpty) 'Health readings: none in the last two weeks',
      for (final r in readings) _reading(r),
      'Health conditions: ${conditions.trim().isEmpty ? 'none given' : conditions.trim()}',
      'Food allergies: ${allergies.trim().isEmpty ? 'none given' : allergies.trim()}',
    ].join('\n');
  }
}

/// One suggestion: a short title and a sentence or two.
class HealthSuggestion {
  const HealthSuggestion({
    required this.kind,
    required this.title,
    required this.detail,
  });

  factory HealthSuggestion.fromMap(Map<String, dynamic> map) =>
      HealthSuggestion(
        kind: SuggestionKind.values.asNameMap()[map['kind']] ??
            SuggestionKind.activity,
        title: '${map['title'] ?? ''}'.trim(),
        detail: '${map['detail'] ?? ''}'.trim(),
      );

  final SuggestionKind kind;
  final String title;
  final String detail;

  Map<String, dynamic> toMap() => {
    'kind': kind.name,
    'title': title,
    'detail': detail,
  };
}

/// A day's suggestions.
class HealthSuggestions {
  const HealthSuggestions({
    required this.items,
    required this.createdAt,
    this.summary = '',
    this.fromAi = true,
    this.languageCode = 'en',
  });

  factory HealthSuggestions.fromMap(Map<String, dynamic> map) =>
      HealthSuggestions(
        summary: map['summary'] as String? ?? '',
        items: [
          for (final item in (map['items'] as List?) ?? const [])
            HealthSuggestion.fromMap(Map<String, dynamic>.from(item as Map)),
        ],
        createdAt: DateTime.parse(map['createdAt'] as String),
        fromAi: map['fromAi'] as bool? ?? true,
        languageCode: map['languageCode'] as String? ?? 'en',
      );

  /// One encouraging sentence about today.
  final String summary;
  final List<HealthSuggestion> items;
  final DateTime createdAt;

  /// `false`: the app's own simple tips (Gemini could not be reached).
  final bool fromAi;
  final String languageCode;

  /// Read aloud: the summary, then each suggestion.
  String get spoken => [
    if (summary.isNotEmpty) summary,
    for (final s in items) '${s.title}. ${s.detail}',
  ].join(' ');

  Map<String, dynamic> toMap() => {
    'summary': summary,
    'items': [for (final s in items) s.toMap()],
    'createdAt': createdAt.toIso8601String(),
    'fromAi': fromAi,
    'languageCode': languageCode,
  };
}

/// Health and exercise suggestions for an older person, made by Gemini
/// from today's steps, sleep, food, readings and medical card.
///
/// Safety comes first, in the instructions and in the app itself:
/// - only gentle activities suited to older adults (walking, chair
///   exercises, stretching, tai chi, balance holding a chair);
/// - fitted to their conditions and allergies;
/// - never a diagnosis, a medicine change, skipping meals or hard exercise;
/// - a very high or low reading is not sent to Gemini at all: the app
///   tells the user to rest and get help instead (the view model).
class HealthSuggestionService {
  HealthSuggestionService(this._gemini);

  /// The full model first (better advice), then Lite if it is busy.
  factory HealthSuggestionService.standard({
    List<String>? apiKeys,
    http.Client? client,
  }) => HealthSuggestionService(
    GeminiExternal(
      client: client,
      apiKeys: apiKeys,
      models: const ['gemini-flash-latest', 'gemini-flash-lite-latest'],
      timeout: const Duration(seconds: 20),
      attemptsPerModel: 2,
      maxAttempts: 4,
    ),
  );

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  /// At most this many suggestions.
  static const int maxItems = 4;

  static const String system =
      'You are a kind health coach in a phone app for older people (aged '
      '60 and over) in Malaysia. From today\'s records, give 3 or 4 short, '
      'practical suggestions for the rest of today, and one encouraging '
      'summary sentence about how they are doing.\n'
      'Rules:\n'
      '- Activities must be gentle and safe for older adults: slow '
      'walking, chair exercises, stretching while seated or holding a '
      'chair, tai chi, simple balance exercises holding a chair or wall, '
      'light housework or gardening. Never suggest running, jumping, '
      'heavy lifting, exercises on the floor, or anything with a risk of '
      'falling.\n'
      '- Say how long or how many times (for example 10 minutes, or 5 '
      'times each side), and remind them to stop if they feel dizzy, '
      'short of breath or have pain.\n'
      '- Fit the suggestions to their health conditions (for example: '
      'knee or joint pain -> seated exercises; diabetes -> regular meals '
      'and fewer sugary drinks; high blood pressure -> less salty food). '
      'Never suggest a food they are allergic to.\n'
      '- Food ideas use everyday Malaysian food (for example less sugar '
      'in teh tarik, more vegetables, steamed or soup instead of fried). '
      'Never suggest skipping meals, fasting, dieting or eating very '
      'little.\n'
      '- If a reading is HIGH or LOW: suggest resting, measuring again '
      'later and telling their family or doctor if it stays the same; no '
      'brisk exercise today.\n'
      '- Steps already at or above the goal: praise them and suggest rest '
      'or a balance or stretching exercise instead of more walking.\n'
      '- Think about the time of day: no outdoor walks after dark or in '
      'the midday heat (11:00-16:00), suggest morning or evening instead, '
      'and remind them to drink water in hot weather. Late in the '
      'evening, suggest winding down for sleep.\n'
      '- Do not diagnose, do not name or change medicines or doses.\n'
      '- Use simple, warm, respectful words. Each title at most 6 words; '
      'each detail at most 2 short sentences. No emoji, no markdown.\n'
      '- kind is one of: activity, food, sleep, water, checkup, rest.';

  static const Map<String, Object?> _schema = {
    'type': 'object',
    'properties': {
      'summary': {'type': 'string'},
      'items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'kind': {
              'type': 'string',
              'enum': [
                'activity',
                'food',
                'sleep',
                'water',
                'checkup',
                'rest',
              ],
            },
            'title': {'type': 'string'},
            'detail': {'type': 'string'},
          },
          'required': ['kind', 'title', 'detail'],
        },
      },
    },
    'required': ['summary', 'items'],
  };

  /// The prompt for [snapshot]: the records, the language, and (for "New
  /// tips") the titles given before, so different ideas come back.
  static String prompt(
    HealthSnapshot snapshot, {
    String languageCode = 'en',
    List<String> avoid = const [],
  }) {
    final language = languageCode == 'ms' ? 'Malay' : 'English';
    return [
      "Today's records:",
      snapshot.describe(),
      '',
      if (avoid.isNotEmpty)
        'Give different ideas from these earlier ones: ${avoid.join('; ')}.',
      'Write the summary, titles and details in $language.',
    ].join('\n');
  }

  /// Suggestions for [snapshot] in [languageCode] ("en" or "ms"); `null`
  /// when Gemini could not answer.
  Future<HealthSuggestions?> suggest(
    HealthSnapshot snapshot, {
    String languageCode = 'en',
    List<String> avoid = const [],
  }) async {
    if (!isAvailable) return null;
    try {
      final answer = await _gemini.generateJson(
        system: system,
        prompt: prompt(snapshot, languageCode: languageCode, avoid: avoid),
        schema: _schema,
      );
      return read(answer, now: snapshot.now, languageCode: languageCode);
    } on GeminiException catch (e) {
      debugPrint('Health suggestions not made: $e');
      return null;
    }
  }

  /// Gemini's answer as suggestions: empty ones dropped, at most
  /// [maxItems]; `null` when there are none.
  static HealthSuggestions? read(
    Map<String, dynamic> answer, {
    required DateTime now,
    String languageCode = 'en',
  }) {
    final List<HealthSuggestion> items;
    try {
      items = [
        for (final item in (answer['items'] as List?) ?? const [])
          if (item is Map) HealthSuggestion.fromMap(Map<String, dynamic>.from(item)),
      ].where((s) => s.title.isNotEmpty).take(maxItems).toList();
    } catch (_) {
      return null;
    }
    if (items.isEmpty) return null;
    return HealthSuggestions(
      summary: '${answer['summary'] ?? ''}'.trim(),
      items: items,
      createdAt: now,
      languageCode: languageCode,
    );
  }
}
