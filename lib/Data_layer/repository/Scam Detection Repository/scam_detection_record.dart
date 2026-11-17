import 'package:uuid/uuid.dart';

import '../../service/AI Scam Service/ai_scam.dart';
import '../../service/Local Database Service/local_database.dart';
import 'scam_detector.dart';

export 'scam_detector.dart';

/// Safety actions offered on the scam warning page (Figure 4.5.8). None
/// happens unless the user chooses it.
enum ScamUserAction {
  explained('EXPLAINED'),
  caregiverNotified('CAREGIVER_NOTIFIED'),
  blocked('SENDER_BLOCKED'),
  reported('REPORTED');

  const ScamUserAction(this.code);

  final String code;
}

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
    this.userActions = const [],
    this.scamType,
    this.flaggedMessages = const [],
    this.linkId,
    this.riskPercent,
    this.aiReasons = const [],
    this.checkedByAi = false,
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
        userActions: [
          for (final a in (map['userActions'] as List? ?? const []))
            ...ScamUserAction.values.where((u) => u.code == a),
        ],
        createdAt:
            DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime(2000),
        scamType: ScamType.values
            .where((t) => t.code == map['scamType'])
            .firstOrNull,
        flaggedMessages: [
          for (final m in (map['flaggedMessages'] as List? ?? const []))
            m as String,
        ],
        linkId: map['linkId'] as String?,
        riskPercent: (map['riskPercent'] as num?)?.toInt(),
        aiReasons: [
          for (final r in (map['aiReasons'] as List? ?? const [])) r as String,
        ],
        checkedByAi: map['checkedByAi'] as bool? ?? false,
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

  /// What the user chose to do about it (Figure 4.5.8).
  final List<ScamUserAction> userActions;

  /// The kind of scam it looked like, if any.
  final ScamType? scamType;

  /// Chats: the messages that raised the risk, oldest first.
  final List<String> flaggedMessages;

  /// Chats: the conversation that was checked.
  final String? linkId;

  /// The scam chance shown (0 - 100).
  final int? riskPercent;

  /// Gemini's reasons, when Gemini checked it.
  final List<String> aiReasons;
  final bool checkedByAi;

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
    'userActions': [for (final a in userActions) a.code],
    'createdAt': createdAt.toIso8601String(),
    'scamType': scamType?.code,
    'flaggedMessages': flaggedMessages,
    'linkId': linkId,
    'riskPercent': riskPercent,
    'aiReasons': aiReasons,
    'checkedByAi': checkedByAi,
  };
}

/// Scam Inbox, Calling and Messaging Detection (Heng Siang Lun, UC-04):
/// analyses content with [ScamDetector] (on the phone) and, when it is set
/// up, Gemini ([withAi]); stores the result. Records stay on the phone and
/// sync to `users/{uid}/scam_detection_records`.
class ScamDetectionRepository {
  ScamDetectionRepository(
    this.localDatabaseService, {
    ScamDetector? detector,
    this.ai,
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  }) : detector = detector ?? ScamDetector();

  final LocalDatabaseService localDatabaseService;
  final ScamDetector detector;

  /// Gemini scam checking; `null` or unavailable means rules only.
  final AiScamService? ai;

  bool get aiAvailable => ai?.isAvailable ?? false;

