import 'package:uuid/uuid.dart';

import '../../service/Local Database Service/local_database.dart';
import 'scam_detector.dart';

export 'scam_detector.dart';

/// One stored check (the `ScamDetectionRecord` entity, FR04_10).
class ScamDetectionRecord {
  const ScamDetectionRecord({
    required this.detectionId,
    required this.userId,
    required this.sourceType,
    required this.contentText,
    required this.riskScore,
    required this.riskLevel,
    required this.indicators,
    required this.warningText,
    required this.createdAt,
    this.senderContact,
    this.matchedCategory,
  });

  factory ScamDetectionRecord.fromMap(Map<String, dynamic> map) =>
      ScamDetectionRecord(
        detectionId: map['detectionId'] as String,
        userId: map['userId'] as String,
        sourceType: ScamSourceType.values.firstWhere(
          (t) => t.code == map['sourceType'],
          orElse: () => ScamSourceType.message,
        ),
        contentText: map['contentText'] as String? ?? '',
        senderContact: map['senderContact'] as String?,
        riskScore: (map['riskScore'] as num?)?.toInt() ?? 0,
        riskLevel: ScamRiskLevel.values.firstWhere(
          (l) => l.code == map['riskLevel'],
          orElse: () => ScamRiskLevel.low,
        ),
        matchedCategory: map['matchedCategory'] as String?,
        indicators: [
          for (final code in (map['indicators'] as List? ?? const []))
            ...ScamIndicator.values.where((i) => i.code == code),
        ],
        warningText: map['warningText'] as String? ?? '',
        createdAt:
            DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime(2000),
      );

  final String detectionId;
  final String userId;
  final ScamSourceType sourceType;
  final String contentText;
  final String? senderContact;
  final int riskScore;
  final ScamRiskLevel riskLevel;
  final String? matchedCategory;
  final List<ScamIndicator> indicators;
  final String warningText;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'detectionId': detectionId,
    'userId': userId,
    'sourceType': sourceType.code,
    'contentText': contentText,
    'senderContact': senderContact,
    'riskScore': riskScore,
    'riskLevel': riskLevel.code,
    'matchedCategory': matchedCategory,
    'indicators': [for (final i in indicators) i.code],
    'warningText': warningText,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Scam Inbox, Calling and Messaging Detection (Heng Siang Lun, UC-04):
/// analyses content with [ScamDetector] and stores the result. Records stay
/// on the phone and sync to `users/{uid}/scam_detection_records`.
class ScamDetectionRepository {
  ScamDetectionRepository(
    this.localDatabaseService, {
    ScamDetector? detector,
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  }) : detector = detector ?? ScamDetector();

  final LocalDatabaseService localDatabaseService;
  final ScamDetector detector;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static const String collection = 'scam_detection_records';

  /// Most records kept per user on the phone.
  static const int _maxRecords = 100;

  /// Stores the result of [analysis] with the [warningText] shown.
  Future<ScamDetectionRecord> save({
    required String userId,
    required ScamAnalysis analysis,
    required String content,
    required String? sender,
    required String warningText,
  }) async {
    final record = ScamDetectionRecord(
      detectionId: _uuid.v4(),
      userId: userId,
      sourceType: analysis.sourceType,
      contentText: content.trim(),
      senderContact: sender == null || sender.trim().isEmpty
          ? null
          : sender.trim(),
      riskScore: analysis.riskScore,
      riskLevel: analysis.riskLevel,
      matchedCategory: analysis.mainIndicator?.code,
      indicators: analysis.indicators,
      warningText: warningText,
      createdAt: _clock(),
    );
    final all = localDatabaseService.getCollection(collection);
    final mine = all.where((r) => r['userId'] == userId).toList();
    final dropped = mine.length >= _maxRecords
        ? {
            for (final r in mine.take(mine.length - _maxRecords + 1))
              r['detectionId'],
          }
        : const <Object?>{};
    await localDatabaseService.setCollection(collection, [
      for (final r in all)
        if (!dropped.contains(r['detectionId'])) r,
      record.toMap(),
    ]);
    return record;
  }

  /// The user's checks, newest first.
  List<ScamDetectionRecord> historyFor(String userId) => [
    for (final r in localDatabaseService.getCollection(collection).reversed)
      if (r['userId'] == userId) ScamDetectionRecord.fromMap(r),
  ];
}
