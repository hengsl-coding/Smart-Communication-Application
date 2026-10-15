import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Local Database Service/local_database.dart';

/// Profile photos. Each photo is a small JPEG (about 20 KB) kept on the
/// device and, when Firebase is configured, in `profile_photos/{uid}`, where
/// only its owner can change it and only people linked to the owner (an
/// accepted caregiver link either way) can see it. Firebase Storage is not
/// needed, so this works on the free Spark plan.
class ProfilePhotoRepository {
  ProfilePhotoRepository(
    this.localDatabaseService, [
    this.cloudDatabaseService,
  ]);

  final LocalDatabaseService localDatabaseService;
  final CloudDatabaseService? cloudDatabaseService;

  /// A Firestore document is limited to 1 MiB; photos are far smaller.
  static const int maxBytes = 200 * 1024;

  static String _key(String userId) => 'profile_photo_$userId';
  static String _path(String userId) => 'profile_photos/$userId';

  /// The photo saved on this phone (own or a linked person's), if any.
  Uint8List? cached(String userId) {
    final raw = localDatabaseService.getValue(_key(userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Saves the signed-in user's own photo.
  Future<void> save(String userId, Uint8List bytes) async {
    if (bytes.length > maxBytes) {
      throw ArgumentError('Photo too large (${bytes.length} bytes)');
    }
    final encoded = base64Encode(bytes);
    await localDatabaseService.setValue(_key(userId), encoded);
    await cloudDatabaseService?.setDocument(_path(userId), {
      'userId': userId,
      'photo': encoded,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Keeps a copy of a photo received from the cloud on this phone.
  Future<void> keepCopy(String userId, Uint8List? bytes) => bytes == null
      ? localDatabaseService.removeValue(_key(userId))
      : localDatabaseService.setValue(_key(userId), base64Encode(bytes));

  /// Removes the signed-in user's own photo.
  Future<void> remove(String userId) async {
    await localDatabaseService.removeValue(_key(userId));
    await cloudDatabaseService?.deleteDocument(_path(userId));
  }

  /// Follows a person's cloud photo whenever it changes (read [cached]
  /// first for the copy on this phone). Without permission (not linked) or
  /// offline, nothing is emitted and the copy on this phone stays.
  Stream<Uint8List?> watch(String userId) async* {
    final cloud = cloudDatabaseService;
    if (cloud == null) return;
    try {
      await for (final doc in cloud.watchDocument(_path(userId))) {
        final photo = doc?['photo'] as String?;
        yield photo == null ? null : base64Decode(photo);
      }
    } catch (e) {
      debugPrint('Profile photo of $userId unavailable: $e');
    }
  }
}
