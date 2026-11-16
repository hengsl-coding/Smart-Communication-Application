import '../../../External_services/Live Updates/live_updates.dart';

/// The status-bar countdown to the next reminder (Android 16 Live Updates).
class LiveUpdateService {
  LiveUpdateService(this._external);

  final LiveUpdatesExternal _external;

  /// Shown from this long before a reminder until it rings.
  static const Duration lead = Duration(minutes: 15);

  /// Counts down to [dueAt] from [lead] before it (now, if later).
  Future<void> showCountdown({
    required String title,
    required String text,
    required DateTime dueAt,
  }) => _external.schedule(
    title: title,
    text: text,
    startAt: dueAt.subtract(lead),
    dueAt: dueAt,
  );

  Future<void> clear() => _external.cancel();
}
