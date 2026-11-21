import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One food in the reference table: names, words that match it, and its
/// energy and macronutrients per 100 g (see assets/data/README.md).
class FoodReference {
  const FoodReference({
    required this.id,
    required this.tkpiId,
    required this.nameEn,
    required this.nameMs,
    required this.aliases,
    required this.kcalPer100g,
    this.proteinG = 0,
    this.fatG = 0,
    this.carbsG = 0,
    this.sourceName = '',
    this.note = '',
  });

  final int id;

  /// Row id in the Indonesian Food Composition Table (traceability).
  final int tkpiId;
  final String nameEn;
  final String nameMs;
  final List<String> aliases;
  final double kcalPer100g;
  final double proteinG;
  final double fatG;
  final double carbsG;

  /// The food's name in the source table.
  final String sourceName;
  final String note;

  /// The name in the app's language ("ms" or English).
  String nameIn(String languageCode) => languageCode == 'ms' ? nameMs : nameEn;

  /// Calories in [grams] of this food.
  int kcalFor(num grams) => (kcalPer100g * grams / 100).round();
}

/// The food calorie reference table (100 everyday foods, from the
/// Indonesian Food Composition Table, CC0). Loaded once from the app's
/// assets; finds a food by name in English or Malay, or by a matching word.
class FoodDatabaseService {
  FoodDatabaseService({Future<String> Function()? load})
    : _load = load ?? (() => rootBundle.loadString(asset));

  static const String asset = 'assets/data/food_calories.csv';

  final Future<String> Function() _load;
  Future<List<FoodReference>>? _foods;

  /// Every food in the table (empty if it cannot be read).
  Future<List<FoodReference>> foods() => _foods ??= () async {
    try {
      return parse(await _load());
    } catch (e) {
      debugPrint('Food table not loaded: $e');
      return const <FoodReference>[];
    }
  }();

  /// The food a name means ("Nasi lemak with egg" → coconut milk rice),
  /// or `null` when the table has no such food.
  Future<FoodReference?> match(String name) async {
    final query = _words(name);
    if (query.isEmpty) return null;
    FoodReference? best;
    var bestScore = 0.0;
    for (final food in await foods()) {
      final score = _score(query, food);
      if (score > bestScore) {
        best = food;
        bestScore = score;
      }
    }
    return bestScore >= _enough ? best : null;
  }

  /// Foods whose name or matching words contain [text], best first.
  Future<List<FoodReference>> search(String text, {int limit = 6}) async {
    final query = _words(text);
    if (query.isEmpty) return const [];
    final scored = <(double, FoodReference)>[];
    for (final food in await foods()) {
      var score = _score(query, food);
      // While typing: the start of a name counts too ("nas" → nasi).
      if (score < _enough &&
          _names(food).any((n) => n.join(' ').startsWith(query.join(' ')))) {
        score = _enough;
      }
      if (score >= _enough) scored.add((score, food));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, food) in scored.take(limit)) food];
  }

  static const double _enough = 40;

  /// How well [query] names [food]: the same name scores highest; a name
  /// that contains one of the food's names counts when that covers most
  /// of it ("fried chicken thigh" → fried chicken, but not "chicken rice"
  /// → rice).
  static double _score(List<String> query, FoodReference food) {
    var best = 0.0;
    for (final name in _names(food)) {
      if (name.isEmpty) continue;
      if (_same(name, query)) return 100;
      if (_contains(query, name) && name.length / query.length > 0.5) {
        best = _max(best, 60 + 10 * name.length / query.length);
      } else if (_contains(name, query) && query.length / name.length > 0.5) {
        best = _max(best, 50);
      }
    }
    return best;
  }

  static double _max(double a, double b) => a > b ? a : b;

  static Iterable<List<String>> _names(FoodReference food) => [
    _words(food.nameEn),
    _words(food.nameMs),
    for (final alias in food.aliases) _words(alias),
  ];

  static bool _same(List<String> a, List<String> b) =>
      a.length == b.length && _contains(a, b);

  /// Whether the words of [part] appear together, in order, in [whole].
  static bool _contains(List<String> whole, List<String> part) {
    if (part.isEmpty || part.length > whole.length) return false;
    for (var i = 0; i + part.length <= whole.length; i++) {
      var all = true;
      for (var j = 0; j < part.length; j++) {
        if (whole[i + j] != part[j]) {
          all = false;
          break;
        }
      }
      if (all) return true;
    }
    return false;
  }

  /// Words that do not tell foods apart.
  static const Set<String> _ignored = {
    'a',
    'an',
    'the',
    'with',
    'and',
    'of',
    'in',
    'on',
    'plate',
    'bowl',
    'cup',
    'glass',
    'piece',
    'pieces',
    'serving',
    'dengan',
    'dan',
    'satu',
    'sepinggan',
    'semangkuk',
    'secawan',
    'segelas',
    'sahaja',
    'only',
  };

  /// Lower case words, without punctuation, brackets or filler words.
  static List<String> _words(String text) => [
    for (final w
        in text
            .toLowerCase()
            .replaceAll(RegExp(r'\([^)]*\)'), ' ')
            .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
            .split(RegExp(r'\s+')))
      if (w.isNotEmpty && !_ignored.contains(w)) w,
  ];

  /// Reads the table (a CSV with a header row).
  static List<FoodReference> parse(String csv) {
    final lines = csv
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return const [];
    final header = _cells(lines.first);
    int col(String name) => header.indexOf(name);
    final foods = <FoodReference>[];
    for (final line in lines.skip(1)) {
      final c = _cells(line);
      String at(String name) {
        final i = col(name);
        return i >= 0 && i < c.length ? c[i].trim() : '';
      }

      final kcal = double.tryParse(at('kcal_per_100g'));
      if (kcal == null) continue;
      foods.add(
        FoodReference(
          id: int.tryParse(at('id')) ?? foods.length + 1,
          tkpiId: int.tryParse(at('tkpi_id')) ?? 0,
          nameEn: at('name_en'),
          nameMs: at('name_ms'),
          aliases: [
            for (final a in at('aliases').split(';'))
              if (a.trim().isNotEmpty) a.trim(),
          ],
          kcalPer100g: kcal,
          proteinG: double.tryParse(at('protein_g')) ?? 0,
          fatG: double.tryParse(at('fat_g')) ?? 0,
          carbsG: double.tryParse(at('carbs_g')) ?? 0,
          sourceName: at('tkpi_name'),
          note: at('note'),
        ),
      );
    }
    return foods;
  }

  /// One CSV line's cells (double quotes may wrap a cell with commas).
  static List<String> _cells(String line) {
    final cells = <String>[];
    final current = StringBuffer();
    var quoted = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (quoted) {
        if (ch == '"' && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else if (ch == '"') {
          quoted = false;
        } else {
          current.write(ch);
        }
      } else if (ch == '"') {
        quoted = true;
      } else if (ch == ',') {
        cells.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    cells.add(current.toString());
    return cells;
  }
}