  /// [rules] improved with Gemini's verdict on [messages] (oldest first):
  /// its chance, level, scam kind, reasons and flagged messages. The rules
  /// still decide two things: a request for an OTP or password is never
  /// Low, and without an answer from Gemini (no key, offline, busy) the
  /// rules' result is kept as it is.
  Future<ScamAnalysis> withAi(
    ScamAnalysis rules, {
    required List<String> messages,
    String? sender,
    required String languageCode,
  }) async {
    final service = ai;
    if (service == null || !service.isAvailable) return rules;
    final verdict = await service.check(
      messages: messages,
      sender: sender,
      languageCode: languageCode,
    );
    if (verdict == null) return rules;
    var level =
        ScamRiskLevel.values
            .where((l) => l.name.toUpperCase() == verdict.riskLevel)
            .firstOrNull ??
        ScamRiskLevel.low;
    var probability = verdict.probability;
    if (level == ScamRiskLevel.low &&
        rules.indicators.contains(ScamIndicator.sensitiveDetails)) {
      level = ScamRiskLevel.medium;
      if (probability < 30) probability = 30;
    }
    final kind = ScamType.values
        .where((t) => t.code == verdict.scamType)
        .firstOrNull;
    final texts = messages.where((m) => m.trim().isNotEmpty).toList();
    final flagged = [
      for (final n in verdict.flaggedMessages)
        if (n >= 1 && n <= texts.length) texts[n - 1].trim(),
    ];
    return rules.withAi(
      riskLevel: level,
      probability: probability,
      scamType: level == ScamRiskLevel.low ? null : kind ?? rules.scamType,
      reasons: verdict.reasons,
      flaggedMessages: level == ScamRiskLevel.low
          ? const []
          : flagged.isEmpty
          ? rules.flaggedMessages
          : flagged.length <= 3
          ? flagged
          : flagged.sublist(flagged.length - 3),
    );
  }

  final Uuid _uuid;
  final DateTime Function() _clock;

  static const String collection = 'scam_detection_records';
  static const String blockedCollection = 'blocked_senders';

  /// Most records kept per user on the phone.
  static const int _maxRecords = 100;

  /// Stores the result of [analysis] with the [warningText] shown.
  Future<ScamDetectionRecord> save({
    required String userId,
    required ScamAnalysis analysis,
    required String content,
    required String? sender,
    required String warningText,
    String? linkId,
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
      scamType: analysis.scamType,
      flaggedMessages: analysis.flaggedMessages,
      linkId: linkId,
      riskPercent: analysis.riskPercent,
      aiReasons: analysis.aiReasons,
      checkedByAi: analysis.checkedByAi,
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

  /// Records that the user chose [action] for [detectionId].
  Future<void> recordAction(String detectionId, ScamUserAction action) =>
      localDatabaseService.setCollection(collection, [
        for (final r in localDatabaseService.getCollection(collection))
          if (r['detectionId'] == detectionId)
            {
              ...r,
              'userActions': {
                ...(r['userActions'] as List? ?? const []),
                action.code,
              }.toList(),
            }
          else
            r,
      ]);

  /// Senders the user blocked (phone numbers or names).
  List<String> blockedFor(String userId) => [
    for (final b in localDatabaseService.getCollection(blockedCollection))
      if (b['userId'] == userId) b['sender'] as String,
  ];

  Future<void> block(String userId, String sender) async {
    if (ScamDetector.isBlocked(sender, blockedFor(userId))) return;
    await localDatabaseService.setCollection(blockedCollection, [
      ...localDatabaseService.getCollection(blockedCollection),
      {
        'blockId': _uuid.v4(),
        'userId': userId,
        'sender': sender.trim(),
        'senderKey': ScamDetector.senderKey(sender),
        'createdAt': _clock().toIso8601String(),
      },
    ]);
  }

  Future<void> unblock(String userId, String sender) {
    final key = ScamDetector.senderKey(sender);
    return localDatabaseService.setCollection(blockedCollection, [
      for (final b in localDatabaseService.getCollection(blockedCollection))
        if (b['userId'] != userId || b['senderKey'] != key) b,
    ]);
  }

  /// Until when the automatic scam watch checks every new chat message
  /// (`null`: off). Kept on this phone only.
  DateTime? watchUntil(String userId) {
    final raw = localDatabaseService.getValue('scam_watch_until_$userId');
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> setWatchUntil(String userId, DateTime? until) => until == null
      ? localDatabaseService.removeValue('scam_watch_until_$userId')
      : localDatabaseService.setValue(
          'scam_watch_until_$userId',
          until.toIso8601String(),
        );

  /// The user's checks, newest first.
  List<ScamDetectionRecord> historyFor(String userId) => [
    for (final r in localDatabaseService.getCollection(collection).reversed)
      if (r['userId'] == userId) ScamDetectionRecord.fromMap(r),
  ];
}
