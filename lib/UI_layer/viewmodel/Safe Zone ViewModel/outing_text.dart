import '../../../Data_layer/repository/Live Location Repository/live_location.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/repository/Live Location Repository/live_location.dart'
    show OutingKind, LiveLocation;

/// Wording for "I'm out" (shared by the elderly user's Safe Zone screen and
/// the caregiver's view), and how an outing is noted on a Safe-Zone exit
/// alert ([SafetyEvent.detail]).
abstract final class OutingText {
  static String label(AppLocalizations l10n, OutingKind kind) => switch (kind) {
    OutingKind.shopping => l10n.outingShopping,
    OutingKind.meal => l10n.outingMeal,
    OutingKind.clinic => l10n.outingClinic,
    OutingKind.exercise => l10n.outingExercise,
    OutingKind.visiting => l10n.outingVisiting,
    OutingKind.prayer => l10n.outingPrayer,
    OutingKind.other => l10n.outingOther,
  };

  static const String _prefix = 'outing:';

  /// The alert's detail while the user said they are out.
  static String detailFor(OutingKind kind) => '$_prefix${kind.name}';

  /// The outing noted on an alert, if any.
  static OutingKind? fromDetail(String? detail) {
    if (detail == null || !detail.startsWith(_prefix)) return null;
    final name = detail.substring(_prefix.length);
    return OutingKind.values.where((k) => k.name == name).firstOrNull;
  }
}
