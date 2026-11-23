import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../External_services/Firebase/firebase.dart';

/// Document and query operations on Cloud Firestore (Chapter 4, Table
/// 4.2.5.1). Paths are slash-separated, e.g. `users/{uid}/reminders`.
///
/// Firestore keeps an offline cache and queues writes while offline, so
/// writes are not awaited for server confirmation where the app must keep
/// working without internet.
class CloudDatabaseService {
  final FirebaseExternal firebaseExternal;

  CloudDatabaseService(this.firebaseExternal);

  FirebaseFirestore get _db => firebaseExternal.firestore;

  Future<Map<String, dynamic>?> getDocument(String path) async {
    final snapshot = await _db.doc(path).get();
    return snapshot.data();
  }

  /// [path] as the server has it now; throws when it cannot be reached
  /// (so "missing" is never guessed from an offline cache).
  Future<Map<String, dynamic>?> getDocumentFromServer(String path) async {
    final snapshot = await _db
        .doc(path)
        .get(const GetOptions(source: Source.server));
    return snapshot.data();
  }

  Stream<Map<String, dynamic>?> watchDocument(String path) =>
      _db.doc(path).snapshots().map((s) => s.data());

  Future<void> setDocument(
    String path,
    Map<String, dynamic> data, {
    bool merge = false,
  }) => _db.doc(path).set(data, SetOptions(merge: merge));

  Future<void> updateDocument(String path, Map<String, dynamic> data) =>
      _db.doc(path).update(data);

  Future<void> deleteDocument(String path) => _db.doc(path).delete();

  Future<List<Map<String, dynamic>>> getCollection(String path) async {
    final snapshot = await _db.collection(path).get();
    return [for (final doc in snapshot.docs) doc.data()];
  }

  /// The ids of the documents in [path].
  Future<List<String>> getCollectionWithIds(String path) async {
    final snapshot = await _db.collection(path).get();
    return [for (final doc in snapshot.docs) doc.id];
  }

  /// Documents of [path] whose [field] equals [value].
  Future<List<Map<String, dynamic>>> getWhere(
    String path,
    String field,
    Object value,
  ) async {
    final snapshot = await _db
        .collection(path)
        .where(field, isEqualTo: value)
        .get();
    return [for (final doc in snapshot.docs) doc.data()];
  }

  Stream<List<Map<String, dynamic>>> watchCollection(String path) => _db
      .collection(path)
      .snapshots()
      .map((s) => [for (final doc in s.docs) doc.data()]);

  /// Like [watchCollection], with each record's upload state: `pending`
  /// is true while a write made on this phone has not reached the server
  /// yet (for example with no internet), and the stream updates again once
  /// it has.
  Stream<List<({Map<String, dynamic> data, bool pending})>>
  watchCollectionWithStatus(String path) => _db
      .collection(path)
      .snapshots(includeMetadataChanges: true)
      .map(
        (s) => [
          for (final doc in s.docs)
            (data: doc.data(), pending: doc.metadata.hasPendingWrites),
        ],
      );

  Stream<List<Map<String, dynamic>>> watchWhere(
    String path,
    String field,
    Object value,
  ) => _db
      .collection(path)
      .where(field, isEqualTo: value)
      .snapshots()
      .map((s) => [for (final doc in s.docs) doc.data()]);

  /// All subcollections named [collectionId] whose [field] equals [value].
  Stream<List<Map<String, dynamic>>> watchGroupWhere(
    String collectionId,
    String field,
    Object value,
  ) => _db
      .collectionGroup(collectionId)
      .where(field, isEqualTo: value)
      .snapshots()
      .map((s) => [for (final doc in s.docs) doc.data()]);

  /// Applies several writes atomically.
  Future<void> writeBatch(
    List<({String path, Map<String, dynamic>? data})> writes,
  ) {
    final batch = _db.batch();
    for (final write in writes) {
      final ref = _db.doc(write.path);
      final data = write.data;
      data == null ? batch.delete(ref) : batch.set(ref, data);
    }
    return batch.commit();
  }
}
