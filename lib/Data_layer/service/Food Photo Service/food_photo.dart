import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../External_services/Gemini/gemini.dart';
import '../Food Database Service/food_database.dart';

/// How a food's calories were checked against the food table.
enum FoodCheck {
  /// Gemini and the food table agree (within [FoodPhotoService.agreeWithin]);
  /// the table's value is used.
  matches,

  /// Gemini and the food table disagree; both are shown and the user
  /// chooses (the table's value first).
  differs,

  /// The food is not in the table (or no weight was given): Gemini's
  /// estimate only.
  aiOnly,
}

/// One food Gemini saw in a photo, with its calories and how they were
/// checked against the food table.
class FoodGuess {
  const FoodGuess({
    required this.name,
    required this.kcal,
    this.grams,
    this.aiKcal,
    this.check = FoodCheck.aiOnly,
    this.reference,
  });

  final String name;

  /// The calories to save (the table's when checked, otherwise Gemini's).
  final int kcal;

  /// Gemini's estimate of the portion's weight.
  final int? grams;

  /// Gemini's own calories, kept when the table's are used.
  final int? aiKcal;

  final FoodCheck check;

  /// The matching food in the table, if any.
  final FoodReference? reference;

  /// The table's calories for this portion, if checked.
  int? get tableKcal =>
      reference == null || grams == null ? null : reference!.kcalFor(grams!);

  FoodGuess copyWith({String? name, int? kcal}) => FoodGuess(
    name: name ?? this.name,
    kcal: kcal ?? this.kcal,
    grams: grams,
    aiKcal: aiKcal,
    check: check,
    reference: reference,
  );
}

/// What Gemini made of a meal photo, checked against the food table.
class FoodPhotoEstimate {
  const FoodPhotoEstimate({required this.isFood, required this.items});

  /// `false` when the photo shows no food or drink.
  final bool isFood;

  /// Each food or drink seen, one serving as shown.
  final List<FoodGuess> items;

  int get totalKcal => items.fold(0, (sum, f) => sum + f.kcal);
}

/// Estimates the calories in a photo of a meal (the Health tab's "Take a
/// photo of your food"), in two steps:
/// 1. Gemini names each food and estimates its weight and calories;
/// 2. each food is looked up in the food table (100 everyday foods with
///    calories per 100 g), and the table's calories for that weight are
///    compared with Gemini's: close enough → the table's value, far apart
///    → both for the user to choose, not in the table → Gemini's.
/// The user checks and can correct the result before it is saved; the
/// photo itself is not kept.
class FoodPhotoService {
  FoodPhotoService(this._gemini, {this.database});

  /// A gateway suited to a meal photo, tuned for speed: the Lite model
  /// first (about 1.5 s, and it reads food well), each model once, then
  /// the full model and Lite again if one is busy, waiting at most 15 s
  /// each. The full model first was often "busy" (HTTP 503) or slow.
  factory FoodPhotoService.standard({
    List<String>? apiKeys,
    http.Client? client,
    FoodDatabaseService? database,
  }) => FoodPhotoService(
    GeminiExternal(
      client: client,
      apiKeys: apiKeys,
      models: const [
        'gemini-flash-lite-latest',
        'gemini-flash-latest',
        'gemini-flash-lite-latest',
      ],
      timeout: const Duration(seconds: 15),
      attemptsPerModel: 1,
      maxAttempts: 3,
    ),
    database: database,
  );

  final GeminiExternal _gemini;

  /// The food table to check Gemini against; `null`: Gemini only.
  final FoodDatabaseService? database;

  bool get isAvailable => _gemini.isConfigured;

  /// At most this many foods from one photo.
  static const int maxItems = 6;

  /// Gemini and the table "agree" when within this share of the table's
  /// value.
  static const double agreeWithin = 0.30;

  static const String _system =
      'You estimate the calories in a photo of a meal for an older person '
      'in Malaysia. Name each food or drink you can see separately (for '
      'example nasi lemak, fried chicken, teh tarik; Malaysian dishes by '
      'their usual names). For each, estimate the weight of the portion '
      'shown in grams and its calories, as whole numbers. Be realistic for '
      'home and hawker portions. Leave out plates, cutlery and anything '
      'that is not eaten. If the photo shows no food or drink, set isFood '
      'to false and give no items.';

  static const Map<String, Object?> _schema = {
    'type': 'object',
    'properties': {
      'isFood': {'type': 'boolean'},
      'items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string'},
            'grams': {'type': 'integer'},
            'kcal': {'type': 'integer'},
          },
          'required': ['name', 'grams', 'kcal'],
        },
      },
    },
    'required': ['isFood', 'items'],
  };

  /// The foods in [photo] (a JPEG), with names in [languageCode] ("en" or
  /// "ms"), checked against the food table; `null` when Gemini could not
  /// be reached.
  Future<FoodPhotoEstimate?> estimate(
    Uint8List photo, {
    String languageCode = 'en',
  }) async {
    if (!isAvailable || photo.isEmpty) return null;
    final language = languageCode == 'ms' ? 'Malay' : 'English';
    final Map<String, dynamic> answer;
    try {
      answer = await _gemini.generateJson(
        system: _system,
        prompt:
            'What food and drink is in this photo, how much of each, and '
            'how many calories? Write the names in $language (keep dish '
            'names people know).',
        schema: _schema,
        media: (mimeType: 'image/jpeg', bytes: photo),
      );
    } on GeminiException catch (e) {
      debugPrint('Food photo not estimated: $e');
      return null;
    }
    final read = _read(answer);
    if (read == null || !read.isFood) return read;
    return FoodPhotoEstimate(
      isFood: true,
      items: [for (final item in read.items) await crossCheck(item)],
    );
  }

  /// Checks one of Gemini's foods against the food table.
  Future<FoodGuess> crossCheck(FoodGuess guess) async {
    final grams = guess.grams;
    final table = database;
    if (table == null || grams == null || grams <= 0) return guess;
    final FoodReference? reference;
    try {
      reference = await table.match(guess.name);
    } catch (e) {
      debugPrint('Food table not checked: $e');
      return guess;
    }
    if (reference == null) return guess;
    final tableKcal = reference.kcalFor(grams);
    final apart =
        (guess.kcal - tableKcal).abs() / (tableKcal < 1 ? 1 : tableKcal);
    return FoodGuess(
      name: guess.name,
      // The table's value either way; the user can pick Gemini's.
      kcal: tableKcal,
      grams: grams,
      aiKcal: guess.kcal,
      check: apart <= agreeWithin ? FoodCheck.matches : FoodCheck.differs,
      reference: reference,
    );
  }

  static FoodPhotoEstimate? _read(Map<String, dynamic> answer) {
    final items = <FoodGuess>[];
    for (final raw in answer['items'] as List? ?? const []) {
      if (raw is! Map) continue;
      final name = (raw['name'] as String? ?? '').trim();
      final kcal = (raw['kcal'] as num?)?.round();
      final grams = (raw['grams'] as num?)?.round();
      // A name and a believable amount for one serving.
      if (name.isEmpty || kcal == null || kcal < 0 || kcal > 3000) continue;
      items.add(
        FoodGuess(
          name: name,
          kcal: kcal,
          grams: grams != null && grams > 0 && grams <= 3000 ? grams : null,
        ),
      );
      if (items.length == maxItems) break;
    }
    final isFood = answer['isFood'] != false && items.isNotEmpty;
    return FoodPhotoEstimate(isFood: isFood, items: isFood ? items : const []);
  }
}
