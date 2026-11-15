import '../../service/Cloud Database Service/cloud_database.dart';
import 'wellbeing_summary.dart';

export 'wellbeing_summary.dart';

/// Shared well-being summaries. The elderly user's phone publishes theirs;
/// a caregiver reads it only through an accepted link on which the elderly
/// user switched sharing on (security rules).
class WellbeingRepository {
  WellbeingRepository(this.cloudDatabaseService);

  final CloudDatabaseService cloudDatabaseService;

  static const String collection = 'wellbeing_summaries';

  static String _path(String elderlyUserId) => '$collection/$elderlyUserId';

  Future<void> publish(WellbeingSummary summary) => cloudDatabaseService
      .setDocument(_path(summary.elderlyUserId), summary.toMap());

  /// Removes the shared summary, for example when sharing is switched off
  /// for every caregiver.
  Future<void> remove(String elderlyUserId) =>
      cloudDatabaseService.deleteDocument(_path(elderlyUserId));

  Stream<WellbeingSummary?> watch(String elderlyUserId) => cloudDatabaseService
      .watchDocument(_path(elderlyUserId))
      .map((map) => map == null ? null : WellbeingSummary.fromMap(map));
}
