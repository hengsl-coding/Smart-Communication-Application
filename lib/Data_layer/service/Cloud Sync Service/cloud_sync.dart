import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../Cloud Database Service/cloud_database.dart';
import '../Local Database Service/local_database.dart';

/// One on-device collection mirrored to Cloud Firestore.
class SyncedCollection {
  const SyncedCollection({
    required this.localName,
    required this.idField,
    required this.ownerField,
    required this.remotePath,
    this.ownDocumentOnly = false,
  });

  final String localName;
  final String idField;
  final String ownerField;

  /// Firestore collection path for the records of [ownerId].
  final String Function(String ownerId) remotePath;

  /// The user may read only their own document (id = user id), not list
  /// the collection, so it is restored with a single read.
  final bool ownDocumentOnly;
}

/// Keeps the signed-in user's on-device records and Cloud Firestore in step.
///
/// The device copy stays the working copy, so reminders, fall detection and
/// the Safe Zone keep working offline. Every local change is written to
/// Firestore (queued by the SDK while offline), and on sign-in the user's
/// records are downloaded, so they follow the user to a new phone.
/// Only records owned by the signed-in user are synced.
class CloudSyncService {
  CloudSyncService(this.localDatabaseService, this.cloudDatabaseService);

  final LocalDatabaseService localDatabaseService;
  final CloudDatabaseService cloudDatabaseService;

  /// Paths follow Chapter 4, Table 4.2.5.1. The profile is the shared
  /// `user_profiles/{uid}` document of User Profile Management.
  static final List<SyncedCollection> collections = [
    SyncedCollection(
      localName: 'trusted_contacts',
      idField: 'contactId',
      ownerField: 'elderlyUserId',
      remotePath: (uid) => 'users/$uid/trusted_contacts',
    ),
    SyncedCollection(
      localName: 'reminders',
      idField: 'reminderId',
      ownerField: 'elderlyUserId',
      remotePath: (uid) => 'users/$uid/reminders',
    ),
    SyncedCollection(
      localName: 'reminder_occurrences',
      idField: 'occurrenceId',
      ownerField: 'elderlyUserId',
      remotePath: (uid) => 'users/$uid/reminder_occurrences',
    ),
    SyncedCollection(
      localName: 'safe_zones',
      idField: 'safeZoneId',
      ownerField: 'elderlyUserId',
      remotePath: (uid) => 'users/$uid/safe_zones',
    ),
    SyncedCollection(
      localName: 'command_logs',
      idField: 'logId',
      ownerField: 'userId',
      remotePath: (uid) => 'users/$uid/command_logs',
    ),
    SyncedCollection(
      localName: 'integration_logs',
      idField: 'logId',
      ownerField: 'userId',
      remotePath: (uid) => 'users/$uid/integration_logs',
    ),
    SyncedCollection(
      localName: 'chatbot_records',
      idField: 'recordId',
      ownerField: 'userId',
      remotePath: (uid) => 'users/$uid/chatbot_records',
    ),
    SyncedCollection(
      localName: 'scam_detection_records',
      idField: 'detectionId',
      ownerField: 'userId',
      remotePath: (uid) => 'users/$uid/scam_detection_records',
    ),
    SyncedCollection(
      localName: 'blocked_senders',
      idField: 'blockId',
      ownerField: 'userId',
      remotePath: (uid) => 'users/$uid/blocked_senders',
    ),
    SyncedCollection(
      localName: 'user_profiles',
      idField: 'userId',
      ownerField: 'userId',
      remotePath: (uid) => 'user_profiles',
      ownDocumentOnly: true,
    ),
  ];

  final List<StreamSubscription<void>> _subscriptions = [];
  final Map<String, Map<String, String>> _lastPushed = {};
  String? _userId;
  bool _isRestoring = false;

  String? get userId => _userId;

  /// Starts syncing for [userId] (or stops for `null`). Resolves once the
  /// user's records have been downloaded, or immediately when offline.
  Future<void> attachUser(String? userId) async {
    if (userId == _userId) return;
    // Copied first: a quick sign-out and sign-in can start another attach
    // while these are being cancelled.
    final old = List.of(_subscriptions);
    _subscriptions.clear();
    for (final subscription in old) {
      await subscription.cancel();
    }
    _lastPushed.clear();
    _userId = userId;
    if (userId == null) return;

    await _restore(userId);
    for (final collection in collections) {
      _lastPushed[collection.localName] = _snapshot(collection, userId);
      _subscriptions.add(
        localDatabaseService
            .collectionChanges(collection.localName)
            .listen((_) => _push(collection)),
      );
    }
  }

  /// Downloads the user's records. Remote records replace local ones with
  /// the same id; local records not yet in the cloud are uploaded.
  Future<void> _restore(String userId) async {
    _isRestoring = true;
    try {
      for (final collection in collections) {
        final List<Map<String, dynamic>> remote;
        try {
          if (collection.ownDocumentOnly) {
            final own = await cloudDatabaseService
                .getDocument('${collection.remotePath(userId)}/$userId')
                .timeout(const Duration(seconds: 10));
            remote = [?own];
          } else {
            remote = await cloudDatabaseService
                .getCollection(collection.remotePath(userId))
                .timeout(const Duration(seconds: 10));
          }
        } catch (e) {
          debugPrint('Cloud restore skipped for ${collection.localName}: $e');
          continue;
        }
        final remoteIds = {for (final r in remote) r[collection.idField]};
        final local = localDatabaseService.getCollection(collection.localName);
        final localOnly = local.where(
          (r) =>
              r[collection.ownerField] == userId &&
              !remoteIds.contains(r[collection.idField]),
        );
        for (final record in localOnly) {
          unawaited(_upload(collection, userId, record));
        }
        if (remote.isEmpty) continue;
        await localDatabaseService.setCollection(collection.localName, [
          for (final r in local)
            if (!remoteIds.contains(r[collection.idField])) r,
          ...remote,
        ]);
      }
    } finally {
      _isRestoring = false;
    }
  }

  void _push(SyncedCollection collection) {
    final userId = _userId;
    if (userId == null || _isRestoring) return;
    final previous = _lastPushed[collection.localName] ?? const {};
    final current = _snapshot(collection, userId);
    _lastPushed[collection.localName] = current;

    final path = collection.remotePath(userId);
    for (final entry in current.entries) {
      if (previous[entry.key] != entry.value) {
        unawaited(
          _write(
            '$path/${entry.key}',
            jsonDecode(entry.value) as Map<String, dynamic>,
          ),
        );
      }
    }
    for (final id in previous.keys) {
      if (!current.containsKey(id)) unawaited(_delete('$path/$id'));
    }
  }

  /// The user's records of [collection] as id → JSON, for change detection.
  Map<String, String> _snapshot(SyncedCollection collection, String userId) => {
    for (final record in localDatabaseService.getCollection(
      collection.localName,
    ))
      if (record[collection.ownerField] == userId)
        record[collection.idField] as String: jsonEncode(record),
  };

  Future<void> _upload(
    SyncedCollection collection,
    String userId,
    Map<String, dynamic> record,
  ) => _write(
    '${collection.remotePath(userId)}/${record[collection.idField]}',
    record,
  );

  Future<void> _write(String path, Map<String, dynamic> data) async {
    try {
      await cloudDatabaseService.setDocument(path, data);
    } catch (e) {
      debugPrint('Cloud write failed for $path: $e');
    }
  }

  Future<void> _delete(String path) async {
    try {
      await cloudDatabaseService.deleteDocument(path);
    } catch (e) {
      debugPrint('Cloud delete failed for $path: $e');
    }
  }
}
