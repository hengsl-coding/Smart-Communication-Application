import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../External_services/Gemini/gemini.dart';
import '../../repository/Profile Repository/user_profile.dart';
import '../../repository/Health Repository/health_reading.dart';

/// How much the person moves, judged from their steps (no need to ask).
enum Mobility {
  /// Walks easily: about 4,000 steps a day or more.
  active,

  /// Walks a little: about 1,500 to 4,000.
  some,

  /// Mostly sits: under about 1,500.
  limited;

  /// From the average steps a day last week; `null` without any.
  static Mobility? fromSteps(int? averageSteps) => switch (averageSteps) {
    null => null,
    < 1500 => limited,
    < 4000 => some,
    _ => active,
  };
}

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
    this.sleepGoalMinutes = 420,
    this.kcalGoal = 1800,
    this.age,
    this.heightCm,
    this.sex,
    this.mobility,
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

  /// The goals now.
  final int sleepGoalMinutes;
  final int kcalGoal;

  /// "About you" (no name or identity).
  final int? age;
  final int? heightCm;
  final Sex? sex;
  final Mobility? mobility;

  /// The latest weight reading in kg, if any.
  double? get weightKg {
    final w = readings.where((r) => r.type == HealthType.weight).firstOrNull;
    return w?.value;
  }

  /// Body mass index from height and the latest weight.
  double? get bmi {
    final w = weightKg;
    final h = heightCm;
    if (w == null || h == null || h <= 0) return null;
    return w / math.pow(h / 100, 2);
  }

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
      HealthType.bloodOxygen => 'Blood oxygen ${r.display}%',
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
    final bmi = this.bmi;
    return [
      'Time now: $time',
      'Age: ${age ?? 'not given'}',
      'Sex: ${sex?.name ?? 'not given'}',
      'Height: ${heightCm == null ? 'not given' : '$heightCm cm'}',
      if (bmi != null) 'BMI: ${bmi.toStringAsFixed(1)}',
      'Moves (from steps): ${switch (mobility) {
        Mobility.active => 'walks easily',
        Mobility.some => 'walks a little',
        Mobility.limited => 'mostly sits',
        null => 'not known',
      }}',
      'Current goals: $stepGoal steps a day, '
          '${_hours(sleepGoalMinutes)} sleep a night, $kcalGoal kcal food a day',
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

/// Daily goals suggested for the person: steps, sleep and food. Always
/// kept within safe limits for an older adult, whatever Gemini says.
class SuggestedGoals {
  const SuggestedGoals({
    required this.steps,
    required this.sleepMinutes,
    required this.kcal,
    this.reason = '',
  });

  /// [steps], [sleepHours] and [kcal] made safe and rounded: steps to
  /// 500, sleep to half an hour, food to 50 kcal.
  factory SuggestedGoals.safe({
    required num steps,
    required num sleepHours,
    required num kcal,
    String reason = '',
  }) => SuggestedGoals(
    steps: ((steps.clamp(minSteps, maxSteps) / 500).round() * 500),
    sleepMinutes:
        ((sleepHours * 60).clamp(minSleepMinutes, maxSleepMinutes) / 30)
            .round() *
        30,
    kcal: ((kcal.clamp(minKcal, maxKcal) / 50).round() * 50),
    reason: reason.trim(),
  );

  factory SuggestedGoals.fromMap(Map<String, dynamic> map) => SuggestedGoals(
    steps: (map['steps'] as num).toInt(),
    sleepMinutes: (map['sleepMinutes'] as num).toInt(),
    kcal: (map['kcal'] as num).toInt(),
    reason: map['reason'] as String? ?? '',
  );

  static const int minSteps = 1000;
  static const int maxSteps = 10000;
  static const int minSleepMinutes = 360;
  static const int maxSleepMinutes = 540;
  static const int minKcal = 1200;
  static const int maxKcal = 2600;

  final int steps;
  final int sleepMinutes;
  final int kcal;

  /// Why these goals, in a sentence or two (empty: the app's own).
  final String reason;

  /// Goals from a simple rule, when Gemini cannot be reached:
  /// - steps by how much they move (fewer from 80), building on what they
  ///   walk now;
  /// - 7.5 hours of sleep (7-8 h is advised from 65);
  /// - food from weight, height, age and sex (Mifflin-St Jeor) times how
  ///   much they move; 1,800 kcal without them.
  static SuggestedGoals basic(HealthSnapshot s) {
    var base = switch (s.mobility) {
      Mobility.active => 5000,
      Mobility.some => 3000,
      Mobility.limited => 1500,
      null => 4000,
    };
    if ((s.age ?? 0) >= 80) base = math.min(base, 3000);
    final average = s.averageSteps;
    final steps = average == null
        ? base
        : average < base
        ? math.min(average + 1000, base)
        : average;
    final w = s.weightKg;
    final h = s.heightCm;
    final age = s.age;
    final sex = s.sex;
    num kcal = 1800;
    if (w != null && h != null && age != null && sex != null) {
      final rest = 10 * w + 6.25 * h - 5 * age + (sex == Sex.male ? 5 : -161);
      kcal =
          rest *
          switch (s.mobility) {
            Mobility.active => 1.45,
            Mobility.some => 1.375,
            Mobility.limited => 1.2,
            null => 1.3,
          };
    }
    return SuggestedGoals.safe(steps: steps, sleepHours: 7.5, kcal: kcal);
  }

