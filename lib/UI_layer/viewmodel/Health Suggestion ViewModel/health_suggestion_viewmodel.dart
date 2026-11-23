import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Health Repository/health_reading.dart';
import '../../../Data_layer/service/Health Suggestion Service/health_suggestion.dart';
import '../../../Data_layer/service/Local Database Service/local_database.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/service/Health Suggestion Service/health_suggestion.dart';

/// Gemini's suggestions for [snapshot], avoiding the titles in [avoid];
/// `null` when it could not answer.
typedef SuggestHealth = Future<HealthSuggestions?> Function(
  HealthSnapshot snapshot, {
  List<String> avoid,
});

/// "Today's tips for you" on the Health tab: health and exercise
/// suggestions suited to an older person, made by Gemini from today's
/// records.
///
/// - Made once a day and kept on the phone, so opening the tab does not
///   ask Gemini every time; "New tips" asks again for different ideas.
/// - A very high or low reading ([urgentReading]) is never sent to Gemini:
///   the user is told to rest and call their doctor or family instead.
/// - Without Gemini (no key, offline, busy), a few simple tips from the
///   records are shown and marked as such.
class HealthSuggestionViewModel extends ChangeNotifier {
  HealthSuggestionViewModel({
    required this._storage,
    required this._snapshot,
    required this._strings,
    this._suggest,
    this._languageCode,
    this._setGoals,
  });

  /// Sets the daily goals the user chose.
  final Future<void> Function({int? steps, int? sleepMinutes, int? kcal})?
  _setGoals;

  final LocalDatabaseService _storage;

  /// Today's records.
  final HealthSnapshot Function() _snapshot;
  final AppLocalizations Function() _strings;

  /// Gemini; `null` where unavailable (no key).
  final SuggestHealth? _suggest;

  /// The app's language ("en" or "ms").
  final String Function()? _languageCode;

  String? _userId;
  HealthSuggestions? _suggestions;
  HealthReading? _urgent;
  bool _loading = false;

  HealthSuggestions? get suggestions => _suggestions;

  /// A reading that needs a doctor now; suggestions are not shown then.
  HealthReading? get urgentReading => _urgent;

  bool get loading => _loading;

  /// Whether Gemini can make the suggestions.
  bool get aiAvailable => _suggest != null;

  String get _language => _languageCode?.call() ?? 'en';

  static String _key(String userId) => 'health_suggestions_$userId';

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _userId = elderlyUserId;
    _suggestions = elderlyUserId == null ? null : _saved(elderlyUserId);
    _urgent = null;
    notifyListeners();
  }

  HealthSuggestions? _saved(String userId) {
    final raw = _storage.getValue(_key(userId));
    if (raw == null) return null;
    try {
      return HealthSuggestions.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Uses the suggested goals the user ticked: [steps], [sleep], [food].
  Future<bool> useGoals({
    bool steps = true,
    bool sleep = true,
    bool food = true,
  }) async {
    final goals = _suggestions?.goals;
    final set = _setGoals;
    if (goals == null || set == null || !(steps || sleep || food)) {
      return false;
    }
    await set(
      steps: steps ? goals.steps : null,
      sleepMinutes: sleep ? goals.sleepMinutes : null,
      kcal: food ? goals.kcal : null,
    );
    notifyListeners();
    return true;
  }

  /// "About you" changed: new suggestions and goals that fit.
  Future<void> profileChanged() => load(refresh: true, differentIdeas: false);

  /// Shows today's suggestions: the ones already made today (in this
  /// language, from Gemini), otherwise new ones. [refresh] ("New tips")
  /// always asks again, for different ideas unless not [differentIdeas].
  Future<void> load({bool refresh = false, bool differentIdeas = true}) async {
    final userId = _userId;
    if (userId == null || _loading) return;
    final snapshot = _snapshot();
    _urgent = snapshot.urgentReading;
    if (_urgent != null) {
      notifyListeners();
      return;
    }
    final current = _suggestions;
    if (!refresh &&
        current != null &&
        _sameDay(current.createdAt, snapshot.now) &&
        current.languageCode == _language &&
        (current.fromAi || !aiAvailable)) {
      notifyListeners();
      return;
    }
    final suggest = _suggest;
    if (suggest == null) {
      _suggestions = basicTips(snapshot, _strings(), languageCode: _language);
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    HealthSuggestions? made;
    try {
      made = await suggest(
        snapshot,
        avoid: refresh && differentIdeas && current != null && current.fromAi
            ? [for (final s in current.items) s.title]
            : const [],
      );
    } catch (e) {
      debugPrint('Health suggestions not made: $e');
    }
    if (userId != _userId) return;
    _loading = false;
    if (made != null) {
      _suggestions = made;
      await _storage.setValue(_key(userId), jsonEncode(made.toMap()));
    } else if (current == null || !current.fromAi || !refresh) {
      // Keep Gemini's earlier tips if "New tips" failed.
      _suggestions = basicTips(snapshot, _strings(), languageCode: _language);
    }
    notifyListeners();
  }

  /// A few simple tips from the records, for when Gemini cannot be
  /// reached: walk or rest, balance or stretching, sleep, food and water.
  static HealthSuggestions basicTips(
    HealthSnapshot s,
    AppLocalizations l10n, {
    String languageCode = 'en',
  }) {
    final items = <HealthSuggestion>[
      if (s.unusualReadings.isNotEmpty)
        HealthSuggestion(
          kind: SuggestionKind.checkup,
          title: l10n.healthTipCheckTitle,
          detail: l10n.healthTipCheckDetail,
        )
      else if (s.stepsToday >= s.stepGoal)
        HealthSuggestion(
          kind: SuggestionKind.activity,
          title: l10n.healthTipGoalTitle,
          detail: l10n.healthTipGoalDetail,
        )
      else
        HealthSuggestion(
          kind: SuggestionKind.activity,
          title: l10n.healthTipWalkTitle,
          detail: l10n.healthTipWalkDetail,
        ),
      HealthSuggestion(
        kind: SuggestionKind.activity,
        title: l10n.healthTipStretchTitle,
        detail: l10n.healthTipStretchDetail,
      ),
      if (s.sleepLastNightMinutes != null && s.sleepLastNightMinutes! < 360)
        HealthSuggestion(
          kind: SuggestionKind.sleep,
          title: l10n.healthTipSleepTitle,
          detail: l10n.healthTipSleepDetail,
        )
      else
        HealthSuggestion(
          kind: SuggestionKind.food,
          title: l10n.healthTipFoodTitle,
          detail: l10n.healthTipFoodDetail,
        ),
      HealthSuggestion(
        kind: SuggestionKind.water,
        title: l10n.healthTipWaterTitle,
        detail: l10n.healthTipWaterDetail,
      ),
    ];
    return HealthSuggestions(
      items: items,
      createdAt: s.now,
      fromAi: false,
      languageCode: languageCode,
      goals: SuggestedGoals.basic(s),
    );
  }
}
