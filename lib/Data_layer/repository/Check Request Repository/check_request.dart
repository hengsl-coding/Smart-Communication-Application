import '../../service/Cloud Database Service/cloud_database.dart';
import '../Caregiver Link Repository/caregiver_link_model.dart';

/// The elderly user's answer to "Are you OK?".
enum CheckAnswer { ok, help }

/// A caregiver's "Are you OK?" to the elderly user of a link
/// (`check_requests/{linkId}`: one per link, the newest question).
class CheckRequest {
  const CheckRequest({
    required this.linkId,
    required this.elderlyUserId,
    required this.caregiverUserId,
    required this.caregiverName,
    required this.requestedAt,
    this.answer,
    this.answeredAt,
  });

  factory CheckRequest.fromMap(Map<String, dynamic> map) => CheckRequest(
    linkId: map['linkId'] as String,
    elderlyUserId: map['elderlyUserId'] as String,
    caregiverUserId: map['caregiverUserId'] as String,
    caregiverName: map['caregiverName'] as String? ?? '',
    requestedAt: DateTime.parse(map['requestedAt'] as String),
    answer: CheckAnswer.values
        .where((a) => a.name == map['answer'])
        .firstOrNull,
    answeredAt: DateTime.tryParse(map['answeredAt'] as String? ?? ''),
  );

  final String linkId;
  final String elderlyUserId;
  final String caregiverUserId;
  final String caregiverName;
  final DateTime requestedAt;
  final CheckAnswer? answer;
  final DateTime? answeredAt;

  bool get isAnswered => answer != null;
}

/// "Are you OK?" between a caregiver and the elderly user they are linked
/// with. The caregiver asks; only the elderly user answers (rules).
class CheckRequestRepository {
  CheckRequestRepository(this.cloudDatabaseService);

  final CloudDatabaseService cloudDatabaseService;

  static const String collection = 'check_requests';

  Future<void> ask(CaregiverLink link, DateTime at) =>
      cloudDatabaseService.setDocument('$collection/${link.linkId}', {
        'linkId': link.linkId,
        'elderlyUserId': link.elderlyUserId,
        'caregiverUserId': link.caregiverUserId,
        'caregiverName': link.caregiverName,
        'requestedAt': at.toIso8601String(),
        'answer': null,
        'answeredAt': null,
      });

  /// Answers [request], the question the user saw. `answeredFor` names
  /// it: the rules accept the answer only while that question is still
  /// the one stored, so an old card never answers a newer question. Also
  /// checked here first.
  Future<bool> answer(
    CheckRequest request,
    CheckAnswer answer,
    DateTime at,
  ) async {
    final path = '$collection/${request.linkId}';
    final current = await cloudDatabaseService.getDocument(path);
    final askedAt = request.requestedAt.toIso8601String();
    if (current == null ||
        current['requestedAt'] != askedAt ||
        current['answer'] != null) {
      return false;
    }
    await cloudDatabaseService.updateDocument(path, {
      'answer': answer.name,
      'answeredAt': at.toIso8601String(),
      'answeredFor': askedAt,
    });
    return true;
  }

  /// Removes the question of a link that ended, so it is neither shown
  /// nor answered any more.
  Future<void> close(String linkId) =>
      cloudDatabaseService.deleteDocument('$collection/$linkId');

  /// The elderly user's questions, from all their caregivers.
  Stream<List<CheckRequest>> watchForElderly(String elderlyUserId) =>
      cloudDatabaseService
          .watchWhere(collection, 'elderlyUserId', elderlyUserId)
          .map((list) => list.map(CheckRequest.fromMap).toList());

  /// The caregiver's questions, to all their elderly users.
  Stream<List<CheckRequest>> watchForCaregiver(String caregiverUserId) =>
      cloudDatabaseService
          .watchWhere(collection, 'caregiverUserId', caregiverUserId)
          .map((list) => list.map(CheckRequest.fromMap).toList());
}