  Map<String, dynamic> toMap() => {
    'steps': steps,
    'sleepMinutes': sleepMinutes,
    'kcal': kcal,
    'reason': reason,
  };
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
        kind:
            SuggestionKind.values.asNameMap()[map['kind']] ??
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
    this.goals,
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
        goals: map['goals'] is Map
            ? SuggestedGoals.fromMap(Map<String, dynamic>.from(map['goals']))
            : null,
      );

  /// One encouraging sentence about today.
  final String summary;
  final List<HealthSuggestion> items;
  final DateTime createdAt;

  /// `false`: the app's own simple tips (Gemini could not be reached).
  final bool fromAi;
  final String languageCode;

  /// Daily goals suited to the person, to choose from.
  final SuggestedGoals? goals;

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
    'goals': goals?.toMap(),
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

  /// Lite first (the full model is often busy or out of free quota),
  /// then the full model, at most 4 tries of 15 s.
  factory HealthSuggestionService.standard({
    List<String>? apiKeys,
    http.Client? client,
  }) => HealthSuggestionService(
    GeminiExternal(
      client: client,
      apiKeys: apiKeys,
      models: const ['gemini-flash-lite-latest', 'gemini-flash-latest'],
      timeout: const Duration(seconds: 15),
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
      'summary sentence about how they are doing. Also suggest daily '
      'goals that fit them: steps, hours of sleep and food (kcal).\n'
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
      '- kind is one of: activity, food, sleep, water, checkup, rest.\n'
      'Goals:\n'
      '- Fit them to the age, sex, height, weight (BMI), how much they '
      'move, their conditions and what they walk and sleep now. Build up '
      'slowly: at most about 1000 steps more than they walk now.\n'
      '- steps between 1000 and 10000 a day (fewer for someone who mostly '
      'sits, has joint pain, or is over 80); sleepHours 7 to 8 for people '
      'over 65 (between 6 and 9); kcal between 1200 and 2600, not a diet '
      'for weight loss.\n'
      '- reason: one or two short sentences on why these goals fit them.';

  static const Map<String, Object?> _schema = {
    'type': 'object',
    'properties': {
      'summary': {'type': 'string'},
      'goals': {
        'type': 'object',
        'properties': {
          'steps': {'type': 'integer'},
          'sleepHours': {'type': 'number'},
          'kcal': {'type': 'integer'},
          'reason': {'type': 'string'},
        },
        'required': ['steps', 'sleepHours', 'kcal', 'reason'],
      },
      'items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'kind': {
              'type': 'string',
              'enum': ['activity', 'food', 'sleep', 'water', 'checkup', 'rest'],
            },
            'title': {'type': 'string'},
            'detail': {'type': 'string'},
          },
          'required': ['kind', 'title', 'detail'],
        },
      },
    },
    'required': ['summary', 'items', 'goals'],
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
      return read(
        answer,
        now: snapshot.now,
        languageCode: languageCode,
        fallbackGoals: SuggestedGoals.basic(snapshot),
      );
    } on GeminiException catch (e) {
      debugPrint('Health suggestions not made: $e');
      return null;
    }
  }

  /// Gemini's answer as suggestions: empty ones dropped, at most
  /// [maxItems]; `null` when there are none.
  ///
  /// The goals are kept within safe limits; without them in the answer,
  /// [fallbackGoals] are used.
  static HealthSuggestions? read(
    Map<String, dynamic> answer, {
    required DateTime now,
    String languageCode = 'en',
    SuggestedGoals? fallbackGoals,
  }) {
    final List<HealthSuggestion> items;
    try {
      items = [
        for (final item in (answer['items'] as List?) ?? const [])
          if (item is Map)
            HealthSuggestion.fromMap(Map<String, dynamic>.from(item)),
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
      goals: _goals(answer['goals']) ?? fallbackGoals,
    );
  }

  static SuggestedGoals? _goals(Object? value) {
    if (value is! Map) return null;
    final steps = value['steps'];
    final sleep = value['sleepHours'];
    final kcal = value['kcal'];
    if (steps is! num || sleep is! num || kcal is! num) return null;
    return SuggestedGoals.safe(
      steps: steps,
      sleepHours: sleep,
      kcal: kcal,
      reason: '${value['reason'] ?? ''}',
    );
  }
}
