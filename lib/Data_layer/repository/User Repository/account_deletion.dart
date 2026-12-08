import 'package:flutter/foundation.dart';

import '../../service/Auth Service/auth_service.dart';
import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Cloud Sync Service/cloud_sync.dart';
import '../../service/Local Database Service/local_database.dart';
import '../Caregiver Link Repository/caregiver_link.dart';
import 'user.dart';

/// "Delete my account and data" (PDPA: the right to have personal data
/// removed). After the password is checked:
/// 1. with Firebase, the user's own cloud data is deleted: every synced
///    record, the account and profile, the profile photo, the live
///    location, the well-being summary, the directory entries, registered
///    phones and their own safety alerts; caregiver links are revoked;
/// 2. the sign-in account itself is deleted;
/// 3. everything the app stored on this phone is wiped (the language
///    choice is kept).
///
/// Messages already sent stay in the other person's conversation, as with
/// any messaging app; the privacy notice says so.
class AccountDeletionRepository {
  AccountDeletionRepository({
    required this.authService,
    required this.localDatabaseService,
    this.cloudDatabaseService,
    this.caregiverLinkRepository,
  });

  final AuthService authService;
  final LocalDatabaseService localDatabaseService;
  final CloudDatabaseService? cloudDatabaseService;
  final CaregiverLinkRepository? caregiverLinkRepository;

  /// Kept when the phone is wiped.
  static const Set<String> _keep = {'preferred_language'};

  /// Deletes [userId]'s account and data; throws [AuthException] when the
  /// password is wrong (nothing is deleted then).
  Future<void> deleteEverything({
    required String userId,
    required String email,
    required String password,
  }) async {
    try {
      await authService.verifyPassword(password);
    } on AuthServiceException catch (e) {
      throw AuthException(switch (e.failure) {
        AuthFailure.network => AuthError.network,
        _ => AuthError.invalidCredentials,
      });
    }
    final cloud = cloudDatabaseService;
    if (cloud != null) await _deleteCloudData(cloud, userId, email);
    await authService.deleteAccount();
    await localDatabaseService.clearAll(keep: _keep);
  }

  Future<void> _deleteCloudData(
    CloudDatabaseService cloud,
    String userId,
    String email,
  ) async {
    Future<void> safely(String what, Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        // One part failing must not stop the rest from being deleted.
        debugPrint('Account deletion, $what: $e');
      }
    }

    Future<void> deleteAll(String path) async {
      final docs = await cloud.getCollectionWithIds(path);
      for (final id in docs) {
        await cloud.deleteDocument('$path/$id');
      }
    }

    // Links: ended, saying the account was deleted, so the other person
    // is told and no longer gets anything.
    final links = caregiverLinkRepository;
    if (links != null) {
      await safely('links', () async {
        for (final link in [
          ...await links.watchForElderly(userId).first,
          ...await links.watchForCaregiver(userId).first,
          ...await links.watchFriends(userId).first,
        ]) {
          if (link.isAccepted || link.isPending) {
            await links.revoke(link, deletedBy: userId);
          }
        }
      });
    }
    // Their own safety alerts and the caregivers' copies of them.
    await safely('safety events', () async {
      for (final event in await cloud.getWhere(
        'safety_events',
        'elderlyUserId',
        userId,
      )) {
        final id = event['eventId'] as String;
        await deleteAll('safety_events/$id/deliveries');
        await cloud.deleteDocument('safety_events/$id');
      }
    });
    for (final synced in CloudSyncService.collections) {
      final path = synced.remotePath(userId);
      // user_profiles is one shared collection: only their own document.
      if (path == 'user_profiles') continue;
      await safely(path, () => deleteAll(path));
    }
    await safely('devices', () => deleteAll('users/$userId/devices'));
    // The phone directory entry for the number in the account details.
    await safely('phone directory', () async {
      final phone =
          (await cloud.getDocument('users/$userId'))?['phoneNumber']
              as String? ??
          '';
      if (phone.isNotEmpty) {
        await cloud.deleteDocument('phone_directory/$phone');
      }
    });
    for (final path in [
      'users/$userId',
      'user_profiles/$userId',
      'profile_photos/$userId',
      'live_locations/$userId',
      'wellbeing_summaries/$userId',
      'user_directory/${email.trim().toLowerCase()}',
    ]) {
      await safely(path, () => cloud.deleteDocument(path));
    }
  }
}
