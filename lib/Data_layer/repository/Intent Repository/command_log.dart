import 'package:uuid/uuid.dart';

import '../../service/Local Database Service/local_database.dart';
import '../Command Repository/action_request.dart';
import '../Command Repository/action_result.dart';
import 'intent_recognizer.dart';

/// Intent recognition and its records (Heng Siang Lun, UC-02, FR2.1 –
/// FR2.13, FR6.1, FR6.8): recognises commands, then stores a `CommandLog`
/// for every command and an `IntegrationLog` for every action handed to the
/// other subsystem and its result.
///
/// Logs stay on the phone and sync to `users/{uid}/command_logs` and
/// `users/{uid}/integration_logs`.
class IntentRepository {
  IntentRepository(
    this.localDatabaseService,
    this._recognizer, {
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  });

  final LocalDatabaseService localDatabaseService;
  final IntentRecognizer _recognizer;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static const String commandLogs = 'command_logs';
  static const String integrationLogs = 'integration_logs';

  /// Most logs kept per user on the phone.
  static const int _maxLogs = 200;

  /// Recognises [command] and records it.
  Future<IntentResult> recognise(
    String command, {
    required String? userId,
    required String languageCode,
    List<String> contactNames = const [],
  }) async {
    final result = _recognizer.recognise(command, contactNames: contactNames);
    await record(command, result, userId: userId, languageCode: languageCode);
    return result;
  }

  /// Records [result] for [command]; [recognisedBy] is `rules` (the
  /// on-device recogniser) or `gemini`.
  Future<void> record(
    String command,
    IntentResult result, {
    required String? userId,
    required String languageCode,
    String recognisedBy = 'rules',
  }) async {
    if (userId != null) {
      await _append(commandLogs, userId, {
        'logId': _uuid.v4(),
        'userId': userId,
        'commandText': command.trim(),
        'languageCode': languageCode,
        'intentCategory': result.category.code,
        'actionCode': result.actionCode,
        'parameters': result.parameters,
        'confidence': result.confidence,
        'recognitionStatus': result.isUnknown ? 'unknown' : 'recognised',
        'recognisedBy': recognisedBy,
        'createdAt': _clock().toIso8601String(),
      });
    }
  }

  /// Records an action sent to the Voice-Assisted Communication and
  /// Safety Support subsystem and the result it returned (FR6.8).
  Future<void> logIntegration(
    ActionRequest request,
    ActionResult result, {
    required String? userId,
  }) async {
    if (userId == null) return;
    await _append(integrationLogs, userId, {
      'logId': _uuid.v4(),
      'userId': userId,
      'request': request.toJson(),
      'result': result.toJson(),
      'createdAt': _clock().toIso8601String(),
    });
  }

  /// The user's command logs, newest first.
  List<Map<String, dynamic>> commandLogsFor(String userId) =>
      _logsFor(commandLogs, userId);

  List<Map<String, dynamic>> integrationLogsFor(String userId) =>
      _logsFor(integrationLogs, userId);

  List<Map<String, dynamic>> _logsFor(String collection, String userId) => [
    for (final log in localDatabaseService.getCollection(collection).reversed)
      if (log['userId'] == userId) log,
  ];

  Future<void> _append(
    String collection,
    String userId,
    Map<String, dynamic> log,
  ) {
    final all = localDatabaseService.getCollection(collection);
    final mine = all.where((l) => l['userId'] == userId).toList();
    final dropped = mine.length >= _maxLogs
        ? {for (final l in mine.take(mine.length - _maxLogs + 1)) l['logId']}
        : const <Object?>{};
    return localDatabaseService.setCollection(collection, [
      for (final l in all)
        if (!dropped.contains(l['logId'])) l,
      log,
    ]);
  }
}
