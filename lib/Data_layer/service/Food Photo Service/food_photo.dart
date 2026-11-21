import 'package:flutter/foundation.dart';

import '../../../External_services/Gemini/gemini.dart';

/// One food Gemini saw in a photo, with its estimated calories.
class FoodGuess {
  const FoodGuess({required this.name, required this.kcal});

  final String name;
  final int kcal;
}

/// What Gemini made of a meal photo.
class FoodPhotoEstimate {
  const FoodPhotoEstimate({required this.isFood, required this.items});

  /// `false` when the photo shows no food or drink.
  final bool isFood;

  /// Each food or drink seen, one serving as shown.
  final List<FoodGuess> items;

  int get totalKcal => items.fold(0, (sum, f) => sum + f.kcal);
}

/// Estimates the calories in a photo of a meal with Gemini (the Health
/// tab's "Take a photo of your food"). The answer is a guide the user
/// checks and can correct before it is saved; the photo itself is not
/// kept.
class FoodPhotoService {
  FoodPhotoService(this._gemini);

  /// A gateway suited to a photo: the full model first (better at seeing
  /// food), and a longer wait than for text.
  factory FoodPhotoService.standard({List<String>? apiKeys}) =>
      FoodPhotoService(
        GeminiExternal(
          apiKeys: apiKeys,
          models: const ['gemini-flash-latest', 'gemini-flash-lite-latest'],
          timeout: const Duration(seconds: 25),
          maxAttempts: 3,
        ),
      );

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  /// At most this many foods from one photo.
  static const int maxItems = 6;

  static const String _system =
      'You estimate the calories in a photo of a meal for an older person '
      'in Malaysia. Name each food or drink you can see (Malaysian dishes '
      'by their usual names, for example nasi lemak, roti canai, teh '
      'tarik) and estimate the calories of the portion shown, as a whole '
      'number. Be realistic for home and hawker portions. Leave out '
      'plates, cutlery and anything that is not eaten. If the photo shows '
      'no food or drink, set isFood to false and give no items.';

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
            'kcal': {'type': 'integer'},
          },
          'required': ['name', 'kcal'],
        },
      },
    },
    'required': ['isFood', 'items'],
  };

  /// The foods in [photo] (a JPEG), with names in [languageCode] ("en" or
  /// "ms"); `null` when Gemini could not be reached.
  Future<FoodPhotoEstimate?> estimate(
    Uint8List photo, {
    String languageCode = 'en',
  }) async {
    if (!isAvailable || photo.isEmpty) return null;
    final language = languageCode == 'ms' ? 'Malay' : 'English';
    try {
      final answer = await _gemini.generateJson(
        system: _system,
        prompt:
            'What food and drink is in this photo, and how many calories? '
            'Write the names in $language (keep dish names people know).',
        schema: _schema,
        media: (mimeType: 'image/jpeg', bytes: photo),
      );
      return _read(answer);
    } on GeminiException catch (e) {
      debugPrint('Food photo not estimated: $e');
      return null;
    }
  }

  static FoodPhotoEstimate? _read(Map<String, dynamic> answer) {
    final items = <FoodGuess>[];
    for (final raw in answer['items'] as List? ?? const []) {
      if (raw is! Map) continue;
      final name = (raw['name'] as String? ?? '').trim();
      final kcal = (raw['kcal'] as num?)?.round();
      // A name and a believable amount for one serving.
      if (name.isEmpty || kcal == null || kcal < 0 || kcal > 3000) continue;
      items.add(FoodGuess(name: name, kcal: kcal));
      if (items.length == maxItems) break;
    }
    final isFood = answer['isFood'] != false && items.isNotEmpty;
    return FoodPhotoEstimate(isFood: isFood, items: isFood ? items : const []);
  }
}
