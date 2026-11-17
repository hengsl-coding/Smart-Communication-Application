import 'dart:async';
import 'dart:convert';

import '../../../External_services/Local Storage/ls.dart';

/// Collection-style storage over [LocalStorageExternal], shaped like the
/// Cloud Firestore operations the repositories will need later: read a
/// collection, write it, and listen for changes.
class LocalDatabaseService {
  final LocalStorageExternal localStorageExternal;

  LocalDatabaseService(this.localStorageExternal);

  // Synchronous so each listener snapshots the data at the moment of a write.
  final StreamController<String> _changes = StreamController<String>.broadcast(
    sync: true,
  );

  List<Map<String, dynamic>> getCollection(String collection) {
    final raw = localStorageExternal.getString(collection);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> setCollection(
    String collection,
    List<Map<String, dynamic>> documents,
  ) async {
    await localStorageExternal.setString(collection, jsonEncode(documents));
    _changes.add(collection);
  }

  /// Emits every time [collection] is written.
  Stream<void> collectionChanges(String collection) =>
      _changes.stream.where((changed) => changed == collection);

  String? getValue(String key) => localStorageExternal.getString(key);

  Future<void> setValue(String key, String value) =>
      localStorageExternal.setString(key, value);

  Future<void> removeValue(String key) => localStorageExternal.remove(key);

  /// Removes everything stored on the phone except the [keep] keys (after
  /// an account is deleted).
  Future<void> clearAll({Set<String> keep = const {}}) async {
    for (final key in localStorageExternal.keys().toList()) {
      if (!keep.contains(key)) await localStorageExternal.remove(key);
    }
  }
}
